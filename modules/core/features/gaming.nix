{ pkgs, lib, config, ... }:
{
  options.my.gaming.enable = lib.mkEnableOption "Steam and Gamescope";

  config = lib.mkIf config.my.gaming.enable {
    programs = {
      steam = {
        enable = true;

        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = false;

        gamescopeSession.enable = true;

        extraCompatPackages = [ pkgs.proton-ge-bin ];
        protontricks.enable = true;
      };

      gamescope = {
        enable = true;
        capSysNice = false;
        args = [
          "--expose-wayland"
        ];
      };
    };
  };
}
