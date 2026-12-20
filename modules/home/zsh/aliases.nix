_:
{
  programs.zsh = {
    shellAliases = {
      # Utils
      tt = "gtrash put";
      cat = "bat";
      diff = "delta --diff-so-fancy --side-by-side";
      less = "bat";
      py = "python";
      icat = "kitten icat";
      dsize = "du -hs";
      pdf = "tdf";
      open = "xdg-open";
      space = "ncdu";

      l = "eza --icons  -a --group-directories-first -1";
      ll = "eza --icons  -a --group-directories-first -1 --no-user --long";

      # Nixos
      cdnix = "cd ~/nixos-config";
      nix-switch = "sudo nixos-rebuild switch --flake ~/nixos-config#${"\$"}{HOST}";
      nix-update = "nix flake update --flake ~/nixos-config";
      nix-clean = "nh clean all --keep 5 --keep-since 7d";
      nix-search = "nix search nixpkgs";
      nix-test = "sudo nixos-rebuild test --flake ~/nixos-config#${"\$"}{HOST}";

      # python
      piv = "python -m venv .venv";
      psv = "source .venv/bin/activate";
    };
  };
}
