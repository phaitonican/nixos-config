# NixOS system configuration for host "nixos".
#
# Sections:
#   1. Core system      - Nix, boot, networking, locale, users
#   2. Desktop          - COSMIC, fonts, audio, session environment
#   3. Hardware & AI    - Intel graphics, Ollama
#   4. Programs         - shell, browser, gaming, virtualisation
#   5. System packages
#   6. State
#
# Disabled/reference alternatives live in docs/alternatives.md.

{ pkgs, ... }:

let
  # Keep the familiar `7z` command while using maintained 7-Zip 26.
  sevenZipCompat = pkgs.runCommand "7z-compat" { } ''
    mkdir -p $out/bin
    ln -s ${pkgs._7zz}/bin/7zz $out/bin/7z
  '';
in
{
  imports = [ ./hardware-configuration.nix ];

  # ------------------------------------------------------------------
  # 1. Core system
  # ------------------------------------------------------------------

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
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  # Work around a known r8169 bug on RTL8168h/8111h (XID 541): the driver
  # enables SG/TSO by default, which causes occasional Tx queue timeouts
  # ("NETDEV WATCHDOG: transmit queue 0 timed out", followed by
  # "ASPM disabled on Tx timeout"). Upstream:
  # https://bugzilla.kernel.org/show_bug.cgi?id=219717
  # The maintainer's workaround is to disable SG/TSO on the interface.
  systemd.services.r8169-tx-offload-workaround = {
    description = "Disable SG/TSO on RTL8168h to avoid r8169 Tx timeouts";
    wantedBy = [ "multi-user.target" ];
    after = [ "NetworkManager.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.ethtool}/bin/ethtool -K enp8s0 sg off tso off";
    };
  };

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

  # Users
  users.users.cenk = {
    isNormalUser = true;
    description = "Cenk";
    extraGroups = [
      "networkmanager"
      "wheel"
      "kvm"
      "docker"
      "libvirtd"
    ];
  };

  # Printing
  services.printing.enable = true;

  # ------------------------------------------------------------------
  # 2. Desktop
  # ------------------------------------------------------------------

  # COSMIC desktop
  services.desktopManager.cosmic.enable = true;
  services.displayManager.cosmic-greeter.enable = true;

  # Session-wide environment variables, Wayland first.
  environment.sessionVariables = {
    # Prefer Wayland, but keep the X11 fallback for older toolkits.
    GDK_BACKEND = "wayland,x11";
    QT_QPA_PLATFORM = "wayland;xcb";
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";

    # Default applications
    BROWSER = "firefox";
    EDITOR = "hx";
    VISUAL = "hx";

    # Intel media / Level Zero
    LIBVA_DRIVER_NAME = "iHD";
    ZET_ENABLE_PROGRAM_DEBUGGING = "0";

    # COSMIC
    XCURSOR_THEME = "Adwaita";
    COSMIC_DATA_CONTROL_ENABLED = "1";
  };

  # Fonts
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
    fira-code-symbols
    dina-font
    proggyfonts
    font-awesome
    meslo-lgs-nf
    ubuntu-classic
    nerd-fonts.fira-code
    nerd-fonts.droid-sans-mono
  ];

  # Audio (PipeWire)
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ------------------------------------------------------------------
  # 3. Hardware & AI
  # ------------------------------------------------------------------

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

  # ------------------------------------------------------------------
  # 4. Programs
  # ------------------------------------------------------------------

  # Shell
  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      nix-your-shell fish | source
    '';
  };
  users.defaultUserShell = pkgs.fish;
  programs.starship.enable = true;
  programs.zoxide.enable = true;

  # Browser
  programs.firefox.enable = true;

  # Gaming
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
  };
  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  # Virtualisation
  programs.virt-manager.enable = true;
  virtualisation.libvirtd.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;
  virtualisation.docker.enable = true;

  # ------------------------------------------------------------------
  # 5. System packages
  # ------------------------------------------------------------------

  environment.systemPackages = with pkgs; [
    # CLI and system utilities
    fastfetch
    killall
    lsd
    fd
    rip2
    ouch
    parted
    gparted
    wget
    git
    git-lfs
    unzip
    sevenZipCompat
    xarchiver
    wl-clipboard
    brightnessctl
    systeroid
    ethtool
    intel-gpu-tools
    pciutils
    libva-utils
    clinfo
    nix-your-shell
    kondo

    # Editors and development
    helix
    zed-editor
    nixd
    nil
    nixfmt
    claude-code
    opencode

    # Media and graphics
    blender
    gimp
    inkscape
    shotcut
    vlc
    obs-studio
    oculante
    vulkan-tools

    # Browsers and communication
    chromium
    discord
    element-desktop
    fractal

    # Games
    airshipper
    prismlauncher

    # System monitoring
    mission-center
  ];

  # ------------------------------------------------------------------
  # State
  # ------------------------------------------------------------------

  system.stateVersion = "25.11";
}
