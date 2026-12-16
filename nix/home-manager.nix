{
  config,
  lib,
  pkgs,
  ...
}:
let
  common = import ./common.nix { inherit lib pkgs; };
  cfg = config.programs.notchd;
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
  # programs.notch, the name before 2026-12-15, still works: each option by itself, so definitions
  # such as lib.mkIf keep working.
  imports = map (
    name: lib.mkAliasOptionModule [ "programs" "notch" name ] [ "programs" "notchd" name ]
  ) (builtins.attrNames common.options);

  options.programs.notchd = common.options;

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    systemd.user.services.notchd = {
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
    # So `systemctl --user start notch`, from before the rename, still works. systemd takes a unit
    # for another name of notchd.service only through a link beside it, by its bare name, which
    # home.file can't make (Install.Alias makes none in Home Manager).
    home.activation.notchdOldName = lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "linkGeneration" ] ''
      run ln -sfn notchd.service "${config.xdg.configHome}/systemd/user/notch.service"
    '';
  };
}
