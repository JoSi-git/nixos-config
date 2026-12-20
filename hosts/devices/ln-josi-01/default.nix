{ lib, username, ... }:
{
  imports = [
    ../../laptop
    ./hardware-configuration.nix
  ];

  my = {
    keyboard = { layout = "ch"; variant = "de"; };
    display.primary = "eDP-1";
    boot.refind.enable = true;
    hardware = {
      asus.enable = true;
      intelWifi.enable = true;
      nvidia.mode = "hybrid";
    };
  };

  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:6:0:0";
    nvidiaBusId = "PCI:1:0:0";
  };

  boot.lanzaboote.enable = true;

  swapDevices = lib.mkForce [{
    device = "/dev/disk/by-partuuid/faaa974b-7ac0-4d93-bd2b-fbe5388c7268";
    randomEncryption = {
      enable = true;
      allowDiscards = true;
    };
  }];

  fileSystems."/home/${username}/Games" = {
    device = "UUID=61cd1dd8-88ab-41d6-ab13-eee34cde0923";
    fsType = "ext4";
    options = [ "defaults" "noatime" "nofail" "x-systemd.device-timeout=15s" ];
  };

  # Windows SSD (Samsung MZVLQ1T0): hidden from udisks so it never shows up or gets mounted
  services.udev.extraRules = ''
    SUBSYSTEM=="block", ENV{ID_WWN}=="eui.002538d31143d291", ENV{UDISKS_IGNORE}="1", ENV{UDISKS_AUTO}="0"
  '';
}
