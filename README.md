<div align="center">

# notch

**Your music, the weather and your PC, in a notch at the top of your screen.**

<img src="docs/hero.gif" width="640" alt="The notch opening to show the song, controls, weather, temperatures and batteries">

</div>

It stays behind your windows until you hover over it. Then it opens on top of everything, with the song that's playing (from Spotify, any other music app, or music sites like YouTube Music in your browser; it follows whichever is playing and skips videos) and bars that move with it, player controls, the weather, CPU and GPU temperatures, and the batteries of your wireless devices: headset, mouse, controller, phone and more, found by themselves.

## Install

**CachyOS / Arch**

```sh
git clone https://github.com/gotoel/notch
cd notch/packaging/arch && makepkg -si
systemctl --user enable --now notch
```

**NixOS**: add the flake, then turn it on.

```nix
# flake.nix
inputs.notch.url = "github:gotoel/notch";

# in your modules
imports = [ inputs.notch.nixosModules.default ];   # or homeManagerModules.default
programs.notch.enable = true;
```

**Just trying it?** Run `nix run github:gotoel/notch`.

That's it. Move your mouse to the top of the screen.

> Needs a Wayland desktop: KDE Plasma, Hyprland, Sway, niri and most others work. GNOME and X11 don't.

## Make it yours

Five styles, any colour (your desktop's, the album's or your own), three sizes, and what the notch shows, closed and open: all from the customize button on the open notch.

<div align="center"><img src="docs/showcase.gif" width="560" alt="The closed notch changing style, colour, size and what it shows"></div>

## Weather and other settings

Set where you are for the weather. Everything else is optional.

**Arch and others:** put these in `~/.config/notch/env`, then run `systemctl --user restart notch`.

```sh
NOTCH_LAT=40.71
NOTCH_LON=-74.01
NOTCH_UNITS=fahrenheit
```

**NixOS:**

```nix
programs.notch = {
  enable = true;
  latitude = 40.71;
  longitude = -74.01;
  units = "fahrenheit";
};
```

<details>
<summary>All settings</summary>

| Variable | NixOS option | What it does |
|---|---|---|
| `NOTCH_LAT`, `NOTCH_LON` | `latitude`, `longitude` | Where the weather is for. Unset, there is no weather. |
| `NOTCH_UNITS` | `units` | The weather's unit, `celsius` or `fahrenheit`. Default: from your locale, Fahrenheit in the US. CPU and GPU temperatures are always °C. |
| `NOTCH_PLAYER` | `player` | Follow only this player, by part of its MPRIS name, such as `spotify`. Default: whichever music is playing; browser videos are skipped. |
| `NOTCH_FONT` | `font` | Font of all text. Default: your desktop's font. |
| `NOTCH_AT` | `monitor` | The monitor to start on, by its top left corner: `x,y`. Default: the first one. |
| `NOTCH_HEADSET`, `NOTCH_MOUSE` | `headset`, `mouse` | Every battery shows by itself. For a device that says it is something else (some Logitech mice claim to be keyboards; `upower -d` shows what each says): part of its name, to show it as a headset or mouse. |

The weather is from [Open-Meteo](https://open-meteo.com), which needs no account. GPU numbers work on Nvidia and AMD cards. The bars move with the sound playing through [cava](https://github.com/karlstav/cava), which comes along on NixOS (on Arch: `pacman -S cava`); without it they move at random. Each bar adjusts to the song, so quiet ones move them as much as loud ones. Choices made on the notch are kept in `~/.local/state/notch/settings.json`.

</details>

<details>
<summary>Other distributions</summary>

Install Quickshell, the Material Symbols Rounded font, `curl`, `jq` and `gawk` (and `cava`, for bars that follow the music), then:

```sh
sudo make install PREFIX=/usr
systemctl --user enable --now notch
```

If your desktop doesn't start `graphical-session.target` (Hyprland without uwsm, for example), start `notch` from its autostart instead, such as `exec-once = notch`.

</details>

<details>
<summary>Scripting</summary>

```sh
notch ipc call notch view open      # or picker, or closed
notch ipc call notch style island   # graphite, outline, bare, progress (the fill), island
notch ipc call notch colour album   # system, album, or a colour such as '#4fb3ff'
notch ipc call notch top true       # stay on top of everything; false to stay behind windows
notch ipc call notch lock true      # open on a click only
notch ipc call notch items time,weather                 # what the closed notch shows
notch ipc call notch openItems weather,cpu,gpu,memory   # what the open notch shows below the song
```

</details>

## Credits

Made with [Quickshell](https://quickshell.org). Icons are [Material Symbols](https://fonts.google.com/icons). The songs and covers in the GIFs are made up; `docs/demo/record.sh` records them again.

[MIT License](LICENSE)
