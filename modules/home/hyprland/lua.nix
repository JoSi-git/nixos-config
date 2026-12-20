{ ... }:
{
  # Numeric prefixes set the load order; home-manager derives it from the
  # attribute name.
  wayland.windowManager.hyprland.extraLuaFiles = {
    "00-animations" = ./00-animations.lua;
    "10-windowrules" = ./10-windowrules.lua;
    "20-keybinds" = ./20-keybinds.lua;
  };
}
