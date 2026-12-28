{
  pkgs ? import <nixpkgs> {
    config = {
      android_sdk.accept_license = true;
      allowUnfree = true;
    };
  },
}:
let
  buildToolsVersion = "36.0.0";
  androidComposition = pkgs.androidenv.composeAndroidPackages {
    buildToolsVersions = [
      buildToolsVersion
      "35.0.0"
      "34.0.0"
    ];
    platformVersions = [
      "36"
      "35"
      "34"
    ];
    abiVersions = [
      "arm64-v8a"
      "armeabi-v7a"
    ];
    includeNDK = true;
    ndkVersions = [ "28.2.13676358" ];
    includeEmulator = false;
    includeSystemImages = false;
    includeSources = false;
    useGoogleAPIs = false;
    useGoogleTVAddOns = false;
  };
  androidSdk = androidComposition.androidsdk;
in
pkgs.mkShell {
  buildInputs = with pkgs; [
    flutter
    androidSdk
    jdk17
    git
  ];

  ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
  ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
  JAVA_HOME = pkgs.jdk17.home;

  shellHook = ''
    export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$PATH"
    export GRADLE_OPTS="-Dorg.gradle.project.android.aapt2FromMavenOverride=$ANDROID_SDK_ROOT/build-tools/${buildToolsVersion}/aapt2"
    export ANDROID_USER_HOME="$HOME/.android"
    echo "Flutter + Android dev shell ready."
    echo "  ANDROID_SDK_ROOT=$ANDROID_SDK_ROOT"
    echo "  JAVA_HOME=$JAVA_HOME"
    echo "Run 'flutter devices' to verify your USB-connected Android device."
  '';
}
