{
  description = "A Nix-flake-based Jupyter development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    {
      self,
      nixpkgs,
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
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs }: {
          default = pkgs.mkShell {
            venvDir = ".venv";

            # An existing venv keeps the Python it was created with, so say so when it is out of date
            postShellHook = ''
              venvPython="$("$venvDir/bin/python" -c 'import platform; print(platform.python_version())' 2>/dev/null)"
              if [ "$venvPython" != "${pkgs.python314.version}" ]; then
                echo "warning: $venvDir uses Python ''${venvPython:-that no longer exists}, but this shell provides ${pkgs.python314.version}. Delete $venvDir and re-enter the shell to rebuild it." >&2
              fi
              unset venvPython
            '';

            packages =
              with pkgs;
              [
                poetry
                python314
              ]
              ++ (with python314Packages; [
                ipykernel
                pip
                venvShellHook
              ]);
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
