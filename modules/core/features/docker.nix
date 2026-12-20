{ pkgs, lib, config, username, ... }:
{
  options.my.docker.enable = lib.mkEnableOption "Docker";

  config = lib.mkIf config.my.docker.enable {
    virtualisation.docker = {
      enable = true;
      enableOnBoot = false;
    };

    users.users.${username}.extraGroups = [ "docker" ];

    environment.systemPackages = with pkgs; [
      docker
      docker-compose
    ];
  };
}
