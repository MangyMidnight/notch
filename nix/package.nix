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
    (tool "notch-running" [
      quickshell
      gawk
    ])
  ];
  # Only one notch per desktop: see notch.in.
  text = ''
    case ''${1:--} in
    -*)
      if notch-running; then
        echo "notch is already running on this desktop" >&2
        exit 0
      fi
      ;;
    esac
    # The portal warning about "org.quickshell": harmless, hidden (see notch.in).
    QT_LOGGING_RULES="qt.qpa.services.warning=false''${QT_LOGGING_RULES:+;$QT_LOGGING_RULES}"
    export QT_LOGGING_RULES
    exec quickshell -p "''${NOTCH_QML:-${qml}}" "$@"
  '';
  derivationArgs.version = version;
  meta = {
    description = "A notch at the top of the screen: music, weather, temperatures and batteries";
    homepage = "https://github.com/gotoel/notch";
    license = lib.licenses.mit;
    mainProgram = "notch";
    platforms = lib.platforms.linux;
  };
}
