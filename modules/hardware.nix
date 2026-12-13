# Hardware & AI: power management, firmware, Intel graphics, Ollama.
#
# This is the curated layer. The generated, machine-specific hardware config
# lives in hosts/nixos/hardware-configuration.nix.
{ pkgs, ... }:

{
  # Power management and firmware updates.
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;

  # Intel Arc A750 (DG2, 8086:56a1) stays on i915 for now: hardware video
  # encode (VA-API/QSV) is broken on xe with the current kernel and media
  # driver. DG2 enables GuC/HuC automatically, so no i915.enable_guc parameter
  # is needed. To retry xe, uncomment the two force_probe lines below.
  boot.kernelParams = [
    # "i915.force_probe=!56a1"
    # "xe.force_probe=56a1"
  ];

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

  # Intel media / Level Zero environment
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
    ZET_ENABLE_PROGRAM_DEBUGGING = "0";
  };

  # Ollama with Vulkan acceleration. `ollama-vulkan` already sets
  # OLLAMA_VULKAN=true and finds the system Vulkan ICDs by itself.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
  };
}
