{ pkgs, lib, config, username, ... }:
{
  options.my.desktop.enable = lib.mkEnableOption "Hyprland desktop with login, portals and sound";

  config = lib.mkIf config.my.desktop.enable {
    services = {
      xserver = {
        enable = true;
        xkb.layout = "ch";
        xkb.variant = "de";
      };

      displayManager.autoLogin = {
        enable = true;
        user = "${username}";
      };

      libinput.enable = true;

      pulseaudio.enable = false;
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        extraConfig.pipewire."92-low-latency" = {
          "context.properties" = {
            "default.clock.rate" = 48000;
            "default.clock.quantum" = 256;
            "default.clock.min-quantum" = 64;
            "default.clock.max-quantum" = 1024;
          };
        };
      };

      udev.packages = [ pkgs.headsetcontrol ];
    };

    hardware.alsa.enablePersistence = true;

    security.pam.services.hyprlock = {
      enableGnomeKeyring = true;
      nodelay = true;
    };

    programs.hyprland.enable = true;

    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      config = {
        common = {
          default = [ "gtk" ];
        };
        hyprland = {
          default = [ "gtk" "hyprland" ];
          "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
        };
      };

      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    };

    environment.systemPackages = with pkgs; [
      pavucontrol
      headsetcontrol
    ];
  };
}
