# Host entry point for "nixos".
#
# This file wires the machine together: it imports the generated hardware
# configuration plus the shared modules, and sets everything that is specific
# to *this* machine (hostname, user, state version).
#
# Layout:
#   hosts/nixos/  - machine-specific entry point and generated hardware config
#   modules/      - reusable system configuration, grouped by concern
#
# Disabled/reference alternatives live in docs/alternatives.md.

{ ... }:

let
  username = "cenk";
in
{
  imports = [
    ./hardware-configuration.nix

    ../../modules/core.nix
    ../../modules/desktop.nix
    ../../modules/hardware.nix
    ../../modules/programs.nix
    ../../modules/packages.nix
  ];

  # Identity
  networking.hostName = "nixos";

  # Users
  users.users.${username} = {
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

  # State
  system.stateVersion = "25.11";
}
