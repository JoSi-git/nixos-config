{ inputs, lib, config, ... }:
{
  imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

  options.my.flatpak.enable = lib.mkEnableOption "Flatpak with declarative apps";

  config = lib.mkIf config.my.flatpak.enable {
    services.flatpak = {
      enable = true;
      packages = [
        "com.github.tchx84.Flatseal"
        "io.github.nozwock.Packet"
      ];
      overrides = {
        global = {
          # Force Wayland by default
          Context.sockets = [
            "wayland"
            "!x11"
            "!fallback-x11"
          ];
        };
        "io.github.nozwock.Packet" = {
          # Allow access to home directory so files from any location can be sent
          Context.filesystems = [ "home" ];
        };
      };
    };
  };
}
