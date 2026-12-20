{ lib, config, ... }:
{
  options.my.hardware.intelWifi.enable = lib.mkEnableOption "Intel Wi-Fi tuning (iwlwifi power saving off)";

  config = lib.mkIf config.my.hardware.intelWifi.enable {
    boot.extraModprobeConfig = ''
      options iwlmvm power_scheme=1
      options iwlwifi power_save=0 uapsd_disable=1
    '';
  };
}
