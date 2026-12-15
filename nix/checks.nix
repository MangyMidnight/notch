# What `nix flake check` and CI run.
{
  pkgs,
  notch,
  src,
}:
{
  # Building it also runs shellcheck on the helper scripts.
  package = notch;

  # The launcher Arch and `make install` use, which the Nix package doesn't, and the Nix files' format.
  lint =
    pkgs.runCommand "notch-lint"
      {
        nativeBuildInputs = [
          pkgs.shellcheck
          pkgs.nixfmt
        ];
      }
      ''
        shellcheck ${src}/scripts/*
        shellcheck -s sh ${src}/notch.in
        nixfmt --check ${src}/flake.nix ${src}/nix/*.nix
        touch $out
      '';

  # Starts the notch in a sway without a screen, opens it, goes through every style and the
  # picker, and fails on any QML error: a mistyped name, a missing property, a broken binding.
  start =
    pkgs.runCommand "notch-start"
      {
        nativeBuildInputs = [
          pkgs.sway-unwrapped
          pkgs.dbus
          notch
        ];
      }
      ''
        export LANG=C.UTF-8 HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR/run XDG_STATE_HOME=$TMPDIR/state
        export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
        # No graphics card on a build machine: draw in software.
        export QT_QUICK_BACKEND=software
        mkdir -m700 $XDG_RUNTIME_DIR
        # A session bus, as on a desktop: players, batteries and the theme are found through it.
        export DBUS_SESSION_BUS_ADDRESS=$(dbus-daemon --config-file=${pkgs.dbus}/share/dbus-1/session.conf --fork --print-address)
        echo 'output HEADLESS-1 resolution 1920x1080' > sway.conf
        touch notch.log
        sway -c sway.conf > sway.log 2>&1 &
        sway=$!
        trap 'kill $sway $notch 2>/dev/null || true; cat sway.log; sed "s/\x1b\[[0-9;]*m//g" notch.log' EXIT
        for _ in $(seq 100); do [ -S $XDG_RUNTIME_DIR/wayland-1 ] && break; sleep 0.1; done
        [ -S $XDG_RUNTIME_DIR/wayland-1 ] || { echo "sway did not start"; exit 1; }
        export WAYLAND_DISPLAY=wayland-1
        notch > notch.log 2>&1 &
        notch=$!
        # Up to 30 seconds to start: a build machine can be slow.
        for _ in $(seq 150); do notch ipc call notch view open >/dev/null 2>&1 && break; sleep 0.2; done
        notch ipc call notch view open
        for theme in graphite outline bare album progress island; do
          notch ipc call notch theme $theme
          sleep 0.5
        done
        notch ipc call notch view picker
        sleep 0.5
        notch ipc call notch view closed
        sleep 1
        sed 's/\x1b\[[0-9;]*m//g' notch.log > clean.log
        if grep -E 'ERROR|TypeError|ReferenceError|is not defined|Unable to assign|Cannot assign|Binding loop' clean.log; then
          echo "The notch has QML errors"
          exit 1
        fi
        grep -q 'Configuration Loaded' clean.log || { echo "The notch did not start"; exit 1; }
        touch $out
      '';
}
