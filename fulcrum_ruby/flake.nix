{
  description = "A Nix-flake-based Ruby development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  inputs.nixpkgs-ruby.url = "github:bobvanderlinden/nixpkgs-ruby";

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
            rubyPkgs = nixpkgs-ruby.packages.${system};
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs, rubyPkgs }: {
          default = pkgs.mkShell {
            packages = with pkgs; [
              rubyPkgs."ruby-3.4.13"
              libpq
              postgresql
              redis
              libxml2
              libxslt
              zlib
              gcc
              xz
              libyaml
              pkg-config
              openssl
              libffi
            ];
            shellHook = ''
              # Ensure Bundler installs gems into this project's vendor/bundle directory
              export BUNDLE_PATH="$PWD/vendor/bundle"
              export GEM_HOME="$BUNDLE_PATH"
              export GEM_PATH="$BUNDLE_PATH"
              # No BUNDLE_BIN: bundler binstubs in this shared dir would hardcode one repo's Gemfile.
              export PATH="$BUNDLE_PATH/bin:$PATH"

              # Native gem build flags
              export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
              export PKG_CONFIG_PATH="${pkgs.openssl.dev}/lib/pkgconfig:${pkgs.libffi.dev}/lib/pkgconfig:${pkgs.libpq.dev or pkgs.libpq}/lib/pkgconfig:${
                pkgs.libyaml.dev or pkgs.libyaml
              }/lib/pkgconfig:$PKG_CONFIG_PATH"
              export LDFLAGS="-L${pkgs.openssl.out}/lib -L${pkgs.libpq.out or pkgs.libpq}/lib"
              export CPPFLAGS="-I${pkgs.openssl.dev}/include -I${pkgs.libpq.dev or pkgs.libpq}/include"
              export OPENSSL_DIR="${pkgs.openssl.dev}"
              export YAML_DIR="${pkgs.libyaml.dev or pkgs.libyaml}/lib"

              # Install the specific bundler version
              if ! gem list -i "^bundler$" -v "4.0.0" > /dev/null; then
                echo "Installing bundler 4.0.0..."
                gem install bundler -v 4.0.0
              fi

              # Retrieve and set GitHub credentials dynamically
              GITHUB_PAT=$(pass $RUBY_PAT_DIR)
              bundle config set rubygems.pkg.github.com "$GITHUB_USERNAME:$GITHUB_PAT"
            '';
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
