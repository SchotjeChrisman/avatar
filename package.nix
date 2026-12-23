# Runs the project with nixpkgs' own Godot instead of exporting a program, so
# the 1.3 GB of export templates is not needed.
{
  lib,
  stdenv,
  cargo,
  makeWrapper,
  rustc,
  godotPackages_4_8,
  wayland,
  wayland-scanner,
}:
let
  inherit (godotPackages_4_8) godot;
in
stdenv.mkDerivation {
  pname = "avatar";
  version = "0.1.0";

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
      ./main.gd
      ./main.tscn
      ./native
      ./project.godot
    ];
  };

  nativeBuildInputs = [
    cargo
    godot
    makeWrapper
    rustc
    wayland-scanner
  ];
  buildInputs = [ wayland ];

  postPatch = "patchShebangs client dev native";

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR AVATAR_PLATFORMS=linux
    dev/import.sh
    client/build.sh
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/avatar
    install -D client/bin/linux/avatar $out/bin/avatar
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
