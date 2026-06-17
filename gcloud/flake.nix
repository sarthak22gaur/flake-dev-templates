{
  description = "A Nix-flake-based development environment with the Google Cloud SDK";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      forEachSystem = f:
        nixpkgs.lib.genAttrs systems (system:
          f {
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
          });
    in
    {
      devShells = forEachSystem ({ pkgs }: {
        default =
          let
            tools = with pkgs; [
              google-cloud-sdk
            ];
          in
          pkgs.mkShell {
            packages = tools;
            shellHook = ''
              export PATH="${pkgs.lib.makeBinPath tools}:$PATH"
            '';
          };
      });
    };
}
