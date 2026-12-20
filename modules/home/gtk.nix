{ pkgs, ... }:
{
  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
    gyre-fonts
    twemoji-color-font
    noto-fonts-color-emoji

    (runCommand "alfa-slab-one" {} ''
      mkdir -p $out/share/fonts/truetype
      cp ${./fonts}/AlfaSlabOne-Regular.ttf $out/share/fonts/truetype/
    '')
  ];

  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    name = "Nordzy-cursors";
    package = pkgs.nordzy-cursor-theme;
    size = 22;

    hyprcursor.enable = true;
    hyprcursor.size = 22;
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
