# nixos-config

My personal NixOS configuration, managed as a single flake.

| | |
|---|---|
| Host | `nixos` |
| System | `x86_64-linux` |
| Channel | `nixos-unstable` |
| Desktop | COSMIC (Wayland) |
| Bootloader | systemd-boot (UEFI) |
| State version | `25.11` |

## Layout

```
.
├── flake.nix                          # Flake inputs and nixosConfigurations.nixos
├── flake.lock                         # Pinned nixpkgs revision
├── hosts/
│   └── nixos/
│       ├── default.nix                # Host entry: imports, user, hostname, state
│       └── hardware-configuration.nix # Generated: disks, filesystems, modules
├── modules/
│   ├── core.nix                       # Nix, boot, swap, networking, locale
│   ├── desktop.nix                    # COSMIC, session env, fonts, audio
│   ├── hardware.nix                   # Power, firmware, Intel graphics, llama.cpp
│   ├── programs.nix                   # Shell, git, browser, gaming, virtualisation
│   └── packages.nix                   # environment.systemPackages
├── docs/
│   └── alternatives.md                # Disabled/reference options
├── README.md
└── .gitignore
```

`hosts/nixos/default.nix` is the entry point for the machine: it imports the
generated hardware config and the `modules/` files, then sets host-specific
values (hostname, user, `system.stateVersion`). Each file in `modules/` is a
plain NixOS module covering one concern, so Nix merges them automatically.
Disabled alternatives live in `docs/alternatives.md` so they do not clutter the
active configuration.

## Requirements

- Nix with flakes enabled. On an existing NixOS system this is already set in
  `modules/core.nix`; otherwise add to `~/.config/nix/nix.conf`:

  ```nix
  experimental-features = nix-command flakes
  ```

- Root privileges for anything that touches the system profile
  (`nixos-rebuild`, `nixos-install`).

## Everyday use

All commands are run from the repository root. The flake attribute is `.#nixos`.
`nh` is enabled for day-to-day rebuilds (with `nixos-rebuild` as the fallback).

### Rebuild and activate

```bash
nh os switch .
# Fallback:
sudo nixos-rebuild switch --flake .#nixos
```

This builds the new generation, makes it the boot default, and activates it
immediately.

### Build without activating

Useful for checking that the configuration evaluates and compiles before you
commit to it:

```bash
nh os build .
# Fallback:
sudo nixos-rebuild build --flake .#nixos
```

The result is a symlink named `./result` (ignored by git).

### Activate without making it the boot default

```bash
nh os test .
# Fallback:
sudo nixos-rebuild test --flake .#nixos
```

A reboot returns you to the previous generation.

### Build and set as next boot default, without activating

```bash
nh os boot .
# Fallback:
sudo nixos-rebuild boot --flake .#nixos
```

### Build the whole system closure directly

`flake.nix` exposes the system toplevel as the default package:

```bash
nix build .#
```

## Updating

Pinned inputs are recorded in `flake.lock`. To update inputs and rebuild in one
step:

```bash
nh os switch . --update
```

Or update and rebuild separately:

```bash
# Update every input
nix flake update

# ...or only nixpkgs
nix flake update nixpkgs

# Inspect what is currently pinned
nix flake metadata

# Rebuild and activate
nh os switch .
# Fallback:
sudo nixos-rebuild switch --flake .#nixos
```

Updating `flake.lock` is a normal commit; keep it in version control so every
machine and every rebuild uses the same revision.

## Rollback & cleanup

Every rebuild creates a new generation. If something breaks:

```bash
# List generations
sudo nixos-rebuild list-generations

# Switch back to the previous generation
nh os rollback
# Fallback:
sudo nixos-rebuild switch --rollback

# Or pick an older generation in the systemd-boot menu at startup
```

To free disk space by deleting old generations:

```bash
nh clean all --keep-since 14d
# Fallback:
sudo nix-collect-garbage -d
```

## Remote deployments (`deploy-rs`)

`deploy-rs` is installed system-wide for deploying other flakes (such as remote
hosts) over SSH with automatic rollback:

```bash
deploy .                  # deploy all nodes defined in the current flake
deploy .#<node>           # deploy a single node
deploy --dry-activate .   # preview changes without activating
```

## Formatting

The flake provides `nixfmt` via `nixfmt-tree` as its formatter:

```bash
nix fmt
```

This formats every Nix file in the repository, including
`hardware-configuration.nix`.

## Making changes

1. Edit the relevant module in `modules/` (or add a new one and import it from
   `hosts/nixos/default.nix`).
2. Format: `nix fmt`
3. Validate: `nh os build .` (or `sudo nixos-rebuild build --flake .#nixos`)
4. Apply: `nh os switch .` (or `sudo nixos-rebuild switch --flake .#nixos`)
5. Commit, including `flake.lock` if it changed.

To add a package, append it to `environment.systemPackages` in
`modules/packages.nix` and rebuild. For one-off use, `nix shell nixpkgs#<package>`
avoids touching the system.

> **Flakes and git:** when the directory is a git repository, the flake only
> sees files tracked by git. New files must be `git add`ed before
> `nixos-rebuild` will notice them. If you want to build with untracked files,
> use `--flake path:.#nixos` instead.

## Fresh install

From the NixOS installer ISO:

```bash
# Partition and mount the target, then generate hardware config
sudo nixos-generate-config --root /mnt

# Clone this repository separately
git clone https://github.com/phaitonican/nixos-config /mnt/etc/nixos-config

# Copy the generated hardware config into the repo
sudo cp /mnt/etc/nixos/hardware-configuration.nix /mnt/etc/nixos-config/hosts/nixos/

# Install
sudo nixos-install --flake /mnt/etc/nixos-config#nixos

# Set a password for the main user before rebooting
sudo nixos-enter --root /mnt -c 'passwd cenk'
```

`hardware-configuration.nix` is machine-specific: replace it with the one
generated on the target machine rather than reusing this repo's copy.

## Notes

- **Dual boot with Windows:** `time.hardwareClockInLocalTime = true` keeps the
  hardware clock in local time, as Windows expects.
- **Swap:** compressed RAM swap (`zramSwap`) ahead of a 16 GiB swap file at
  `/var/lib/swapfile`.
- **Graphics:** Intel VA-API, OpenCL, Level Zero and Vulkan; llama.cpp runs on
  the Vulkan backend.
- **State version:** `system.stateVersion` is intentionally pinned and should
  not be bumped casually — see the NixOS manual.
- **Secrets:** this repository contains no secrets. If you add any, use
  `sops-nix` or `agenix` rather than committing them.
- `hardware-configuration.nix` contains disk UUIDs. Harmless, but be aware of it
  if the repository is public.
