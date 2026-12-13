# Disabled / alternative options

Reference snippets for switching parts of the system. These are intentionally
not imported by `hosts/nixos/default.nix`.

## Swap

Disable the 16 GiB swap file configured in `modules/core.nix`:

```nix
# Requires `lib` in the module arguments.
swapDevices = lib.mkForce [ ];
```

## GNOME instead of COSMIC

```nix
services.xserver = {
  enable = true;
  displayManager.gdm.enable = true;
  desktopManager.gnome = {
    enable = true;
    extraGSettingsOverridePackages = [ pkgs.mutter ];
    extraGSettingsOverrides = ''
      [org.gnome.mutter]
      experimental-features=['variable-refresh-rate']
    '';
  };
  xkb.layout = "de,de";
};

environment.gnome.excludePackages = with pkgs; [
  atomix
  cheese
  epiphany
  evince
  geary
  gedit
  gnome-characters
  gnome-music
  gnome-photos
  gnome-terminal
  gnome-tour
  hitori
  iagno
  tali
];
```

## VirtualBox instead of libvirt

```nix
virtualisation.virtualbox.host.enable = true;
users.extraGroups.vboxusers.members = [ "cenk" ];
```

## ADB

```nix
programs.adb.enable = true;
```

## Packages not currently installed

`yarn`, `mpv`, `ffmpeg`, `jdk`, `rkdeveloptool`, `tor-browser`, `qemu`,
`tiled`, `gnome-tweaks`, `papers`, `showtime`, `dconf-editor`, `spacedrive`,
`appflowy`, `warp-terminal`.
