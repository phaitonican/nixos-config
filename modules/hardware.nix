# Hardware & AI: power management, firmware, Intel graphics, Ollama.
#
# This is the curated layer. The generated, machine-specific hardware config
# lives in hosts/nixos/hardware-configuration.nix.
{ pkgs, ... }:

{
  # Power management and firmware updates.
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;

  # Intel graphics: VA-API, OpenCL, Level Zero and Vulkan.
  # Mesa is already provided by hardware.graphics; listing mesa (or the
  # deprecated mesa.drivers) in extraPackages is redundant.
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-compute-runtime
      intel-media-driver
      vpl-gpu-rt
      level-zero # Level Zero loader + zeinfo, for SYCL/oneAPI/OpenVINO
      vulkan-loader
    ];
    # 32-bit VA-API, for 32-bit Steam/Proton video paths.
    extraPackages32 = with pkgs.pkgsi686Linux; [ intel-media-driver ];
  };

  # Ollama with Vulkan acceleration. `ollama-vulkan` already sets
  # OLLAMA_VULKAN=true and finds the system Vulkan ICDs by itself.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
  };
}
