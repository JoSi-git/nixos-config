{ host, ... }:
{
  networking = {
    hostName = "${host}";
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
      wifi.powersave = false;
    };
    wireless.iwd = {
      enable = true;
      settings = {
        General = {
          RoamThreshold = -75;
          RoamThreshold5G = -80;
          RoamRetryInterval = 60;
        };
        Scan = {
          DisablePeriodicScan = true;
        };
      };
    };
    nameservers = [ "1.1.1.1" "9.9.9.9" ];
    
    firewall = {
      enable = false; 
      allowedTCPPorts = [ 22 80 443 59010 59011 ];
      allowedUDPPorts = [ ];
    };
  };

  boot.extraModprobeConfig = ''
    options iwlmvm power_scheme=1
    options iwlwifi power_save=0 uapsd_disable=1
  '';

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
      };
    };
  };
}
