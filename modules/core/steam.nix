{ pkgs, ... }:
{
  # vulkan-validation-layers tries to git clone deps at build time which breaks in the Nix sandbox
  nixpkgs.overlays = [
    (final: prev: {
      vulkan-validation-layers = prev.vulkan-validation-layers.overrideAttrs (old: {
        cmakeFlags = [ "-DUPDATE_DEPS=OFF" ] ++ (old.cmakeFlags or []);
      });
    })

    # nixpkgs hinkt bei proton-ge-bin hinterher (steht noch auf GE-Proton11-7).
    # Entfernen, sobald nixpkgs >= dieser Version ist.
    (final: prev: {
      proton-ge-bin = prev.proton-ge-bin.overrideAttrs (old: rec {
        version = "GE-Proton11-10";
        src = prev.fetchzip {
          url = "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${version}/${version}-x86_64.tar.gz";
          hash = "sha256-pR0MFuBcjr1RZOCJ9aDyWvadGDcXfpZt7loFSNFjWuU=";
        };
      });
    })
  ];

  programs = {
    steam = {
      enable = true;

      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = false;

      gamescopeSession.enable = true;

      extraCompatPackages = [ pkgs.proton-ge-bin ];
    };

    gamescope = {
      enable = true;
      capSysNice = false;
      args = [
        "--rt"
        "--expose-wayland"
      ];
    };
  };
}
