{ pkgs, ... }:
{
  home.packages = with pkgs; [
    cliphist
    direnv
    dust
    glib
    grim
    grimblast
    hyprpicker
    imagemagick
    libnotify
    satty
    awww
    slurp
    tesseract
    wayland
    wf-recorder
    wl-clip-persist
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;

    configType = "lua";

    xwayland = {
      enable = true;
      #hidpi = true;
    };

    # variables = ["--all"] keeps exporting the whole environment rather
    # than the default five.
    systemd = {
      enable = true;
      variables = [ "--all" ];
      enableXdgAutostart = true;
    };
  };
}
