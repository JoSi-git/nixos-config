{ config, lib, pkgs, osConfig, ... }:
let
  # wl-clip-persist takes clipboard ownership, xfreerdp syncs that back to
  # windows and breaks rich copy (tables) there, so pause it during rdp
  clipPersist = pkgs.writeShellScript "clip-persist" ''
    export PATH=${lib.makeBinPath [ pkgs.procps pkgs.wl-clip-persist ]}:$PATH
    pkill -x wl-clip-persist
    pid=""
    while true; do
      if pgrep -x xfreerdp >/dev/null; then
        [ -n "$pid" ] && kill "$pid" 2>/dev/null
        pid=""
      elif [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
        wl-clip-persist --clipboard both &
        pid=$!
      fi
      sleep 2
    done
  '';

  startupCommands = [
    "hyprlock || loginctl terminate-session \"$XDG_SESSION_ID\""
    "swayosd-server &"
    "hypridle &"
  ]
  ++ lib.optional (osConfig.my.role == "laptop") "battery-check &"
  ++ [
    "${clipPersist} &"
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

      -- late or reconfigured outputs otherwise stay black
      hl.on("monitor.added", function()
        hl.exec_cmd("sleep 1 && awww restore")
      end)
    '';
  };

  xdg.configFile."autostart/blueman.desktop".text = ''
    [Desktop Entry]
    Hidden=true
  '';
}
