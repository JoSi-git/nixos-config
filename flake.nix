{
  description = "JoSi's nixos configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    quickshell = {
      url = "git+https://git.outfoxxed.me/quickshell/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak";
    
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland-preview-share-picker = {
      url = "git+https://github.com/WhySoBad/hyprland-preview-share-picker?submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  
outputs = { nixpkgs, ... }@inputs:
    let
      username = "josi";
      platform = "x86_64-linux";
      
      nixpkgsSettings = {
        nixpkgs.hostPlatform = platform;
        nixpkgs.config = {
          allowUnfree = true;
          nvidia.acceptLicense = true;
          problems.handlers = {
            "gtk+".broken = "warn"; # onlyoffice-desktopeditors still needs gtk2
          };
        };
      };
      
      sharedModules = [
        inputs.home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
        }
        inputs.stylix.nixosModules.stylix
        inputs.lanzaboote.nixosModules.lanzaboote
      ];

      mkHost = host: _: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs username host; };
        modules = [ nixpkgsSettings ] ++ sharedModules ++ [ ./hosts/devices/${host} ];
      };

      devices = nixpkgs.lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts/devices);
    in
    {
      nixosConfigurations = nixpkgs.lib.mapAttrs mkHost devices;
    };
}
