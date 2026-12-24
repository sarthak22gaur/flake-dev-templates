{
  description = "A Nix-flake-based FVM (Flutter Version Management) development environment";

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
          default = pkgs.mkShellNoCC {
            # Use this INSTEAD of the `flutter` template for iOS work. The Nix-store
            # Flutter is read-only (mode 555), so its baked-in FLUTTER_ROOT makes the
            # iOS build's framework-thinning step (`lipo` in place) fail with
            # "Permission denied". fvm installs real, *writable* Flutter SDKs under
            # ~/fvm/versions, giving a writable FLUTTER_ROOT. Pin the version per
            # project with a committed `.fvmrc`, then `fvm install`.
            packages = with pkgs; [ fvm ];

            shellHook = ''
              # Make the project-pinned SDK's `flutter`/`dart` win as bare commands.
              # fvm creates .fvm/flutter_sdk -> the active version when you run
              # `fvm use`; harmless if it doesn't exist yet.
              export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"
            '';
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
