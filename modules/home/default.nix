{ inputs, ... }:
{
  imports = [
    inputs.stylix.homeModules.default
    ./browser.nix                  # configuration for all browsers
    ./davinci-resolve.nix          # video editor (prime offload on hybrid nvidia)
    ./fastfetch                    # fastfetch configuration
    ./gaming.nix                   # packages related to gaming
    ./gnome.nix                    # gnome apps
    ./gtk.nix                      # gtk theme
    ./hyprland                     # window manager
    ./kitty.nix                    # terminal
    ./nemo.nix                     # file manager
    ./packages.nix                 # other packages
    ./quickshell                   # bar, popouts and desktop pet
    ./rofi                         # launcher
    ./scripts                      # personal scripts
    ./spicetify.nix                # custom spotify client
    ./stylix.nix                   # nixos alternative to classic gtk theming
    ./swayosd                      # volume and brightness osd
    ./vesktop.nix                  # discord client (vencord)
    ./waypaper.nix                 # GUI wallpaper picker
    ./winboat.nix                  # run windows apps on linux
    ./wlogout                      # logout menu
    ./xdg-mimes.nix                # xdg config
    ./zsh                          # shell
  ];
}
