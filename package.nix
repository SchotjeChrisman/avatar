# Runs the project with nixpkgs' own Godot instead of exporting a program, so
# the 1.3 GB of export templates is not needed.
{
  lib,
  stdenv,
  autoPatchelfHook,
  cargo,
  copyDesktopItems,
  fetchurl,
  linkFarm,
  makeDesktopItem,
  makeWrapper,
  rustc,
  godotPackages_4_8,
  wayland,
  wayland-scanner,
}:
let
  inherit (godotPackages_4_8) godot;
  # The same files as in voice/fetch.sh, which checks them again.
  voiceArchive =
    path: sha256:
    let
      url = "https://github.com/k2-fsa/sherpa-onnx/releases/download/${path}";
    in
    {
      name = baseNameOf path;
      path = fetchurl { inherit url sha256; };
    };
  voiceArchives = linkFarm "avatar-voice" [
    (voiceArchive "tts-models/sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2" "82fa96f91c4ef8abaae3a14a3f4153facf88bed821d1f7331cec2700f432c427")
    (voiceArchive "v2.0.4/sherpa-onnx-v2.0.4-linux-x64-shared.tar.bz2" "941e4d2617bd6cc7a57c0b5db13d1066cecaf1972c500e885bbfd754d441f4d0")
  ];
in
stdenv.mkDerivation {
  pname = "avatar";
  version = lib.head (
    lib.match ".*config/version=\"([^\"]+)\".*" (lib.readFile ./project.godot)
  );

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./bubble
      ./character
      ./client/Cargo.lock
      ./client/Cargo.toml
      ./client/build.sh
      ./client/help.txt
      ./client/src
      ./command
      ./desktop
      ./dev/import.sh
      ./hearing
      ./icon.png
      ./icon.png.import
      ./main.gd
      ./main.tscn
      ./native
      ./project.godot
      (lib.fileset.difference ./voice (lib.fileset.maybeMissing ./voice/bin))
    ];
  };

  nativeBuildInputs = [
    autoPatchelfHook
    cargo
    copyDesktopItems
    godot
    makeWrapper
    rustc
    wayland-scanner
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    wayland
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "avatar";
      desktopName = "Avatar";
      comment = "A plush tiger that lives on the desktop";
      exec = "avatar-app";
      icon = "avatar";
      categories = [ "Utility" ];
      startupWMClass = "Avatar";
    })
  ];

  postPatch = "patchShebangs client dev native voice";

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR AVATAR_PLATFORMS=linux
    AVATAR_VOICE_ARCHIVES=${voiceArchives} voice/fetch.sh
    dev/import.sh
    client/build.sh
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/avatar
    install -D client/bin/linux/avatar $out/bin/avatar
    install -Dm644 icon.png $out/share/pixmaps/avatar.png
    rm -r client
    cp -r . $out/share/avatar
    makeWrapper ${lib.getExe godot} $out/bin/avatar-app --add-flags "--path $out/share/avatar"
    runHook postInstall
  '';

  meta = {
    description = "A 3D desktop companion for Linux and macOS";
    homepage = "https://github.com/SchotjeChrisman/avatar";
    mainProgram = "avatar-app";
    platforms = [ "x86_64-linux" ];
  };
}
