{ lib, config, ... }:
let
  cfg = config.my.keyboard;
in
{
  options.my.keyboard = {
    layout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = "XKB layout, set per device";
    };
    variant = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "XKB variant, set per device";
    };
  };

  config = {
    services.xserver.xkb = { inherit (cfg) layout variant; };
    console.useXkbConfig = true;
  };
}
