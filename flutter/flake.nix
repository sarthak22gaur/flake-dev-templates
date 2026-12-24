{
  description = "A Nix-flake-based Flutter development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forEachSupportedSystem =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            pkgs = import nixpkgs { inherit system; };
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs }: {
          default = pkgs.mkShell {
            packages = with pkgs; [ flutter ];

            # On macOS the Nix darwin stdenv points DEVELOPER_DIR/SDKROOT at a
            # minimal Nix `apple-sdk` and shadows `xcrun` with the xcbuild shim.
            # That shim can't locate the iphoneos SDK and trips up Flutter's
            # native-asset compilation. Restore the real system toolchain
            # (resolved dynamically via `xcode-select`, so it follows whatever
            # Xcode/CLT you've selected) without clobbering Nix's other tools.
            shellHook = ''
              if [ "$(uname -s)" = "Darwin" ]; then
                unset DEVELOPER_DIR SDKROOT
                # Resolve a *full* Xcode, not the Command Line Tools (CLT can't
                # build iOS/macOS apps). Prefer an installed Xcode.app over the
                # mutable `xcode-select -p` pointer (which may point at CLT on a
                # fresh machine or right after a macOS/Xcode update).
                _xcsel="$(/usr/bin/xcode-select -p 2>/dev/null)"
                case "$_xcsel" in
                  *Xcode*.app/Contents/Developer)
                    export DEVELOPER_DIR="$_xcsel" ;;
                  *)
                    if [ -d /Applications/Xcode.app/Contents/Developer ]; then
                      export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
                    else
                      echo "flutter devshell: WARNING - no full Xcode found; iOS/macOS builds will fail. Install Xcode and run: sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer" >&2
                      export DEVELOPER_DIR="''${_xcsel:-/Library/Developer/CommandLineTools}"
                    fi ;;
                esac
                shim="''${XDG_CACHE_HOME:-$HOME/.cache}/nix-flutter-xcshim"
                mkdir -p "$shim"
                for t in xcrun xcodebuild xcode-select; do
                  ln -sf "/usr/bin/$t" "$shim/$t"
                done
                export PATH="$shim:$PATH"
              fi
            '';
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
