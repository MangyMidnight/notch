{
  lib,
  runCommand,
  symlinkJoin,
  writeShellApplication,
  quickshell,
  material-symbols,
  cava,
  coreutils,
  curl,
  findutils,
  gawk,
  jq,
  systemd,
}:
let
  version = "0.1.0";
  qml = runCommand "notchd-qml-${version}" { } ''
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
  notchd = writeShellApplication {
    name = "notchd";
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
      (tool "notch-show" [
        coreutils
        gawk
        jq
        systemd
      ])
    ];
    # Only one notch per desktop, and choices from before the rename moved: see notchd.in.
    text = ''
      case ''${1:--} in
      -*)
        if notch-running; then
          echo "notchd is already running on this desktop" >&2
          exit 0
        fi
        state=''${XDG_STATE_HOME:-$HOME/.local/state}
        if [ -d "$state/notch" ] && [ ! -L "$state/notch" ] && [ ! -e "$state/notchd" ]; then
          mv "$state/notch" "$state/notchd" && ln -s notchd "$state/notch"
        fi
        ;;
      esac
      # The portal warning about "org.quickshell": harmless, hidden (see notchd.in).
      QT_LOGGING_RULES="qt.qpa.services.warning=false''${QT_LOGGING_RULES:+;$QT_LOGGING_RULES}"
      export QT_LOGGING_RULES
      exec quickshell -p "''${NOTCH_QML:-${qml}}" "$@"
    '';
  };
in
# Also as `notch`, its name before 2026-12-15, so older scripts and setups still work.
symlinkJoin {
  name = "notchd-${version}";
  inherit version;
  paths = [ notchd ];
  postBuild = "ln -s notchd $out/bin/notch";
  meta = {
    description = "A notch at the top of the screen: music, weather, temperatures and batteries";
    homepage = "https://github.com/gotoel/notchd";
    license = lib.licenses.mit;
    mainProgram = "notchd";
    platforms = lib.platforms.linux;
  };
}
