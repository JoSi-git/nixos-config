{ config, pkgs, ... }:
let
  localConfigDir = "${config.home.homeDirectory}/nixos-config/modules/home/quickshell/config";
in
{
  home.file.".config/quickshell".source = config.lib.file.mkOutOfStoreSymlink localConfigDir;
  programs.quickshell.enable = true;
  home.packages = with pkgs; [
    qt6.qtwayland
    kdePackages.qt5compat
    cava
    psmisc
  ];
}
