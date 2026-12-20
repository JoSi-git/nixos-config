{ lib, ... }:
{
  
  imports = [ ../../modules/core ];

  my = {
    role = "vm";
    desktop.enable = lib.mkDefault true;
    docker.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
  };

  # kvm/qemu doesn't use UEFI by default, so GRUB replaces systemd-boot
  boot.loader.systemd-boot.enable = false;
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/vda";
  boot.loader.grub.useOSProber = false;

  # key-only SSH: add keys via users.users.<name>.openssh.authorizedKeys.keys on the device
  services.openssh = {
    enable = true;
    ports = [ 22 ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
}
