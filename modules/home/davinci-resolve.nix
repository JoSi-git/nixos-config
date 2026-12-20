{ pkgs, lib, osConfig, ... }:
let
  resolve = pkgs.davinci-resolve; # pkgs.davinci-resolve-studio for Studio license

  gpuMode = osConfig.my.hardware.nvidia.mode;

  # Hybrid laptop: Hyprland may run on the AMD iGPU, Resolve must use the RTX
  # for GL, CUDA and OpenCL. Resolve only ships the xcb Qt plugin -> XWayland.
  resolve-nv = pkgs.writeShellScriptBin "davinci-resolve-nv" (lib.optionalString (gpuMode == "hybrid") ''
    export __NV_PRIME_RENDER_OFFLOAD=1
    export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
    export __VK_LAYER_NV_optimus=NVIDIA_only
    # Only expose the NVIDIA OpenCL ICD so Resolve can't pick the iGPU
    export OCL_ICD_VENDORS=/run/opengl-driver/etc/OpenCL/vendors/nvidia.icd
  '' + ''
    export QT_QPA_PLATFORM=xcb
    export QT_AUTO_SCREEN_SCALE_FACTOR=1
    # System qt5ct/kvantum plugins don't match Resolve's bundled Qt and
    # break keyboard input in text fields
    unset QT_PLUGIN_PATH QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE QT_IM_MODULE
    export XKB_DEFAULT_LAYOUT=${osConfig.my.keyboard.layout}
    export XKB_DEFAULT_VARIANT=${osConfig.my.keyboard.variant}
    exec ${resolve}/bin/${resolve.meta.mainProgram} "$@"
  '');

  # Replace the original binary so every launch path uses the wrapper
  resolve-wrapped = pkgs.symlinkJoin {
    name = "davinci-resolve-wrapped";
    paths = [ resolve ];
    postBuild = ''
      rm $out/bin/${resolve.meta.mainProgram}
      ln -s ${resolve-nv}/bin/davinci-resolve-nv $out/bin/${resolve.meta.mainProgram}
    '';
  };

  # Free Resolve on Linux can't decode H.264/H.265 or AAC.
  # Transcode to DNxHR HQ + PCM (edit-friendly, works in free version).
  resolve-convert = pkgs.writeShellScriptBin "resolve-convert" ''
    set -euo pipefail
    if [ "$#" -eq 0 ]; then
      echo "usage: resolve-convert <file>... (writes <name>.resolve.mov next to source)"
      exit 1
    fi
    for f in "$@"; do
      out="''${f%.*}.resolve.mov"
      echo ">> $f -> $out"
      ${pkgs.ffmpeg}/bin/ffmpeg -hide_banner -y -i "$f" \
        -map 0:v:0 -map 0:a? \
        -c:v dnxhd -profile:v dnxhr_hq -pix_fmt yuv422p \
        -c:a pcm_s16le \
        "$out"
    done
  '';
in
{
  home.packages = [
    resolve-wrapped
    resolve-nv
    resolve-convert
  ];

  # Override the package's launcher so the menu entry uses the NVIDIA wrapper
  xdg.desktopEntries.davinci-resolve = {
    name = "DaVinci Resolve";
    genericName = "Video Editor";
    comment = "Professional video editing, color, effects and audio post-processing";
    exec = "davinci-resolve-nv %U";
    icon = "davinci-resolve";
    terminal = false;
    categories = [ "AudioVideo" "AudioVideoEditing" "Video" "Graphics" ];
  };
}
