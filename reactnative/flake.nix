{
  description = "A Nix-flake-based React Native development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    android-nixpkgs = {
      url = "github:tadfisher/android-nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      android-nixpkgs,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forEachSupportedSystem =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            pkgs = import nixpkgs { inherit system; };
            android-sdk = android-nixpkgs.sdk.${system};
          }
        );
    in
    {
      devShells = forEachSupportedSystem (
        { pkgs, android-sdk }: {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              nodejs_26
              yarn
              watchman
              jdk17
              # Sets ANDROID_HOME and ANDROID_SDK_ROOT. The SDK is read-only, so
              # Gradle can't download missing parts: list everything it needs here.
              (android-sdk (
                sdkPkgs: with sdkPkgs; [
                  build-tools-35-0-0
                  build-tools-36-0-0
                  cmdline-tools-latest
                  platform-tools
                  platforms-android-35
                  platforms-android-36
                  ndk-27-1-12297006
                  cmake-3-22-1
                ]
              ))
            ];

            env.JAVA_HOME = pkgs.jdk17.home;
          };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
