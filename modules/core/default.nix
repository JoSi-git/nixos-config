{ ... }:
{
  imports = [
    ./features
    ./hardware
    ./bootloader.nix
    ./network.nix
    ./nh.nix
    ./program.nix
    ./role.nix
    ./security.nix
    ./services.nix
    ./system.nix
    ./user.nix
  ];
}
