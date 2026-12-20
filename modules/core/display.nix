{ lib, ... }:
{
  options.my.display.primary = lib.mkOption {
    type = lib.types.str;
    default = "";
    description = "Output for lock screen widgets, set per device; empty means all outputs";
  };
}
