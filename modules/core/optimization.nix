{ lib, config, username, ... }:
{
  boot.kernel.sysctl = {
    # zram is far faster than disk, so swap to it early
    "vm.swappiness" = 150;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_bytes" = 268435456;
    "vm.dirty_background_bytes" = 67108864;
    "kernel.nmi_watchdog" = 0;
    # split-lock penalty causes stutter in some games
    "kernel.split_lock_mitigate" = 0;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  # Zen 3 TSC is invariant; the boot-time watchdog misreads load as skew and
  # falls back to the much slower HPET clocksource
  boot.kernelParams = [ "tsc=reliable" ];

  services.smartd.enable = config.my.role != "vm";
  services.fwupd.enable = config.my.role != "vm";
  services.journald.settings.Journal.SystemMaxUse = "1G";

  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
  '';

  fileSystems."/".options = [ "noatime" ];

  nix = {
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
    optimise.automatic = true;
  };

  documentation.nixos.enable = false;

  programs.gamemode = lib.mkIf config.my.gaming.enable {
    enable = true;
    settings.general = {
      renice = 10;
      ioprio = 0;
    };
  };
  users.users.${username}.extraGroups = lib.optional config.my.gaming.enable "gamemode";
}
