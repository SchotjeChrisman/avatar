# Runs the project with nixpkgs' own Godot instead of exporting a program, so
# the 1.3 GB of export templates is not needed.
{
  lib,
  stdenv,
  makeWrapper,
  godotPackages_4_8,
  wayland,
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
      ./character
      ./desktop
      ./dev/import.sh
      ./main.gd
      ./main.tscn
      ./native
      ./project.godot
    ];
  };

  nativeBuildInputs = [
    godot
    makeWrapper
  ];
  buildInputs = [ wayland ];

  postPatch = "patchShebangs dev native";

  buildPhase = ''
    runHook preBuild
    HOME=$TMPDIR AVATAR_PLATFORMS=linux dev/import.sh
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/avatar
    cp -r . $out/share/avatar
    makeWrapper ${lib.getExe godot} $out/bin/avatar --add-flags "--path $out/share/avatar"
    runHook postInstall
  '';

  meta = {
    description = "A 3D desktop companion for Linux and macOS";
    homepage = "https://github.com/SchotjeChrisman/avatar";
    mainProgram = "avatar";
    platforms = [ "x86_64-linux" ];
  };
}
