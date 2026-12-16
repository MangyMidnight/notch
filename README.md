<div align="center">

# notch

**Your music, the weather and your PC, in a notch at the top of your screen.**

<img src="docs/hero.gif" width="640" alt="The notch opening to show the song, controls, weather, temperatures and batteries">

</div>

Hidden behind your windows until you hover. Opens to show:

- the song playing, from any music app or music site, with controls
- weather, CPU and GPU temperatures
- batteries of your wireless devices

## Customize

<div align="center"><img src="docs/showcase.gif" width="560" alt="The closed notch changing style, colour, size and what it shows"></div>

## Install

**Arch / CachyOS**

```sh
git clone https://github.com/gotoel/notch
cd notch/packaging/arch && makepkg -si
```

**NixOS**

```nix
inputs.notch.url = "github:gotoel/notch";
imports = [ inputs.notch.nixosModules.default ];   # or homeManagerModules.default
programs.notch.enable = true;
```

**Try it:** `nix run github:gotoel/notch`

It starts with your desktop from your next login (`systemctl --user start notch` for right away). Then move your mouse to the top of the screen.

> Wayland only (KDE, COSMIC, Hyprland, Sway, niri…). Not GNOME or X11. On Hyprland or Sway without uwsm, start it from their config: `exec-once = notch` or `exec notch`.

## Sources

- Follows whatever music is playing; skips videos.
- Wrong guess? **Customize → Sources**: Block, Auto or Allow per app, or per site in a browser.
- Several playing? Click a bubble beside the song to pick one.

## Weather

```sh
# ~/.config/notch/env, then: systemctl --user restart notch
NOTCH_LAT=40.71
NOTCH_LON=-74.01
```

NixOS: `programs.notch.latitude` / `longitude`.

<details><summary>All settings</summary>


| Variable | NixOS option | What it does |
|---|---|---|
| `NOTCH_LAT`, `NOTCH_LON` | `latitude`, `longitude` | Where the weather is for. Unset, there is no weather. |
| `NOTCH_UNITS` | `units` | The weather's unit, `celsius` or `fahrenheit`. Default: from your locale, Fahrenheit in the US. CPU and GPU temperatures are always °C. |
| `NOTCH_PLAYER` | `player` | Follow only this player, by part of its MPRIS name, such as `spotify`, whatever the Sources tab says. Default: whichever music is playing, as the Sources tab allows; browser videos are skipped. |
| `NOTCH_FONT` | `font` | Font of all text. Default: your desktop's font. |
| `NOTCH_AT` | `monitor` | The monitor the first notch starts on, by its top left corner: `x,y`. Default: the first one. |
| `NOTCH_HEADSET`, `NOTCH_MOUSE` | `headset`, `mouse` | Every battery shows by itself. For a device that says it is something else (some Logitech mice claim to be keyboards; `upower -d` shows what each says): part of its name, to show it as a headset or mouse. |

- The weather is from [Open-Meteo](https://open-meteo.com), which needs no account.
- GPU numbers work on Nvidia and AMD cards.
- The bars move with the sound through [cava](https://github.com/karlstav/cava), which comes along on NixOS (on Arch: `pacman -S cava`). Without it they move at random. Each bar adjusts to the song, so quiet songs move them as much as loud ones.
- Choices made on the notches are kept in `~/.local/state/notch/settings.json`.

</details>
<details><summary>Other distributions</summary>

Install Quickshell, the Material Symbols Rounded font, `curl`, `jq` and `gawk` (and `cava`, for bars that follow the music), then:

```sh
sudo make install PREFIX=/usr
systemctl --user enable --now notch
```

If your desktop doesn't start `graphical-session.target` (Hyprland without uwsm, for example), start `notch` from its autostart instead, such as `exec-once = notch`.

</details>
<details><summary>Scripting</summary>

```sh
notch ipc call notch view open      # or picker, sources (its Sources tab), or closed
notch ipc call notch style island   # graphite, outline, transparent, glass (or bare), progress (the fill), island
notch ipc call notch colour album   # system, album, or a colour such as '#4fb3ff'
notch ipc call notch top true       # stay on top of everything; false to stay behind windows
notch ipc call notch lock true      # open on a click only
notch ipc call notch items time,weather                 # what the closed notch shows
notch ipc call notch openItems weather,cpu,gpu,memory   # what the open notch shows below the song
```

These change every notch, and `view` the first. For one notch, by its number in `list`:

```sh
notch ipc call notch list           # every notch, numbered from 1, with where it is and how it looks
notch ipc call notch at 2 style bare
notch ipc call notch clone 1        # beside it, on the same monitor
notch ipc call notch close 2        # the last one closes the notch until it's started again
```

Players, for every notch:

```sh
notch ipc call notch sources                  # every source with its rule, and which are open
notch ipc call notch rule vlc block           # allow, block or auto
notch ipc call notch rule firefox/youtube.com block   # one site of a browser
notch ipc call notch follow mpv               # follow this one now; follow "" to let it choose again
```

</details>

## Credits

[Quickshell](https://quickshell.org) · [Material Symbols](https://fonts.google.com/icons) · [MIT License](LICENSE)
