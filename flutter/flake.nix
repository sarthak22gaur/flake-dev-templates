{
  description = "A Nix-flake-based Flutter development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forEachSupportedSystem = f: nixpkgs.lib.genAttrs supportedSystems (system: f {
        pkgs = import nixpkgs { inherit system; };
      });
    in
    {
      devShells = forEachSupportedSystem ({ pkgs }: {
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
              export DEVELOPER_DIR="$(/usr/bin/xcode-select -p)"
              shim="''${XDG_CACHE_HOME:-$HOME/.cache}/nix-flutter-xcshim"
              mkdir -p "$shim"
              for t in xcrun xcodebuild xcode-select; do
                ln -sf "/usr/bin/$t" "$shim/$t"
              done
              export PATH="$shim:$PATH"
            fi
          '';
        };
      });
    };
}
