{ pkgs, lib, config, ... }:
{
  options.my.hardware.asus.enable = lib.mkEnableOption "ASUS laptop support (asusd, hotkeys, keyboard light)";

  config = lib.mkIf config.my.hardware.asus.enable {
    # Fn+F12 airplane key: asus_wireless toggles rfkill on its own, WMI sends 0x88
    boot.blacklistedKernelModules = [ "asus_wireless" ];

    services.udev.extraHwdb = ''
      evdev:name:Asus WMI hotkeys:*
       KEYBOARD_KEY_88=reserved
    '';

    services.asusd.enable = true;

    environment.systemPackages = [ pkgs.asusctl ];

    systemd.services.asus-kbd-light = {
      description = "Set Keyboard Backlight to Static White using asusctl aura";
      after = [ "multi-user.target" "asusd.service" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "oneshot";
        ExecStart = ''
          ${pkgs.asusctl}/bin/asusctl aura effect static -c ffffff
        '';
        RemainAfterExit = true;
      };
    };
  };
}
