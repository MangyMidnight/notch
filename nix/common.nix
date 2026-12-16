# What the NixOS and Home Manager modules share: the options, and the environment they become.
{ lib, pkgs }:
let
  inherit (lib) mkOption types;
  optional =
    type: example: description:
    mkOption {
      type = types.nullOr type;
      default = null;
      inherit example description;
    };
in
{
  options = {
    enable = lib.mkEnableOption "the notch, started with the graphical session";
    package = mkOption {
      type = types.package;
      default = pkgs.callPackage ./package.nix { };
      defaultText = lib.literalMD "notchd, built with your nixpkgs";
      description = "The notchd package.";
    };
    latitude = optional (types.either types.float types.str) 40.71 "Latitude for the weather.";
    longitude = optional (types.either types.float types.str) (-74.01) "Longitude for the weather.";
    units =
      optional
        (types.enum [
          "celsius"
          "fahrenheit"
        ])
        "fahrenheit"
        "The weather's temperature unit. Null: from the locale (LC_MEASUREMENT), Fahrenheit in the US. CPU and GPU temperatures are always °C.";
    player =
      optional types.str "spotify"
        "Follow only this player, by part of its MPRIS name. Null: whichever music is playing; browser videos are skipped.";
    font = optional types.str "Inter" "Font of all text. Null: the desktop's own.";
    monitor =
      optional types.str "0,0"
        ''Which monitor until it is dragged elsewhere: its top left corner, "x,y".'';
    headset =
      optional types.str "Arctis"
        "Part of a device's model name, to show it as a headset when it says it is something else.";
    mouse =
      optional types.str "PRO X"
        "Part of a device's model name, to show it as a mouse when it says it is something else.";
    environment = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "More environment variables for the notch.";
    };
  };

  env =
    cfg:
    lib.filterAttrs (_: v: v != null) {
      NOTCH_LAT = if cfg.latitude == null then null else toString cfg.latitude;
      NOTCH_LON = if cfg.longitude == null then null else toString cfg.longitude;
      NOTCH_UNITS = cfg.units;
      NOTCH_PLAYER = cfg.player;
      NOTCH_FONT = cfg.font;
      NOTCH_AT = cfg.monitor;
      NOTCH_HEADSET = cfg.headset;
      NOTCH_MOUSE = cfg.mouse;
    }
    // cfg.environment;

  # nvidia-smi and the music player are found in the system's and the user's profiles.
  path = [
    "/run/wrappers"
    "/run/current-system/sw"
    "/etc/profiles/per-user/%u"
    "%h/.nix-profile"
  ];

  description = "Desktop notch with music, weather and at-a-glance info";
}
