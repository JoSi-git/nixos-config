{ lib, ... }:
{
  imports = [ ../../modules/core ];

  my = {
    role = "desktop";
    desktop.enable = lib.mkDefault true;
    docker.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
    gaming.enable = lib.mkDefault true;
    onepassword.enable = lib.mkDefault true;
    printing.enable = lib.mkDefault true;
  };

  powerManagement.cpuFreqGovernor = "performance";
}
