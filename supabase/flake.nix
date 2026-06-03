{
  description = "A Nix-flake-based Supabase CLI development environment";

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
          # `supabase` CLI for the local dev stack (supabase start/db/gen).
          # The local stack itself runs in Docker, which must be installed
          # separately (Nix doesn't provide the Docker daemon on macOS).
          packages = with pkgs; [ supabase-cli ];
        };
      });
    };
}
