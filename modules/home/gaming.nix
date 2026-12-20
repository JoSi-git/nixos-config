{ pkgs, config, inputs, ... }:
{
  home.packages = with pkgs; [
    ## Utils
    winetricks
    wineWow64Packages.wayland

    lutris

    heroic
    prismlauncher

    ## Libaries
    sdl3
  ];

  # Stable SDL3 path for Prism (-Dorg.lwjgl.sdl.libname)
  home.file.".local/lib/libSDL3.so".source = "${pkgs.sdl3.lib}/lib/libSDL3.so";
}
