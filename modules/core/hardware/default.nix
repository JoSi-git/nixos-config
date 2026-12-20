{ ... }:
{
  imports = [
    ./asus.nix
    ./intel-wifi.nix
    ./nvidia.nix
  ];

  hardware.enableAllFirmware = true;

  services.hardware.bolt.enable = true;
}
