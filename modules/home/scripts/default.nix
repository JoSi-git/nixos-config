{ pkgs, ... }:
let
  scripts = [
    "battery-check"
    "privacy-dots"
    "songdetail"
    "toggle-float"
    "wall-change"
    "wallpaper-picker"
  ];
in
{
  home.packages = map (name: pkgs.writeShellScriptBin name (builtins.readFile ./${name}.sh)) scripts;
}
