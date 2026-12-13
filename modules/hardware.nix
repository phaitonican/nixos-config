# Hardware & AI: power management, firmware, Intel graphics, llama.cpp.
#
# This is the curated layer. The generated, machine-specific hardware config
# lives in hosts/nixos/hardware-configuration.nix.
{ config, pkgs, ... }:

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

  # llama.cpp with Vulkan acceleration in router mode on http://127.0.0.1:8080.
  # Models are loaded on demand, cached in /var/cache/llama-cpp, and unloaded
  # after 5 minutes of inactivity so VRAM stays free for desktop and gaming.
  services.llama-cpp = {
    enable = true;
    package = pkgs.llama-cpp-vulkan;
    settings = {
      models-max = 1;
      models-preset = pkgs.writeText "llama-models.ini" ''
        [*]
        sleep-idle-seconds = 300

        [qwen3:8b]
        # Q4_K_M (~5 GiB) fits comfortably in the Arc A750's 8 GiB VRAM.
        hf-repo = Qwen/Qwen3-8B-GGUF:Q4_K_M
      '';
    };
  };

  # Expose llama.cpp CLI tools (`llama-cli`, `llama-server`, `llama-bench`, ...)
  # from the same Vulkan-enabled package used by the service.
  environment.systemPackages = [ config.services.llama-cpp.package ];
}
