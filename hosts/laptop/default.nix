{ pkgs, config, lib, ... }:
{
  imports = [ ../../modules/core ];

  my = {
    role = "laptop";
    desktop.enable = lib.mkDefault true;
    docker.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
    gaming.enable = lib.mkDefault true;
    onepassword.enable = lib.mkDefault true;
    printing.enable = lib.mkDefault true;
  };

  environment.systemPackages = with pkgs; [
    acpi
    brightnessctl
    powertop
    python3
    config.boot.kernelPackages.cpupower
    cpupower-gui
  ];

  services = {
    power-profiles-daemon.enable = true;

    upower = {
      enable = true;
      percentageLow = 20;
      percentageCritical = 5;
      percentageAction = 3;
      criticalPowerAction = "PowerOff";
    };

    udev.extraRules = ''
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ACTION=="change", RUN+="${pkgs.systemd}/bin/systemctl start --no-block power-profile-auto.service"
    '';
  };

  systemd.services.power-profile-auto = {
    description = "Switch power profile on AC/battery change";
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.power-profiles-daemon pkgs.coreutils ];
    serviceConfig.Type = "oneshot";
    script = ''
      profile=power-saver
      for ps in /sys/class/power_supply/*; do
        [ "$(cat "$ps/type" 2>/dev/null)" = "Mains" ] || continue
        [ "$(cat "$ps/online" 2>/dev/null)" = "1" ] && profile=performance
      done
      powerprofilesctl set "$profile"
    '';
  };
}
