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
    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "1.1.1.1#one.one.one.one"
    ];
    
    firewall.enable = true;
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = "true";
      DNSSEC = "allow-downgrade";
      Domains = [ "~." ];
      FallbackDNS = [ ];
    };
  };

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
