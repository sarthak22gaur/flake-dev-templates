{
  description = "A Nix-flake-based Purescript development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    easy-purescript-nix = {
      url = "github:justinwoo/easy-purescript-nix";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      easy-purescript-nix,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-darwin"
      ]; # "aarch64-linux" not supported
      forEachSupportedSystem =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            pkgs = import nixpkgs {
              inherit system;
              # easy-purescript-nix still asks for Node.js 20, which nixpkgs has removed
              overlays = [ (final: prev: { nodejs_20 = final.nodejs_26; }) ];
            };
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs }: {
          default =
            let
              easy-ps = import easy-purescript-nix { inherit pkgs; };
            in
            pkgs.mkShell {
              packages =
                (with pkgs; [ nodejs_26 ])
                ++ (with easy-ps; [
                  purs
                  spago
                  purescript-language-server
                  purs-tidy
                ]);
            };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
