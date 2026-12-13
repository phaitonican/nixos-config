# Programs: shell, git, browser, gaming, virtualisation.
{ lib, pkgs, ... }:

{
  # Shell
  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      ${lib.getExe pkgs.nix-your-shell} fish | source
    '';
  };
  users.defaultUserShell = pkgs.fish;
  programs.starship.enable = true;
  programs.zoxide.enable = true;

  # Version control
  programs.git = {
    enable = true;
    lfs.enable = true;
  };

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
}
