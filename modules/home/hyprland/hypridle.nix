{ pkgs, lib, osConfig, ... }:
let
  laptop = osConfig.my.role == "laptop";
in
{
  home.packages = [ pkgs.hypridle ];

  xdg.configFile."hypr/hypridle.conf".text = ''
    general {
      lock_cmd = pidof hyprlock || hyprlock
      before_sleep_cmd = loginctl lock-session
      after_sleep_cmd = hyprctl dispatch dpms on
    }
  '' + lib.optionalString laptop ''

    listener {
      timeout = 300
      on-timeout = brightnessctl -s set 10
      on-resume = brightnessctl -r
    }
  '' + ''

    listener {
      timeout = 600
      on-timeout = loginctl lock-session
    }

    listener {
      timeout = 630
      on-timeout = hyprctl dispatch dpms off
      on-resume = hyprctl dispatch dpms on${lib.optionalString laptop " && brightnessctl -r"}
    }
  '';
}
