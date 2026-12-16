#!/usr/bin/env bash
# Records the README's GIFs on a hidden desktop: headless sway, a private D-Bus, a pretend
# music player and the notch from this checkout. Nothing shows on your screen.
#
#   nix shell nixpkgs#{sway,wf-recorder,gifski,ffmpeg,dbus} \
#     --impure --expr '(import <nixpkgs> {}).python3.withPackages (p: [p.dbus-next p.pillow])'
#   docs/demo/record.sh [SCENE...]     # default: every scene; GIFs land in docs/
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)

if [[ ${1:-} != --inside ]]; then
  if [[ -n ${KEEP:-} ]]; then work=$KEEP && mkdir -p "$work"; else
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
  fi
  notch=$(nix build --no-link --print-out-paths "$repo#notchd")
  python3 "$here/art.py" "$work"
  cat >"$work/sway.conf" <<EOF
output HEADLESS-1 resolution 2560x1440 scale 2 bg $work/wall.png fill
default_border none
seat seat0 hide_cursor 1
exec bash "$0" --inside "$work" "$notch" ${*:-hero showcase}
EOF
  unset WAYLAND_DISPLAY DISPLAY SWAYSOCK
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
    dbus-run-session --config-file="$(dirname "$(readlink -f "$(command -v dbus-daemon)")")/../share/dbus-1/session.conf" -- sway -c "$work/sway.conf" 2>"$work/sway.log" || { tail -20 "$work/sway.log"; exit 1; }
  for clip in "$work"/*.mkv; do
    name=$(basename "$clip" .mkv)
    mkdir -p "$work/$name"
    ffmpeg -loglevel error -i "$clip" -vf fps=50 "$work/$name/%04d.png"
    width=$(ffprobe -v error -select_streams v -show_entries stream=width -of csv=p=0 "$clip")
    gifski --quiet --fps 50 --quality 92 --width "$width" -o "$repo/docs/$name.gif" "$work/$name"/*.png
  done
  ls -la "$repo"/docs/*.gif
  exit
fi

# ---- inside the hidden desktop
work=$2 notch=$3
shift 3
log=$work/inside.log
exec >>"$log" 2>&1

export XDG_STATE_HOME=$work/state NOTCH_FONT="Segoe UI" NOTCH_LAT=40.71 NOTCH_LON=-74.01 NOTCH_UNITS=fahrenheit
# Its own config, so "System" colours are the same wherever this runs: a dark KDE scheme with a
# purple accent.
export XDG_CONFIG_HOME=$work/config
mkdir -p "$XDG_CONFIG_HOME"
cat >"$XDG_CONFIG_HOME/kdeglobals" <<'KDE'
[General]
AccentColor=142,58,167

[Colors:View]
DecorationFocus=183,99,203

[Colors:Window]
BackgroundNormal=30,30,30
ForegroundNormal=232,232,232
ForegroundInactive=150,150,150
KDE
# No sound here: the bars dance to a made-up beat.
export NOTCH_BARS="python3 $here/bars.py"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_STATE_HOME/notchd"
echo '{"style":"graphite","colour":"system","size":"small","show":["weather","cpu"]}' >"$XDG_STATE_HOME/notchd/settings.json"
# Batteries are the real ones of this PC. This mouse's receiver says it is a keyboard.
export NOTCH_MOUSE=${NOTCH_MOUSE:-PRO X}
python3 "$here/player.py" "$work" &
sleep 1
"$notch/bin/notchd" &
sleep 4

ipc() { "$notch/bin/notchd" ipc call notch "$@"; }
player() {
  dbus-send --session --type=method_call --dest=org.mpris.MediaPlayer2.spotify \
    /org/mpris/MediaPlayer2 "org.mpris.MediaPlayer2.Player.$1"
}

# record NAME WIDTH HEIGHT: films the top centre of the screen until `stop`. The screen is
# 1280x720 at twice the pixels, so the GIFs are sharp on high-density screens.
record() {
  wf-recorder -y -o HEADLESS-1 -r 50 -g "$(((1280 - $2) / 2)),0 $2x$3" -c libx264rgb -p crf=0 -p preset=ultrafast \
    -f "$work/$1.mkv" &
  rec=$!
  sleep 0.6 # wf-recorder's first frames come late
}
stop() {
  kill -INT "$rec"
  wait "$rec" || true
}

scene_hero() {
  ipc style graphite
  ipc colour system
  sleep 1
  record hero 640 370
  sleep 1
  ipc view open
  sleep 2.6
  player Next
  sleep 2.4
  ipc view closed
  sleep 1.6
  stop
}

# One short loop of the closed notch per style, for the grid in the README.
scene_styles() {
  ipc view closed
  ipc colour system
  for t in graphite outline bare progress island; do
    ipc style "$t"
    sleep 0.6
    record "style-$t" 400 48
    sleep 2
    stop
  done
  ipc style graphite
}

# The colour changing on the closed notch: system, the album's, then a few custom ones.
scene_colours() {
  ipc view closed
  ipc style graphite
  ipc colour system
  sleep 0.6
  record colours 400 48
  for c in album '#4fb3ff' '#ff9f5a' '#5fd38d' system; do
    sleep 1.1
    ipc colour "$c"
  done
  sleep 1.1
  stop
}

# One loop of the closed notch changing style, colour, size and what it shows, for the README.
scene_showcase() {
  ipc view closed
  ipc style graphite
  ipc colour system
  ipc size small
  ipc items weather,cpu
  sleep 1
  record showcase 800 72
  step() { sleep 1.5; for a in "$@"; do ipc ${a/=/ }; done; }
  step colour=album
  step style=outline colour=#4fb3ff
  step size=medium items=time,weather,cpu,gpu
  step style=progress colour=#ff9f5a
  step style=island size=small items=weather
  step style=bare colour=#5fd38d items=date,weather,cpu
  step size=large
  step style=graphite colour=system size=small items=weather,cpu
  sleep 1.5
  stop
}

# The customize menu, its colour and style changing while it is open.
scene_customize() {
  ipc style graphite
  ipc colour system
  ipc view picker
  sleep 1.5
  record customize 460 720
  sleep 1.2
  ipc colour album
  sleep 1.2
  ipc colour '#4fb3ff'
  sleep 1.2
  ipc style progress
  sleep 1.2
  ipc style graphite
  ipc colour system
  sleep 1.2
  stop
  ipc view closed
}

for s in "$@"; do "scene_$s"; done
echo "recorded: $*"
kill $(jobs -p) 2>/dev/null || true
swaymsg exit
