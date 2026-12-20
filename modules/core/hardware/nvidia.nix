{ pkgs, config, lib, ... }:
let
  cfg = config.my.hardware.nvidia;
in
{
  options.my.hardware.nvidia.mode = lib.mkOption {
    type = lib.types.enum [ "none" "desktop" "hybrid" ];
    default = "none";
    description = "none, desktop (NVIDIA only) or hybrid (AMD iGPU + NVIDIA dGPU with PRIME offload; set hardware.nvidia.prime bus IDs per device)";
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.mode != "none") {
      services.xserver.videoDrivers = [ "nvidia" ];
      boot.kernelParams = [
        "nvidia-drm.modeset=1"
        "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
      ];
      boot.blacklistedKernelModules = [ "nouveau" ];
      environment.variables = {
        NVD_BACKEND = "direct";
        __GL_SHADER_DISK_CACHE = "1";
        __GL_SHADER_DISK_CACHE_SIZE = "12884901888";
      };

      hardware = {
        nvidia = {
          open = true;
          nvidiaSettings = true;
          powerManagement.enable = true;
          modesetting.enable = true;
          moduleParams.nvidia-drm.fbdev = lib.mkForce 0;
          package = config.boot.kernelPackages.nvidiaPackages.stable;
        };

        graphics = {
          enable = true;
          enable32Bit = true;
          extraPackages = with pkgs; [
            nvidia-vaapi-driver
            libva-vdpau-driver
            libvdpau-va-gl
            mesa
            egl-wayland
            vulkan-loader
            vulkan-validation-layers
            libva
          ];
        };
      };

      environment.systemPackages = with pkgs; [
        vulkan-tools
        mesa-demos
        libva-utils
      ];
    })

    (lib.mkIf (cfg.mode == "desktop") {
      environment.variables = {
        LIBVA_DRIVER_NAME = "nvidia";
        GBM_BACKEND = "nvidia-drm";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      };

      hardware.graphics.package = config.hardware.nvidia.package;

      boot.kernelParams = [
        "nvidia.NVreg_RegistryDwords=PowerMizerEnable=0x1;PerfLevelSrc=0x2222;PowerMizerLevel=0x3;PowerMizerDefault=0x3;PowerMizerDefaultAC=0x3"
      ];
    })

    (lib.mkIf (cfg.mode == "hybrid") {
      # Panel hangs off the iGPU: KMS from stage 1 so Plymouth and Hyprland see eDP right away
      hardware.amdgpu.initrd.enable = true;

      # Must match the compositor's render node: Hyprland runs on the iGPU, so
      # Chromium gets renderD129 (AMD). "nvidia" decodes on the dGPU instead and
      # the cross-GPU import fails -- Discord streams stay black.
      environment.variables.LIBVA_DRIVER_NAME = "radeonsi";

      hardware.nvidia = {
        powerManagement.finegrained = true;
        prime.offload = {
          enable = true;
          enableOffloadCmd = true;
        };
      };
    })
  ];
}
