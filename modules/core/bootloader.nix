{ pkgs, lib, config, ... }:
{
  environment.systemPackages = [ pkgs.sbctl ];

  boot = {
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot = {
        enable = lib.mkDefault (!config.boot.lanzaboote.enable);
        consoleMode = "auto";
        configurationLimit = 10;
      };
    };

    lanzaboote = {
      enable = lib.mkDefault false;
      pkiBundle = "/var/lib/sbctl";
      configurationLimit = 10;
    };

    kernelPackages = pkgs.linuxPackages_zen;

    # Silent boot
    kernelParams = [
      "quiet"
      "splash"
      "rd.systemd.show_status=false"
      "rd.udev.log_level=3"
      "udev.log_priority=3"
      "boot.shell_on_fail"
    ];
    consoleLogLevel = 0;

    plymouth = {
      enable = true;
      theme = lib.mkForce "connect";
      themePackages = with pkgs; [
        (adi1090x-plymouth-themes.override {
          selected_themes = [ "connect" ];
        })
      ];
    };
  };

  # To avoid systemd services hanging on shutdown
  systemd.settings.Manager = { DefaultTimeoutStopSec = "10s"; };
}
