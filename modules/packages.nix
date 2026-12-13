# System packages.
#
# Rule: if NixOS has an option for a program, set the option in the matching
# module instead of listing the package here (for example programs.firefox or
# programs.steam). This list is for everything nixpkgs exposes only as a
# package.
{ pkgs, ... }:

let
  # Keep the familiar `7z` command while using maintained 7-Zip 26.
  sevenZipCompat = pkgs.runCommand "7z-compat" { } ''
    mkdir -p $out/bin
    ln -s ${pkgs._7zz}/bin/7zz $out/bin/7z
  '';
in
{
  environment.systemPackages = with pkgs; [
    # CLI and system utilities
    fastfetch
    killall
    lsd
    fd
    ripgrep
    bat
    dust
    xh
    bottom
    rip2
    ouch
    parted
    gparted
    wget
    unzip
    sevenZipCompat
    xarchiver
    wl-clipboard
    brightnessctl
    systeroid
    intel-gpu-tools
    pciutils
    libva-utils
    clinfo
    kondo

    # Editors and development
    antigravity-cli
    helix
    zed-editor
    delta
    jujutsu
    deploy-rs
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
    fractal

    # Games
    airshipper
    prismlauncher

    # System monitoring
    mission-center
  ];
}
