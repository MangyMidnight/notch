{
  config,
  lib,
  pkgs,
  ...
}:
let
  common = import ./common.nix { inherit lib pkgs; };
  cfg = config.programs.notchd;
in
{
  # programs.notch, the name before 2026-12-15, still works: each option by itself, so definitions
  # such as lib.mkIf keep working.
  imports = map (
    name: lib.mkAliasOptionModule [ "programs" "notch" name ] [ "programs" "notchd" name ]
  ) (builtins.attrNames common.options);

  options.programs.notchd = common.options;

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    systemd.user.services.notchd = {
      inherit (common) description path;
      # So `systemctl --user start notch`, from before the rename, still works.
      aliases = [ "notch.service" ];
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      environment = common.env cfg;
      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
