{ pkgs, ... }:
{
  imports = [
    ./exec-once.nix
    ./hypridle.nix
    ./hyprlock.nix
    ./lua.nix
    ./monitors.nix
    ./settings.nix
    ./share-picker.nix
    ./variables.nix
  ];

  home.packages = with pkgs; [
    cliphist
    dust
    glib
    grim
    hyprpicker
    imagemagick
    libnotify
    satty
    tesseract
    wl-clip-persist
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;

    configType = "lua";

    xwayland.enable = true;

    # variables = ["--all"] keeps exporting the whole environment rather
    # than the default five.
    systemd = {
      enable = true;
      variables = [ "--all" ];
      enableXdgAutostart = true;
    };
  };
}
