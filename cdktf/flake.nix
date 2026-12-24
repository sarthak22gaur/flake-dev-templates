{
  description = "A Nix-flake-based CDK Terrain (cdktn, formerly CDKTF) development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      supportedSystems = [
        "aarch64-darwin"
        "aarch64-linux"

        "x86_64-linux"
      ];
      forEachSupportedSystem =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs }: {
          default =
            let
              tools = with pkgs; [
                nodejs_26
                terraform
                gh
                supabase-cli
              ];
            in
            pkgs.mkShellNoCC {
              packages = tools;
              shellHook = ''
                export PATH="${pkgs.lib.makeBinPath tools}:$PATH"
              '';
            };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
