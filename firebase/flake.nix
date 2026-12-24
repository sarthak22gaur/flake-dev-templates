{
  description = "A Nix-flake-based Firebase development environment (firebase-tools + flutterfire CLI)";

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
            # firebase-tools: `firebase` CLI for project setup / FCM.
            # flutterfire CLI is not packaged in nixpkgs — install it once with
            # `dart pub global activate flutterfire_cli`; its bin dir is added to
            # PATH below so `flutterfire configure` is available in the shell.
            packages = with pkgs; [ firebase-tools ];

            shellHook = ''
              export PATH="$HOME/.pub-cache/bin:$PATH"
            '';
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
