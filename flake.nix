{
  description = "Ready-made templates for easily creating flake-driven environments";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forEachSupportedSystem =
        f: lib.genAttrs supportedSystems (system: f { pkgs = nixpkgs.legacyPackages.${system}; });

      # Every top-level directory with a flake.nix is a template, described by its own flake
      templateDirs = lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists (./. + "/${name}/flake.nix")
      ) (builtins.readDir ./.);

      # Runs `exec` in every template (or just those passed as arguments), then
      # reports all the failures together
      forEachTemplate = name: exec: ''
        root="$(git rev-parse --show-toplevel)"
        cd "$root"
        if [ "$#" -eq 0 ]; then set -- */flake.nix; fi

        failed=()
        for template in "$@"; do
          template="''${template%%/*}"
          echo "==> ${name} $template"
          (cd "$root/$template" && ${exec}) || failed+=("$template")
        done

        if [ "''${#failed[@]}" -gt 0 ]; then
          echo "${name} failed: ''${failed[*]}" >&2
          exit 1
        fi
      '';
    in
    {
      templates =
        lib.mapAttrs (name: _: {
          path = ./. + "/${name}";
          inherit (import (./. + "/${name}/flake.nix")) description;
        }) templateDirs
        // {
          default = self.templates.empty;

          # Aliases
          c = self.templates.c-cpp;
          cpp = self.templates.c-cpp;
          rt = self.templates.rust-toolchain;
        };

      formatter = forEachSupportedSystem ({ pkgs }: pkgs.nixfmt-tree);

      packages = forEachSupportedSystem (
        { pkgs }: {
          default = self.packages.${pkgs.stdenv.hostPlatform.system}.dvt;

          # Initialize a template in the current directory
          dvt = pkgs.writeShellApplication {
            name = "dvt";
            text = ''
              if [ "$#" -ne 1 ]; then
                echo "usage: dvt <template>" >&2
                exit 1
              fi

              nix --extra-experimental-features 'nix-command flakes' \
                flake init --template "github:sarthak22gaur/flake-dev-templates#$1"
            '';
          };

          # Evaluate every template on every system it supports
          check = pkgs.writeShellApplication {
            name = "check";
            runtimeInputs = [ pkgs.git ];
            text = forEachTemplate "check" "nix flake check --all-systems --no-build --no-update-lock-file";
          };

          # Only run this locally, as Actions will run out of disk space
          build = pkgs.writeShellApplication {
            name = "build";
            runtimeInputs = [ pkgs.git ];
            text = forEachTemplate "build" "nix build --no-link .#devShells.${pkgs.stdenv.hostPlatform.system}.default";
          };

          # Collect garbage, keeping whatever the projects' .envrc files load
          gc = pkgs.writeShellApplication {
            name = "gc";
            runtimeInputs = with pkgs; [
              coreutils
              findutils
              gawk
              gnugrep
            ];
            text = builtins.readFile ./gc.sh;
          };

          # Update the root lock, then lock every template to that same nixpkgs
          # so that shells share store paths. Resolving nixpkgs once also stays
          # under GitHub's limit of 60 anonymous API requests per hour.
          update = pkgs.writeShellApplication {
            name = "update";
            runtimeInputs = [
              pkgs.git
              pkgs.jq
            ];
            text = ''
              nix flake update --flake "$(git rev-parse --show-toplevel)"
              rev="$(jq -r .nodes.nixpkgs.locked.rev "$(git rev-parse --show-toplevel)/flake.lock")"
            ''
            + forEachTemplate "update" ''nix flake update --override-input nixpkgs "github:NixOS/nixpkgs/$rev"'';
          };
        }
      );

      devShells = forEachSupportedSystem (
        { pkgs }: {
          default = pkgs.mkShellNoCC {
            packages = with self.packages.${pkgs.stdenv.hostPlatform.system}; [
              build
              check
              gc
              update
              pkgs.nixfmt-tree
            ];
          };
        }
      );
    };
}
