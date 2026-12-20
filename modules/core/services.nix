{ pkgs, ... }:
{
  services = {
    gvfs.enable = true;
    gnome = {
      tinysparql.enable = true;
      gnome-keyring.enable = true;
      gcr-ssh-agent.enable = false;
    };
    fstrim.enable = true;

    scx-loader = {
      enable = true;
      config.default_sched = "scx_lavd";
    };

    # needed for GNOME services outside of GNOME Desktop
    dbus.packages = with pkgs; [
      gcr_4
      gnome-settings-daemon
    ];
  };
}
