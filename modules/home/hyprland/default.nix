{ ... }:
{
  imports = [
    ./hyprland.nix
    ./exec-once.nix
    ./monitors.nix
    ./settings.nix
    ./lua.nix
    ./hyprlock.nix
    ./hypridle.nix
    ./variables.nix
    ./share-picker.nix
    # Off: makes the dGPU primary, which breaks video decode in Chromium apps.
    # See LIBVA_DRIVER_NAME in modules/core/nvidia.nix before re-enabling.
    # ./gpu-session.nix
  ];
}
