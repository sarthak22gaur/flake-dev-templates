# Nix flake templates for dev environments

Started as a fork of [the-nix-way/dev-templates](https://github.com/the-nix-way/dev-templates).

## Use a template

With [direnv](https://direnv.net), load templates straight from this checkout. Several can be combined in one `.envrc`:

```shell
use template node
use template python
```

`use template` is defined in the dotfiles' `.direnvrc`, and `mkflake <template>` writes the `.envrc`. Projects loaded this way pick up changes made here the next time their environment reloads.

To copy a template into a project instead, so that it has its own `flake.nix` and lock:

```shell
nix flake init --template "github:sarthak22gaur/flake-dev-templates#rust"
```

Then run `direnv allow` or `nix develop`.

## Available templates

Each template's `flake.nix` lists its packages, and its `flake.lock` pins their versions. `c` and `cpp` are aliases for `c-cpp`, and `rt` for `rust-toolchain`.

| Template | Description |
| :------- | :---------- |
| [`android-studio`](./android-studio/flake.nix) | Android SDK (API 36) |
| [`bun`](./bun/flake.nix) | Bun |
| [`c-cpp`](./c-cpp/flake.nix) | C/C++ |
| [`carapace`](./carapace/flake.nix) | Carapace |
| [`cdktf`](./cdktf/flake.nix) | CDK Terrain (cdktn, formerly CDKTF) |
| [`clojure`](./clojure/flake.nix) | Clojure |
| [`cocoapods`](./cocoapods/flake.nix) | CocoaPods (iOS/macOS native pods) |
| [`cue`](./cue/flake.nix) | Cue |
| [`dhall`](./dhall/flake.nix) | Dhall |
| [`elixir`](./elixir/flake.nix) | Elixir |
| [`elm`](./elm/flake.nix) | Elm |
| [`empty`](./empty/flake.nix) | Empty flake template that you can adapt to your own |
| [`firebase`](./firebase/flake.nix) | Firebase (firebase-tools + flutterfire CLI) |
| [`flutter`](./flutter/flake.nix) | Flutter |
| [`fulcrum_ruby`](./fulcrum_ruby/flake.nix) | Ruby |
| [`fvm`](./fvm/flake.nix) | FVM (Flutter Version Management) |
| [`gcloud`](./gcloud/flake.nix) | Development with the Google Cloud SDK |
| [`gh-cli`](./gh-cli/flake.nix) | Github CLI |
| [`gleam`](./gleam/flake.nix) | Gleam |
| [`go`](./go/flake.nix) | Go |
| [`hashi`](./hashi/flake.nix) | Development for Terraform, Packer, and Nomad |
| [`haskell`](./haskell/flake.nix) | Haskell |
| [`haxe`](./haxe/flake.nix) | Haxe |
| [`java`](./java/flake.nix) | Java |
| [`jupyter`](./jupyter/flake.nix) | Jupyter |
| [`kotlin`](./kotlin/flake.nix) | Kotlin |
| [`latex`](./latex/flake.nix) | LaTeX |
| [`lean4`](./lean4/flake.nix) | Lean 4 |
| [`lsps`](./lsps/flake.nix) | LSP and formatter |
| [`nickel`](./nickel/flake.nix) | Nickel |
| [`nim`](./nim/flake.nix) | Nim |
| [`nix`](./nix/flake.nix) | Nix |
| [`node`](./node/flake.nix) | Node.js |
| [`node-berry`](./node-berry/flake.nix) | Node.js |
| [`ocaml`](./ocaml/flake.nix) | OCaml |
| [`odin`](./odin/flake.nix) | Odin |
| [`ollama`](./ollama/flake.nix) | Ollama |
| [`opa`](./opa/flake.nix) | Open Policy Agent |
| [`php`](./php/flake.nix) | PHP |
| [`platformio`](./platformio/flake.nix) | PlatformIO |
| [`protobuf`](./protobuf/flake.nix) | Protobuf |
| [`pulumi`](./pulumi/flake.nix) | Pulumi |
| [`purescript`](./purescript/flake.nix) | Purescript |
| [`python`](./python/flake.nix) | Python |
| [`qol`](./qol/flake.nix) | QoL packages |
| [`r`](./r/flake.nix) | R |
| [`reactnative`](./reactnative/flake.nix) | React Native |
| [`relativity_api_ruby`](./relativity_api_ruby/flake.nix) | Ruby |
| [`relativity_parser_ruby`](./relativity_parser_ruby/flake.nix) | Ruby |
| [`relativity_platform_ui`](./relativity_platform_ui/flake.nix) | Node.js |
| [`ruby`](./ruby/flake.nix) | Ruby |
| [`rust`](./rust/flake.nix) | Rust |
| [`rust-toolchain`](./rust-toolchain/flake.nix) | Rust |
| [`scala`](./scala/flake.nix) | Scala |
| [`shell`](./shell/flake.nix) | Shell |
| [`supabase`](./supabase/flake.nix) | Supabase CLI |
| [`swi-prolog`](./swi-prolog/flake.nix) | Swi-prolog |
| [`swift`](./swift/flake.nix) | Swift |
| [`vlang`](./vlang/flake.nix) | Vlang |
| [`xcode`](./xcode/flake.nix) | Xcode |
| [`zig`](./zig/flake.nix) | Zig |

## Maintenance

Run these from anywhere in the repo. `update`, `check` and `build` cover every template by default, or only those named, as in `nix run .#update -- node go`.

| Command | What it does |
| :------ | :----------- |
| `nix run .#update` | Updates the locks, with every template on the same nixpkgs revision |
| `nix run .#check` | Evaluates templates on every system they support |
| `nix run .#build` | Builds templates for this machine. All of them together need a lot of disk space |
| `nix run .#gc` | Deletes unused Nix packages, keeping everything that an `.envrc` under `~/personal` or `~/work` loads. Shows the size and asks first |
| `nix fmt` | Formats the Nix files with `nixfmt` |

To add a template, create a directory with a `flake.nix`. The root flake finds it and uses its `description`.

Use `nix run .#gc` rather than `nix store gc` or `nix-collect-garbage`. direnv protects only the last `use template` line of each `.envrc`, so those would delete the others' tools. `--dry-run` shows what would go.

Conventions:

- Supported systems are `x86_64-linux`, `aarch64-linux` and `aarch64-darwin`, unless the tools rule one out. Nixpkgs dropped `x86_64-darwin` in 26.11.
- Templates that only provide command-line tools use `mkShellNoCC`. It leaves out the C compiler and, on macOS, Nix's Apple SDK, which would otherwise override the installed Xcode.
