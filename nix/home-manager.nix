{
  config,
  lib,
  pkgs,
  ...
}:
let
  common = import ./common.nix { inherit lib pkgs; };
  cfg = config.programs.notch;
  # /usr/bin too, for Home Manager on other distributions.
  path = lib.concatMapStringsSep ":" (p: "${p}/bin") (
    common.path
    ++ [
      "/usr/local"
      "/usr"
    ]
  );
in
{
  options.programs.notch = common.options;

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    systemd.user.services.notch = {
      Unit = {
        Description = common.description;
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        # Quoted: a font name may have spaces.
        Environment = lib.mapAttrsToList (k: v: ''"${k}=${v}"'') (common.env cfg // { PATH = path; });
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
