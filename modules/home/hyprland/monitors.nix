{ pkgs, ... }:
{
  wayland.windowManager.hyprland = {
    # Catch-all so an unknown output still comes up. The nwg-displays files
    # loaded below are applied afterwards and win for the outputs they name.
    settings.monitor = [
      {
        output = "";
        mode = "preferred";
        position = "auto";
        scale = "auto";
      }
    ];

    # nwg-displays writes monitors.lua and workspaces.lua itself.
    # dofile, not require, so a hyprctl reload re-reads them instead of
    # hitting the module cache; pcall because they only exist once
    # nwg-displays has run.
    extraConfig = ''
      local hypr_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/"
      for _, file in ipairs({ "monitors.lua", "workspaces.lua" }) do
        pcall(dofile, hypr_dir .. file)
      end
    '';
  };

  home.packages = with pkgs; [ nwg-displays ];
}
