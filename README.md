# nixos-config

Personal NixOS desktop configuration, managed as a single flake. Prefers mature,
memory-safe Rust tools and services where they are daily-driver ready.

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
├── flake.nix                          # Inputs, nixosConfigurations.nixos, formatter
├── flake.lock                         # Pinned nixpkgs revision
├── hosts/
│   └── nixos/
│       ├── default.nix                # Entry: imports, hostname, user, stateVersion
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

`hosts/nixos/default.nix` is the sole entry point. Each module under `modules/`
covers one concern and is merged automatically by NixOS.

## Everyday workflow

Run all commands from the repository root (flake attribute `.#nixos`).

| Task | `nixos-rebuild` | `nh` |
|---|---|---|
| Rebuild and activate | `sudo nixos-rebuild switch --flake .#nixos` | `nh os switch .` |
| Update inputs and rebuild | `nix flake update && sudo nixos-rebuild switch --flake .#nixos` | `nh os switch . --update` |
| Update only nixpkgs and rebuild | `nix flake update nixpkgs && sudo nixos-rebuild switch --flake .#nixos` | `nh os switch . -U nixpkgs` |
| Build without activating | `sudo nixos-rebuild build --flake .#nixos` | `nh os build .` |
| Preview activation | `sudo nixos-rebuild dry-activate --flake .#nixos` | `nh os dry-activate .` |
| Activate until next reboot | `sudo nixos-rebuild test --flake .#nixos` | `nh os test .` |
| Build for next boot only | `sudo nixos-rebuild boot --flake .#nixos` | `nh os boot .` |
| List generations | `sudo nixos-rebuild list-generations` | `nh os info` |
| Roll back one generation | `sudo nixos-rebuild switch --rollback` | `nh os rollback` |
| Delete old generations | `sudo nix-collect-garbage -d` | `nh clean all --keep-since 14d --optimise` |

Pick an older generation in the `systemd-boot` menu at startup, or build the
full closure with `nix build .#`.

### Updating and making changes

Update `flake.lock` with `nix flake update` (all inputs) or
`nix flake update nixpkgs` (one input); inspect pins with
`nix flake metadata`. `nh os` accepts the same update flags (`--update`, or
`-U`/`--update-input <input>`), including for `build`/`test` before
activating. Review the lock diff and commit it with the change that requires it.

1. Edit the matching file in `modules/` (or add a new module and import it from
   `hosts/nixos/default.nix`).
2. Format with `nix fmt`, then evaluate without building:
   `nix eval --raw .#nixosConfigurations.nixos.config.system.build.toplevel.drvPath`.
3. Build (then switch) with `sudo nixos-rebuild build --flake .#nixos` and
   `sudo nixos-rebuild switch --flake .#nixos` (or `nh os build .` /
   `nh os switch .`).
4. Commit, including `flake.lock` if it changed.

For one-off tools, prefer `nix shell nixpkgs#<package>` over adding them to
`modules/packages.nix`.

> **Flakes and git:** Nix only sees tracked files in a git repository. `git add`
> new files before building, or use `--flake path:.#nixos` for untracked files. If
> flakes are not enabled yet, add `experimental-features = nix-command flakes`
> to `~/.config/nix/nix.conf`.

## System highlights

- **Local LLM:** `llama.cpp` runs as a Vulkan-accelerated systemd service in
  router mode on `http://127.0.0.1:8080`, serving `qwen3:8b` (`Q4_K_M`, cached
  in `/var/cache/llama-cpp`). Models load on demand and unload after 5 minutes
  idle; `llama-cli`, `llama-server` and `llama-bench` are installed too.
- **Intel Arc A750:** stays on `i915` while hardware video encode (VA-API/QSV)
  is broken on `xe`; `LIBVA_DRIVER_NAME=iHD` and 32-bit `intel-media-driver`
  cover Steam/Proton.
- **Boot, swap & GC:** the 200 MiB ESP is shared with Windows, so
  `systemd-boot` keeps at most 3 generations. Weekly GC deletes generations
  older than 14 days and the store optimises automatically. Compressed RAM
  swap (`zramSwap`) sits ahead of a 16 GiB swap file at `/var/lib/swapfile`.
  `time.hardwareClockInLocalTime = true` matches Windows.
- **Gaming & virtualisation:** Steam (Remote Play, local transfers, GameMode,
  Gamescope), Docker, libvirt/`virt-manager` (with SPICE USB redirection), and
  `nix-ld` for unpatched dynamically linked binaries.

## Rust tools & services

This configuration prefers mature, memory-safe Rust alternatives from nixpkgs
when they are daily-driver ready. Some classic tools remain installed alongside
them; `sudo` and `systemd-timesyncd` are replaced transparently.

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
| — | `jujutsu` | `jj` | Git-compatible VCS, installed alongside `git` |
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
