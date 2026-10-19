{ pkgs, ... }:
{
  home.packages = with pkgs; [ swayosd ];

  wayland.windowManager.hyprland.extraLuaFiles."30-swayosd" = ./lua/30-swayosd.lua;

  xdg.configFile."swayosd/style.css".text = ''
    * {
      font-family: monospace;
      font-weight: bold;
      font-size: 15pt;
      color: #E2E4E3;
    }

    window {
      padding: 0px 10px;
      border-radius: 25px;
      border: 10px;
      background: alpha(#0B1119, 0.99);
    }

    #container {
      margin: 15px;
    }

    progressbar:disabled,
    image:disabled {
      opacity: 0.95;
    }

    progressbar {
      min-height: 6px;
      border-radius: 999px;
      background: transparent;
      border: none;
    }

    trough {
      min-height: inherit;
      border-radius: inherit;
      border: none;
      background: alpha(#E2E4E3, 0.2);
    }

    progress {
      min-height: inherit;
      border-radius: inherit;
      border: none;
      background: #E2E4E3;
    }
  '';
}

