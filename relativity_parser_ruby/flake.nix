{
  description = "A Nix-flake-based Ruby development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # nixpkgs has removed Ruby 3.1
    nixpkgs-ruby.url = "github:bobvanderlinden/nixpkgs-ruby";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-ruby,
    }:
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
            ruby = nixpkgs-ruby.packages.${system}."ruby-3.1";
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs, ruby }: {
          default = pkgs.mkShell {
            packages = with pkgs; [ ruby ];
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
