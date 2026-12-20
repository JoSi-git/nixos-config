{ pkgs, config, ... }:
{
  home.packages = [ pkgs.rofi ];

  xdg = {
    configFile = {
      "rofi/config.rasi".text = builtins.replaceStrings [ "@HOME@" ] [ config.home.homeDirectory ] (builtins.readFile ./config.rasi);
      "rofi/theme.rasi".source = ./theme.rasi;
    };

    # Hide helper/settings entries from Rofi
    desktopEntries = let
      hide = {
        type = "Application";
        name = "";
        noDisplay = true;
      };
    in {
      micro = hide;
      nsnake = hide;
      qt5ct = hide;
      qt6ct = hide;
      rofi = hide;
      rofi-theme-selector = hide;
      xterm = hide;
    };
  };
}
