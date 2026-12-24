# Collect Nix garbage, keeping what any project's .envrc loads.
#
# direnv keeps only the last `use template` / `use flake` of each .envrc alive,
# so a plain `nix store gc` deletes the rest. This registers a GC root for every
# template and flake those files load, then collects whatever is left over.

usage() {
  cat <<'EOF'
usage: gc [--dry-run] [--yes] [--skip-failed] [directory...]

  --dry-run      show what would be deleted, then stop
  --yes          delete without asking
  --skip-failed  carry on when an environment can't be built, leaving it unprotected

Searches ~/personal and ~/work for .envrc files, or just the directories given.
Set FLAKE_TEMPLATES if the templates aren't in the default checkout.
EOF
}

dry_run=0
yes=0
skip_failed=0
search=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
    --yes) yes=1 ;;
    --skip-failed) skip_failed=1 ;;
    -h | --help) usage; exit 0 ;;
    -*) usage >&2; exit 1 ;;
    *)
      [ -d "$1" ] || { echo "gc: no such directory: $1" >&2; exit 1; }
      search+=("$(cd "$1" && pwd -P)")
      ;;
  esac
  shift
done

# The same location that direnv's use_template reads
templates="${FLAKE_TEMPLATES:-$HOME/personal/personal-repos/flake-dev-templates}"
[ -d "$templates" ] || { echo "gc: templates not found at $templates" >&2; exit 1; }
templates="$(cd "$templates" && pwd -P)"

if [ "${#search[@]}" -eq 0 ]; then
  for dir in "$HOME/personal" "$HOME/work"; do
    if [ -d "$dir" ]; then search+=("$(cd "$dir" && pwd -P)"); fi
  done
fi
[ "${#search[@]}" -gt 0 ] || { echo "gc: neither ~/personal nor ~/work exists" >&2; exit 1; }

nix=(nix --extra-experimental-features "nix-command flakes")
roots="${XDG_STATE_HOME:-$HOME/.local/state}/flake-dev-templates/gc-roots"
mkdir -p "$roots"

# --- Find everything the .envrc files load

echo "Searching ${search[*]}"
envrcs="$(mktemp)"
log="$(mktemp)"
trap 'rm -f "$envrcs" "$log"' EXIT
# The templates' own .envrc files are for copies of them, not projects. An
# unreadable directory makes find fail, which must not hide the others' results.
find "${search[@]}" \
  \( -name node_modules -o -name .direnv -o -name .git -o -path "$templates" \) -prune \
  -o -name .envrc -type f -print0 > "$envrcs" ||
  echo "gc: warning: some directories couldn't be searched" >&2

declare -A refs=() dirs=() users=()
total=0
while IFS= read -r -d "" file; do
  total=$((total + 1))
  dir="$(dirname "$file")"
  while read -r _ kind arg _; do
    # mkflake writes shell-quoted names
    arg="${arg//[\\\"\']/}"
    if [ "$kind" = template ]; then
      key="template-${arg//[^A-Za-z0-9_-]/-}"
      ref="path:$templates/$arg"
    else
      case "$arg" in "#"* | -*) arg="" ;; esac
      ref="${arg:-.}"
      # Copies of a project with the same flake share one environment
      if [ "$ref" = . ] && [ -f "$dir/flake.nix" ]; then
        id="$(cd "$dir" && cat flake.nix flake.lock rust-toolchain rust-toolchain.toml 2>/dev/null | sha256sum || true)"
      else
        id="$(printf '%s %s' "$dir" "$ref" | sha256sum)"
      fi
      key="flake-${id:0:16}"
    fi
    if [ -z "${refs[$key]:-}" ]; then
      refs[$key]="$ref"
      dirs[$key]="$dir"
    fi
    users[$key]=$((${users[$key]:-0} + 1))
  done < <(grep -E '^[[:space:]]*use[[:space:]]+(template[[:space:]]+[^[:space:]]|flake([[:space:]]|$))' "$file" || true)
done < "$envrcs"

# Finding nothing more likely means a wrong path than that everything is garbage
[ "${#refs[@]}" -gt 0 ] || { echo "gc: no .envrc loads a template or flake, so not deleting anything" >&2; exit 1; }
echo "Protecting ${#refs[@]} environments used by $total .envrc files"

# --- Protect them

failed=()
mapfile -t keys < <(printf '%s\n' "${!refs[@]}" | sort)
for key in "${keys[@]}"; do
  name="${key#template-}"
  if [[ "$key" == flake-* ]]; then name="${dirs[$key]/#"$HOME"/\~} ${refs[$key]}"; fi
  printf '  %s (%s)\n' "$name" "${users[$key]}"
  if (cd "${dirs[$key]}" && "${nix[@]}" print-dev-env --profile "$roots/$key" "${refs[$key]}") < /dev/null > /dev/null 2> "$log"; then
    "${nix[@]}" profile wipe-history --profile "$roots/$key" > /dev/null 2>&1
  elif grep -q "is not tracked by Git" "$log"; then
    # direnv can't load it either, so there is nothing to protect
    echo "    skipped: its flake.nix isn't tracked by Git, so direnv can't load it"
  else
    grep -E "error:" "$log" >&2 || true
    failed+=("$name")
  fi
done

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'gc: could not protect: %s\n' "${failed[@]}" >&2
  if [ "$skip_failed" -eq 0 ]; then
    echo "gc: not deleting anything. Fix these, or pass --skip-failed to go ahead without them." >&2
    exit 1
  fi
fi

# Release environments that nothing loads any more
for link in "$roots"/*; do
  [ -L "$link" ] || continue
  key="$(basename "$link")"
  if [[ "$key" =~ ^(.*)-[0-9]+-link$ ]]; then key="${BASH_REMATCH[1]}"; fi
  if [ -z "${refs[$key]:-}" ]; then
    if [ "$dry_run" -eq 1 ]; then echo "Would release $key"; else rm "$link"; fi
  fi
done

# --- Collect the rest

echo "Measuring what is unused"
dead="$(nix-store --gc --print-dead 2> /dev/null)"
if [ -z "$dead" ]; then
  echo "Nothing to delete"
  exit 0
fi
size="$(printf '%s\n' "$dead" | tr '\n' '\0' | { xargs -0 du -sk 2> /dev/null || true; } | awk '{ kb += $1 } END { printf "%.1f GiB", kb / 1048576 }')"
echo "$(printf '%s\n' "$dead" | wc -l | tr -d ' ') store paths are unused, about $size"

if [ "$dry_run" -eq 1 ]; then exit 0; fi
if [ "$yes" -eq 0 ]; then
  read -r -p "Delete them? [y/N] " answer || answer=""
  case "$answer" in y | Y | yes) ;; *) echo "Nothing deleted"; exit 0 ;; esac
fi
"${nix[@]}" store gc
