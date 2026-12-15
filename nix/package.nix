{
  lib,
  runCommand,
  writeShellApplication,
  quickshell,
  material-symbols,
  cava,
  coreutils,
  curl,
  findutils,
  gawk,
  jq,
}:
let
  version = "0.1.0";
  qml = runCommand "notch-qml-${version}" { } ''
    mkdir $out
    cp ${../qml}/*.qml $out/
    cp "$(find ${material-symbols}/share/fonts -name 'MaterialSymbolsRounded*.ttf' | head -1)" $out/icons.ttf
  '';
  tool =
    name: runtimeInputs:
    writeShellApplication {
      inherit name runtimeInputs;
      text = lib.removePrefix "#!/usr/bin/env bash\n" (builtins.readFile (../scripts + "/${name}"));
    };
in
writeShellApplication {
  name = "notch";
  runtimeInputs = [
    quickshell
    (tool "notch-stats" [
      coreutils
      gawk
    ])
    (tool "notch-weather" [
      coreutils
      curl
      findutils
      jq
    ])
    (tool "notch-art" [
      coreutils
      curl
    ])
    (tool "notch-bars" [
      coreutils
      cava
    ])
  ];
  text = ''exec quickshell -p "''${NOTCH_QML:-${qml}}" "$@"'';
  derivationArgs.version = version;
  meta = {
    description = "A notch at the top of the screen: music, weather, temperatures and batteries";
    homepage = "https://github.com/gotoel/notch";
    license = lib.licenses.mit;
    mainProgram = "notch";
    platforms = lib.platforms.linux;
  };
}
