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
  voiceFiles = linkFarm "avatar-voice" (
    lib.mapAttrsToList
      (url: sha256: {
        name = baseNameOf url;
        path = fetchurl { inherit url sha256; };
      })
      {
        "https://huggingface.co/onnx-community/chatterbox-multilingual-ONNX/resolve/452d3f434aa592098f1eedac9099f33642ab2da5/onnx/embed_tokens.onnx" = "f785819ca4f6271262d5bb8971d62796c3a909e3b031982c113dbe83a4c3b854";
        "https://huggingface.co/onnx-community/chatterbox-multilingual-ONNX/resolve/452d3f434aa592098f1eedac9099f33642ab2da5/onnx/embed_tokens.onnx_data" = "2a15f7dd73b2ee47f6edf87740324011594b5a528ed6471ae55e327ed6cad68c";
        "https://huggingface.co/onnx-community/chatterbox-multilingual-ONNX/resolve/452d3f434aa592098f1eedac9099f33642ab2da5/onnx/language_model_q4.onnx" = "7f8cdca83b2493536cbf3acf421199808a3d68736f55f4eabd20ef8a99da4313";
        "https://huggingface.co/onnx-community/chatterbox-multilingual-ONNX/resolve/452d3f434aa592098f1eedac9099f33642ab2da5/onnx/language_model_q4.onnx_data" = "e79ab8784122a501718868b9631ff46e151c552d9b24e50f25d721f375e3526c";
        "https://huggingface.co/ResembleAI/chatterbox-turbo-ONNX/resolve/d21799bd0354adb85e348b8a0442a8405110a2cf/onnx/conditional_decoder_q4.onnx" = "dccb7a6cea3472dc7f7d070eeb70ade18e6327fb4ec61a3d62cf211bfed90ea2";
        "https://huggingface.co/ResembleAI/chatterbox-turbo-ONNX/resolve/d21799bd0354adb85e348b8a0442a8405110a2cf/onnx/conditional_decoder_q4.onnx_data" = "b5c5317e0b79a1a19dd3d5e2b2091ea06b15716716ab801a54eaeb906c6971ec";
        "https://github.com/microsoft/onnxruntime/releases/download/v1.32.0/onnxruntime-linux-x64-1.32.0.tgz" = "bb169b7e374731730d2ae406fb39de7be4b315f413a9132efe896261c31bb503";
      }
  );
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
    AVATAR_VOICE_FILES=${voiceFiles} voice/fetch.sh
    dev/import.sh
    client/build.sh
    voice/speaker/build.sh
    rm -r voice/bin/archives voice/bin/include voice/speaker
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
