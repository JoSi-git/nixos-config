{ pkgs, lib, config, ... }:
let
  cfg = config.my.boot.refind;
  dir = "${config.boot.loader.efi.efiSysMountPoint}/EFI/refind";

  refindConf = pkgs.writeText "refind.conf" ''
    timeout 7
    use_nvram false
    dont_scan_dirs +,EFI/Linux,EFI/nixos
    include themes/theme.conf
    hideui reboot,fwsetup
  '';

  theme = ../../wallpapers/refind/themes;
in
{
  options.my.boot.refind.enable = lib.mkEnableOption "rEFInd config and theme on the ESP";

  config = lib.mkIf cfg.enable {
    systemd.services.refind-config = {
      description = "Install rEFInd config and theme";
      wantedBy = [ "multi-user.target" ];
      unitConfig.RequiresMountsFor = config.boot.loader.efi.efiSysMountPoint;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      path = [ pkgs.coreutils pkgs.diffutils ];
      script = ''
        set -euo pipefail
        dir=${lib.escapeShellArg dir}

        if [ ! -f "$dir/refind_x64.efi" ]; then
          echo "$dir/refind_x64.efi missing, nothing to do"
          exit 0
        fi

        if [ ! -e "$dir/refind.conf.pre-nix" ] && [ -f "$dir/refind.conf" ]; then
          cp "$dir/refind.conf" "$dir/refind.conf.pre-nix"
        fi
        if [ ! -e "$dir/themes.pre-nix" ] && [ -d "$dir/themes" ]; then
          cp -r "$dir/themes" "$dir/themes.pre-nix"
        fi

        if ! cmp -s ${refindConf} "$dir/refind.conf"; then
          cp ${refindConf} "$dir/refind.conf.tmp"
          mv "$dir/refind.conf.tmp" "$dir/refind.conf"
        fi

        if ! diff -rq ${theme} "$dir/themes" >/dev/null 2>&1; then
          rm -rf "$dir/themes.tmp"
          cp -r --no-preserve=mode,ownership ${theme} "$dir/themes.tmp"
          rm -rf "$dir/themes"
          mv "$dir/themes.tmp" "$dir/themes"
        fi

        sync
      '';
    };
  };
}
