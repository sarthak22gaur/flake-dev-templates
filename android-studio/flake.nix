{
  description = "A Nix-flake-based Android SDK development environment (API 36)";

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
          default =
            let
              jdk = pkgs.jdk17;
            in
            pkgs.mkShellNoCC {
              packages = [
                jdk # Java for Gradle (flutter build) + keytool (signing); JAVA_HOME set below
                (android-sdk (
                  sdkPkgs: with sdkPkgs; [
                    # Core tools
                    cmdline-tools-latest
                    build-tools-35-0-0 # AGP 8.11's default buildToolsVersion (incl. plugin subprojects)
                    build-tools-36-0-0
                    platform-tools
                    platforms-android-34 # firebase_core/messaging, purchases_flutter (compileSdk 34)
                    platforms-android-35 # jni, jni_flutter (compileSdk 35)
                    platforms-android-36
                    sources-android-36
                    emulator

                    # NDK & CMake (latest stable)
                    ndk-28-2-13676358 # Flutter 3.44's pinned ndkVersion (flutter.ndkVersion)
                    ndk-29-0-14033849
                    cmake-3-22-1

                    # Extras for legacy & maven support
                    # extras-google-m2repository
                    # extras-android-m2repository

                    # --- SYSTEM IMAGES (ARM64, API 36) ---
                    # Default
                    # system-images-android-36-default-arm64-v8a
                    # Google APIs
                    # system-images-android-36-google-apis-arm64-v8a
                    # Google APIs Play Store (Play Store app + Google sign-in; needed
                    # for real Play-sandbox IAP testing, and fine for RC Test Store too)
                    system-images-android-36-google-apis-playstore-arm64-v8a
                  ]
                ))
              ];

              shellHook = ''
                export ANDROID_HOME=$ANDROID_SDK_ROOT
                # JDK for Gradle (flutter build appbundle) and keytool (release
                # signing). Without JAVA_HOME the shell has no usable Java and both
                # the AAB build and keystore generation fail.
                export JAVA_HOME=${jdk.home}
                export PATH=$JAVA_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH
                echo "Android 36 Nix dev env loaded (JDK 17)"
                echo "SDK location: $ANDROID_SDK_ROOT"
                echo "Available tools: adb, emulator, sdkmanager, avdmanager"
              '';
            };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
