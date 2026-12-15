# notch

A notch at the top of your screen, made with [Quickshell](https://quickshell.org). It sits behind your windows while it is closed. Hover over it and it opens above them, with:

- the song playing in Spotify (or another player), with cover, controls, seek and volume
- the weather: now, high and low, chance of rain
- CPU and GPU load and temperatures, memory
- headset and mouse batteries
- the date

The palette button picks one of six themes. The pin stops it from opening on hover, so it opens on a click only. You can drag it anywhere, onto any monitor. Near the bottom of a screen it opens upward.

## What it needs

A Wayland desktop with the layer-shell protocol: KDE Plasma 6, Hyprland, Sway, niri, river and most others. **GNOME does not have it**, and X11 is not supported.

## Install

### NixOS (flake)

Add the flake to your inputs:

```nix
inputs.notch = {
  url = "github:gotoel/notch";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then add the module and turn it on. With NixOS alone:

```nix
# in nixosSystem { modules = [ ... ]; }
inputs.notch.nixosModules.default
{
  programs.notch = {
    enable = true;
    latitude = 40.71;
    longitude = -74.01;
    units = "fahrenheit";
  };
}
```

Or with Home Manager, use `inputs.notch.homeManagerModules.default` and the same `programs.notch` options in your home configuration. Either way, it starts with your graphical session. All options are in [nix/common.nix](nix/common.nix).

Only the package, without a service: `inputs.notch.packages.${system}.default`, or `inputs.notch.overlays.default` for `pkgs.notch`. To try it without installing anything:

```sh
nix run github:gotoel/notch
```

### CachyOS and Arch

```sh
git clone https://github.com/gotoel/notch
cd notch/packaging/arch
makepkg -si
systemctl --user enable --now notch
```

This installs `quickshell` and the icon font (`ttf-material-symbols-variable`) from the official repositories. Install `upower` too for the headset and mouse batteries.

### Other distributions

Install Quickshell, the Material Symbols Rounded font, `curl`, `jq` and `gawk`, then:

```sh
sudo make install PREFIX=/usr
systemctl --user enable --now notch
```

If the font is somewhere `make` doesn't look, give its path: `make install ICONS=/path/to/MaterialSymbolsRounded.ttf`.

If your desktop does not start `graphical-session.target` (Hyprland without uwsm, for example), start `notch` from its own autostart instead, such as `exec-once = notch` in Hyprland.

## Settings

Themes, size, what the closed notch shows and where you dragged it are all set on the notch itself and saved in `~/.local/state/notch/settings.json`.

The rest comes from environment variables. With the systemd service, copy [env.example](env.example) to `~/.config/notch/env` and restart the notch with `systemctl --user restart notch`. On NixOS, use the module's options instead.

| Variable | Module option | What it does |
|---|---|---|
| `NOTCH_LAT`, `NOTCH_LON` | `latitude`, `longitude` | Where the weather is for. Unset, the notch shows "No weather". |
| `NOTCH_UNITS` | `units` | `celsius` (default) or `fahrenheit` |
| `NOTCH_PLAYER` | `player` | The player to follow: part of its MPRIS name. Default `spotify`. |
| `NOTCH_FONT` | `font` | Font of all text. Default: your desktop's font. |
| `NOTCH_AT` | `monitor` | The monitor to start on, by its top left corner, `x,y`. Default: the first one. |
| `NOTCH_HEADSET`, `NOTCH_MOUSE` | `headset`, `mouse` | For a device that reports no type: part of its model name, as `upower -d` shows it. |

The weather comes from [Open-Meteo](https://open-meteo.com), which needs no account or key. GPU numbers come from `nvidia-smi` on Nvidia cards, or from the driver's own counters on AMD cards.

## Scripts

```sh
notch ipc call notch view open     # or picker, or closed
notch ipc call notch theme island  # graphite, outline, bare, album, progress, island
```

## License

[MIT](LICENSE)
