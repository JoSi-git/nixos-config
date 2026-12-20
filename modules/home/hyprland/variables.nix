{ pkgs, config, lib, osConfig, ... }:
{
  home.sessionVariables = lib.optionalAttrs osConfig.my.onepassword.enable {
    SSH_AUTH_SOCK = "${config.home.homeDirectory}/.1password/agent.sock";
  } // {
    NIXOS_OZONE_WL = 1;
    _JAVA_AWT_WM_NONEREPARENTING = 1;
    GDK_BACKEND = "wayland";
    GTK_USE_PORTAL = "1";
    GTK_THEME = config.gtk.theme.name;
    QT_AUTO_SCREEN_SCALE_FACTOR = 1;
    QT_WAYLAND_DISABLE_WINDOWDECORATION = 1;
    QT_QPA_PLATFORM = "wayland";
    MOZ_ENABLE_WAYLAND = 1;
    SDL_VIDEODRIVER = "wayland";
    CLUTTER_BACKEND = "wayland";
    QML2_IMPORT_PATH = lib.makeSearchPath "lib/qt-6/qml" [
      pkgs.qt6.qtwayland
      pkgs.kdePackages.qt5compat
    ];
  };
}
