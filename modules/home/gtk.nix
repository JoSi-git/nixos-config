{ pkgs, lib, ... }:
{
  fonts.fontconfig.enable = true;

  home = {
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      nerd-fonts.symbols-only
      gyre-fonts
      twemoji-color-font
      noto-fonts-color-emoji

      (runCommand "alfa-slab-one" { } ''
        mkdir -p $out/share/fonts/truetype
        cp ${./fonts}/AlfaSlabOne-Regular.ttf $out/share/fonts/truetype/
      '')
    ];

    pointerCursor = {
      enable = true;
      gtk.enable = true;
      x11.enable = true;
      name = "Nordzy-cursors";
      package = pkgs.nordzy-cursor-theme;
      size = 22;

      hyprcursor = {
        enable = true;
        size = 22;
      };
    };

    sessionVariables.HYPRCURSOR_THEME = lib.mkForce "Nordzy-hyprcursors";
  };

  gtk = {
    enable = true;
    gtk3.extraConfig.gtk-menu-images = true;

    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };
}
