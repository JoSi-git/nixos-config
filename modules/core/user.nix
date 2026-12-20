{ pkgs, inputs, username, ... }:
{
  home-manager = {
    extraSpecialArgs = { inherit inputs username; };
    users.${username} = {
      imports = [ ../home ];
      home = {
        inherit username;
        homeDirectory = "/home/${username}";
        stateVersion = "24.05";
      };
      programs.home-manager.enable = true;
    };
  };

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "networkmanager"
      "wheel"
      "dialout"
      "audio"
    ];
    shell = pkgs.zsh;
  };
  nix.settings.allowed-users = [ username ];
}
