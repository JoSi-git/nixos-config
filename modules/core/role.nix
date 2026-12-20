{ lib, ... }:
{
  options.my.role = lib.mkOption {
    type = lib.types.enum [ "desktop" "laptop" "vm" ];
    description = "Device role, set by hosts/<role>";
  };
}
