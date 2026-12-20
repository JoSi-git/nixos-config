{ lib, ... }:
{
  imports = [ ../../modules/core ];

  my = {
    role = "vm";
    desktop.enable = lib.mkDefault true;
    docker.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
  };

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
