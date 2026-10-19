{ config, lib, ... }:
let
  startupCommands = [
    "awww-daemon &"
    "hypridle &"
    "hyprlock"
    "battery_check &"
    "wl-clip-persist --clipboard both &"
    "wl-paste --watch cliphist store &"
    "quickshell"
    "quickshell -p ~/.config/quickshell/Overview"
  ];
in
{
  wayland.windowManager.hyprland = {
    # Values holding shell expansion syntax are skipped: home.sessionVariables
    # targets the shell profile, where "${VAR:+:$VAR}" expands, while hl.env
    # sets a literal. Stylix does this to XDG_CONFIG_DIRS.
    settings.env = lib.pipe config.home.sessionVariables [
      (lib.filterAttrs (_: v: !lib.hasInfix "$" (builtins.toString v)))
      (lib.mapAttrsToList (n: v: { _args = [ n (builtins.toString v) ]; }))
    ];

    # extraConfig, not settings.on: it is appended last, so this hook
    # registers after the generated one that exports the environment to dbus
    # and systemd. From settings.on it would run first.
    extraConfig = ''
      hl.on("hyprland.start", function()
      ${lib.concatMapStrings (c: "  hl.exec_cmd(${builtins.toJSON c})\n") startupCommands}end)
    '';
  };
}
