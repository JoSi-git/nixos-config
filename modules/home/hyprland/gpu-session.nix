{ ... }:
{
  # Welche GPU Hyprland/Aquamarine als primaeren Renderer benutzt.
  #
  # Ausgewertet beim Sitzungsstart: der xsession-wrapper von NixOS sourcet
  # ~/.profile, bevor er Hyprland startet. Die beiden naheliegenderen Wege
  # scheiden aus -- Hyprlands eigenes env{} wirkt erst auf Clients, und
  # services.xserver.displayManager.sessionCommands laeuft bei Wayland-
  # Sitzungen laut Doku nicht.
  #
  # Am Netzteil wird die RTX 3060 primaer. Der Compositor komponiert dann auf
  # ihr statt auf der Vega-8-iGPU. Damit entfallen der Cross-GPU-Import jedes
  # Spielbildes sowie die Kopien fuer DP-2/DP-3, die beide an der NVIDIA
  # haengen. eDP-1 braucht weiterhin eine Kopie, weil das Panel ohne MUX fest
  # mit der AMD verdrahtet ist -- das laesst sich auf diesem Geraet nicht
  # aendern.
  #
  # Im Akkubetrieb bewusst nicht gesetzt: dann bleibt die iGPU primaer und die
  # dGPU kann per hardware.nvidia.powerManagement.finegrained schlafen.
  #
  # Umschalten heisst abmelden und wieder anmelden; durch den Autologin dauert
  # das zwei Sekunden, ein Neustart ist nicht noetig.
  #
  # by-path statt /dev/dri/cardN, weil die Nummern beim Booten tauschen koennen.
  home.file.".profile".text = ''
    if [ "$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)" = "1" ]; then
      export AQ_DRM_DEVICES=/dev/dri/by-path/pci-0000:01:00.0-card:/dev/dri/by-path/pci-0000:06:00.0-card
    fi
  '';
}
