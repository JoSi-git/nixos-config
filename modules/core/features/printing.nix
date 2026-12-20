{ pkgs, lib, config, username, ... }:
{
  options.my.printing.enable = lib.mkEnableOption "CUPS printing with HP drivers";

  config = lib.mkIf config.my.printing.enable {
    services.printing = {
      enable = true;
      drivers = with pkgs; [
        hplip
        cups-filters
      ];
    };

    users.users.${username}.extraGroups = [ "lp" ];

    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    environment.systemPackages = with pkgs; [
      system-config-printer
      hplipWithPlugin
    ];
  };
}
