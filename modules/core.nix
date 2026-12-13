# Core system: Nix, boot, swap, networking, time/locale, printing.
{ pkgs, ... }:

{
  # Nix
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;
  # Optimise the store on a schedule instead of during every build.
  nix.optimise.automatic = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Run unpatched dynamically linked binaries (AppImages, downloaded tools).
  programs.nix-ld.enable = true;

  # Memory-safe sudo implementation (replaces the default sudo).
  security.sudo-rs.enable = true;

  # Boot
  boot.loader.systemd-boot.enable = true;
  # The ESP is only 200 MiB and shared with Windows; keep at most three
  # NixOS generations in /boot so it cannot fill up between GC runs.
  boot.loader.systemd-boot.configurationLimit = 3;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.consoleLogLevel = 0;
  boot.kernelParams = [
    "quiet"
    "rd.systemd.show_status=false"
    "rd.udev.log_level=3"
    "udev.log_priority=3"
    "kvm.enable_virt_at_load=0"
    # Intel Arc A750 (DG2, 8086:56a1) stays on i915 for now: hardware
    # video encode (VA-API/QSV) is broken on xe with the current kernel
    # and media driver. DG2 enables GuC/HuC automatically, so no
    # i915.enable_guc parameter is needed. To retry xe, swap the two
    # force_probe lines below.
    # "i915.force_probe=!56a1"
    # "xe.force_probe=56a1"
  ];

  # 16 GiB swap file.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];

  # Networking
  networking.networkmanager.enable = true;

  # Time and locale
  time.timeZone = "Europe/Berlin";
  time.hardwareClockInLocalTime = true; # dual-boot with Windows
  i18n.defaultLocale = "de_DE.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  # Keyboard. X11 is disabled (COSMIC is Wayland-only and stores its own
  # layout per user), so only the console keymap applies here.
  console.keyMap = "de";

  # Printing
  services.printing.enable = true;
}
