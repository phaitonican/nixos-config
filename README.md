# nixos-config

Personal NixOS desktop configuration, managed as a single flake and rebuilt
with `nh`. Mature, memory-safe Rust tools and services are preferred where they
are daily-driver ready.

| Component | Value |
|---|---|
| Host | `nixos` (`x86_64-linux`) |
| Channel | `nixos-unstable` |
| Kernel | `linuxPackages_latest` |
| Desktop | COSMIC (Wayland) + PipeWire |
| GPU | Intel Arc A750 (`i915`, VA-API / OpenCL / Level Zero / Vulkan) |
| Shell & editor | `fish` + `starship`, `helix` (`$EDITOR`) |
| Bootloader | `systemd-boot` (UEFI, 3-generation limit) |
| State version | `25.11` |

## Layout

```
.
├── flake.nix                          # Flake inputs, nixosConfigurations.nixos, formatter
├── flake.lock                         # Pinned nixpkgs revision
├── hosts/
│   └── nixos/
│       ├── default.nix                # Host entry: imports, hostname, user, stateVersion
│       └── hardware-configuration.nix # Generated: disks, filesystems, kernel modules
├── modules/
│   ├── core.nix                       # Nix, boot, swap, networking, time/locale, printing
│   ├── desktop.nix                    # COSMIC, Wayland env, fonts, PipeWire
│   ├── hardware.nix                   # Power, firmware, Intel graphics, llama.cpp
│   ├── programs.nix                   # Shell, git, browser, gaming, virtualisation
│   └── packages.nix                   # environment.systemPackages and 7-Zip wrapper
├── docs/
│   └── alternatives.md                # Disabled/reference options (not imported)
├── AGENTS.md                          # Repo conventions and invariants
├── README.md
└── .gitignore
```

`hosts/nixos/default.nix` is the sole entry point: it imports the generated
hardware config and every module under `modules/`, then sets host-specific
values (hostname, user, `system.stateVersion`). Each file in `modules/` covers
one concern and is merged automatically by NixOS.

## Everyday workflow

Run all commands from the repository root (flake attribute `.#nixos`).
`nh` is enabled for day-to-day operations, with `nixos-rebuild` as the fallback.

| Task | `nh` | Fallback |
|---|---|---|
| Rebuild and activate | `nh os switch .` | `sudo nixos-rebuild switch --flake .#nixos` |
| Update inputs and rebuild | `nh os switch . --update` | `nix flake update && sudo nixos-rebuild switch --flake .#nixos` |
| Update only nixpkgs and rebuild | `nh os switch . -U nixpkgs` | `nix flake update nixpkgs && sudo nixos-rebuild switch --flake .#nixos` |
| Build without activating | `nh os build .` | `sudo nixos-rebuild build --flake .#nixos` |
| Preview activation | `nh os dry-activate .` | `sudo nixos-rebuild dry-activate --flake .#nixos` |
| Activate until next reboot | `nh os test .` | `sudo nixos-rebuild test --flake .#nixos` |
| Build for next boot only | `nh os boot .` | `sudo nixos-rebuild boot --flake .#nixos` |
| List generations | `nh os info` | `sudo nixos-rebuild list-generations` |
| Roll back one generation | `nh os rollback` | `sudo nixos-rebuild switch --rollback` |
| Delete old generations | `nh clean all --keep-since 14d --optimise` | `sudo nix-collect-garbage -d` |

`nh` prompts for your password only when elevation is needed and shows a
package diff before switching. You can also pick an older generation in the
`systemd-boot` menu at startup, or build the full system closure directly via
the default package (`nix build .#`).

### Updating

The shortest way to update is to let `nh` update all flake inputs and switch
in one step:

```bash
nh os switch . --update
```

To update a single input, use `-U`/`--update-input` (repeat it for multiple
inputs):

```bash
nh os switch . --update-input nixpkgs
```

Every `nh os` command accepts the same update flags, so you can update and
verify without activating first:

```bash
nh os build . --update
```

Alternatively, update `flake.lock` with Nix and rebuild afterwards:

```bash
nix flake update          # update all inputs
nix flake update nixpkgs  # update only nixpkgs
nix flake metadata        # inspect pinned revisions
```

Review the generated `flake.lock` changes and commit the lock file with the
change that requires it. If a new generation misbehaves, `nh os rollback`
switches back immediately; `systemd-boot` also keeps the last three
generations.

### Making changes

1. Edit the matching file in `modules/` (or add a new module and import it from
   `hosts/nixos/default.nix`).
2. Format Nix files (`nixfmt-tree`): `nix fmt`
3. Validate: `nh os build .` (or fast eval-only check:
   `nix eval --raw .#nixosConfigurations.nixos.config.system.build.toplevel.drvPath`)
4. Apply: `nh os switch .`
5. Commit, including `flake.lock` if it changed.

For one-off tools, prefer `nix shell nixpkgs#<package>` over adding them to
`modules/packages.nix`.

> **Flakes and git:** in a git repository, Nix only sees tracked files.
> `git add` new files before building, or use `--flake path:.#nixos` to include
> untracked files. On a machine without flakes enabled yet, add
> `experimental-features = nix-command flakes` to `~/.config/nix/nix.conf`.

## System highlights

- **Local LLM (`llama.cpp`):** runs as a Vulkan-accelerated systemd service in
  router mode on `http://127.0.0.1:8080`, serving `qwen3:8b` (`Q4_K_M`, cached
  in `/var/cache/llama-cpp`). Models load on demand and unload after 5 minutes
  of inactivity so VRAM stays free for desktop and gaming. CLI tools
  (`llama-cli`, `llama-server`, `llama-bench`) are also installed.
- **Intel Arc A750:** stays on `i915` rather than `xe` while hardware video
  encode (VA-API/QSV) is broken on `xe`; `LIBVA_DRIVER_NAME=iHD` and 32-bit
  `intel-media-driver` are configured for Steam/Proton.
- **Boot & garbage collection:** the 200 MiB ESP is shared with Windows, so
  `systemd-boot` is capped at 3 generations (`configurationLimit = 3`). Weekly
  automatic GC deletes generations older than 14 days and store optimisation
  runs automatically.
- **Dual boot & swap:** `time.hardwareClockInLocalTime = true` matches Windows.
  Compressed RAM swap (`zramSwap`) sits ahead of a 16 GiB swap file at
  `/var/lib/swapfile`.
- **Gaming, virtualisation & binaries:** Steam (Remote Play, local transfers,
  GameMode, Gamescope), Docker, libvirt/`virt-manager` (with SPICE USB
  redirection), and `nix-ld` for unpatched dynamically linked binaries.
- **Secrets & state:** this repository is public and contains no secrets (use
  `sops-nix` or `agenix` if needed; `hardware-configuration.nix` only contains
  disk UUIDs). `system.stateVersion` is pinned and should not be bumped
  casually.

## Rust tools & services

This configuration prefers mature, memory-safe Rust alternatives from nixpkgs
whenever they are daily-driver ready and do not sacrifice stability or
compatibility. Traditional tools remain available as fallbacks, except `sudo`
and `systemd-timesyncd`, which are replaced transparently.

| Classic tool | Replacement | Command | Purpose |
|---|---|---|---|
| `ls` | `lsd` | `lsd` | Directory listing with icons, colors and tree view |
| `cat` | `bat` | `bat` | File viewer with syntax highlighting and paging |
| `find` | `fd` | `fd` | Fast, `.gitignore`-aware file finder |
| `grep` | `ripgrep` | `rg` | Fast recursive text search |
| `cd` | `zoxide` | `z` / `zi` | Smart directory jumper based on frecency |
| `du` | `dust` | `dust` | Visual disk-usage tree |
| `rm` | `rip2` | `rip` | Safe deletion to a graveyard with undo |
| `tar` / `unzip` | `ouch` | `ouch` | Unified archive compress, decompress and list |
| `curl` | `xh` | `xh` | Friendly HTTP client for APIs |
| `top` / `htop` | `bottom` | `btm` | Terminal system and process monitor |
| `sysctl` | `systeroid` | `systeroid` / `systeroid-tui` | Kernel parameter viewer/editor (CLI and TUI) |
| `diff` | `delta` | `delta` | Syntax-highlighted diff viewer |
| `vim` / `nano` | `helix` | `hx` | Modal terminal editor (`$EDITOR` / `$VISUAL`) |
| `git` | `jujutsu` | `jj` | Git-compatible version control system |
| `nixos-rebuild` | `nh` | `nh` | NixOS rebuilds, diffs and store cleanup |
| `sudo` | `sudo-rs` | `sudo` | Drop-in memory-safe `sudo` replacement |
| `systemd-timesyncd` | `ntpd-rs` | `ntp-ctl` | Background NTP time sync service |
| — | `starship` | `starship` | Cross-shell prompt (enabled for `fish`) |
| — | `kondo` | `kondo` | Clean build artifacts (`target/`, `node_modules/`, …) |
| — | `deploy-rs` | `deploy` | Deploy remote NixOS flakes over SSH with rollback |

## Fresh install

From the NixOS installer ISO:

```bash
# Partition and mount the target, then generate hardware config
sudo nixos-generate-config --root /mnt

# Clone this repository into a temporary directory
git clone https://github.com/phaitonican/nixos-config /tmp/nixos-config

# Replace the repo's hardware config with the one generated on this machine
cp /mnt/etc/nixos/hardware-configuration.nix /tmp/nixos-config/hosts/nixos/

# Install
sudo nixos-install --flake /tmp/nixos-config#nixos

# Set a password for the main user and move the repo into their home directory
sudo nixos-enter --root /mnt -c 'passwd cenk'
sudo mv /tmp/nixos-config /mnt/home/cenk/nixos-config
sudo nixos-enter --root /mnt -c 'chown -R cenk:users /home/cenk/nixos-config'
```

`hardware-configuration.nix` is machine-specific—always replace it with the
file generated on the target machine rather than reusing this repo's copy.
