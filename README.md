# Bootable Horizon Minecraft Server

A bootable Debian 12 live ISO that runs the [Horizon](https://github.com/horizon-rust/horizon) Minecraft server on any x86-64 laptop or virtual machine. Horizon is a native Rust rewrite of Minecraft: Java Edition 26.3. It does not need Java.

The server runs on port `25565` and uses a separate ext4 disk labeled `MC_DATA` for the world, config, and logs.
You can boot the ISO from a Ventoy USB drive, or run it as a QEMU/KVM virtual machine on your own laptop.

## Status

- Tested in QEMU/KVM on Debian 12 with a real Minecraft client.
- A player joined, played, and got admin rights. See `CRACKED_PLAYERS.md` for cracked-client notes.
- Ventoy USB boot on real hardware is not tested yet.
- playit.gg public access needs a one-time signup with your own secret.

## Features

- **Horizon Minecraft Server** - native Rust x86-64 server (no Java runtime) with the Horizon web panel.
- **Cracked/TLauncher support** - `online_mode = false` and `whitelist = false` by default.
- **playit.gg agent** - included for public access without port forwarding. Needs first-run setup.
- **Web management panel** - `http://127.0.0.1:8130` inside the guest.
- **Persistent storage** - 4 GB ext4 disk labeled `MC_DATA`.
- **Wi-Fi ready** - NetworkManager and firmware packages included.
- **Optional VM mode** - start and stop scripts for QEMU/KVM.

## Quick Start

### 1. Build the ISO (Debian/Ubuntu or Arch)

Debian/Ubuntu dependencies:

```bash
sudo apt-get install -y debootstrap debian-archive-keyring grub-common grub-pc-bin \
  grub-efi-amd64-bin xorriso squashfs-tools mtools rsync fakeroot \
  qemu-system-x86 qemu-utils ca-certificates curl
```

On CachyOS/Arch, use `scripts/install-build-deps.sh`.

Build the root filesystem, the ISO, and a fresh persistence disk:

```bash
sudo ./scripts/build-debian-base.sh
sudo ./scripts/create-bootable-iso.sh

# Fresh 4 GB persistence disk
truncate -s 4G persistence.img
mkfs.ext4 -q -F -L MC_DATA persistence.img
```

Outputs:

- `bootable-minecraft-server.iso` (about 724 MB)
- `persistence.img` (4 GB, label `MC_DATA`)

### 2. Run as a VM on your laptop

Needs `/dev/kvm` and `qemu-system-x86_64`. The VM uses 2 GB RAM, 2 vCPUs, and forwards TCP port 25565 to the host.

```bash
./scripts/run-vm-server.sh    # start and wait for "Done (...)"
./scripts/stop-vm-server.sh   # stop the VM
```

- Log: `vm/serial.log`
- Players on the same LAN join `YOUR_LAN_IP:25565`.
- Players on the host machine join `localhost:25565`.
- The VM keeps running after the script exits. It stops when you stop it or the host powers off.

The world and config live in `persistence.img`. If the VM is killed instead of stopped cleanly, run `e2fsck -f -y persistence.img` before you edit the disk offline.

### 3. Test the ISO

```bash
./scripts/test-vm.sh
```

This boots the ISO in QEMU and checks the serial log for the server ready message.

### 4. Ventoy USB

1. Install Ventoy on the USB drive.
2. Copy `bootable-minecraft-server.iso` to the USB drive.
3. Make an ext4 partition or disk labeled `MC_DATA` for the world and config.
4. Boot the laptop from Ventoy and select the ISO.

See `README_VENTOY.md` and `VENTOY_SETUP.md` for details.

## Scripts

| Script | Description |
|--------|-------------|
| `scripts/build-debian-base.sh` | Builds the Debian 12 root filesystem with Horizon |
| `scripts/create-bootable-iso.sh` | Builds the bootable GRUB ISO from the root filesystem |
| `scripts/test-vm.sh` | Boots the ISO in QEMU and checks that the server starts |
| `scripts/run-vm-server.sh` | Starts the VM server in the background and waits for ready |
| `scripts/stop-vm-server.sh` | Stops the VM server |
| `scripts/install-build-deps.sh` | Installs build dependencies on CachyOS/Arch |
| `scripts/sync-binaries.sh` | Copies Horizon binaries into `build-assets/` |

## Configuration

The first boot seeds `/var/lib/minecraft/server.toml` from the ISO. After that, edit `/var/lib/minecraft/server.toml` on the `MC_DATA` disk (top level of `persistence.img`), not `server.properties`.

```toml
[server]
port = 25565
bind = ""                      # empty: listen on every address
motd = "A Minecraft Server"
max_players = 20
online_mode = false            # false allows cracked clients
whitelist = false              # false allows any name; true allows only listed players
enforce_whitelist = false
view_distance = 10

[world]
name = "HorizonWorld"
game_mode = "survival"
difficulty = "easy"
```

With `online_mode = false`, player names are not verified. Anyone who knows the address can join under any name, and admin rights attach to the name in `ops.json`.

Default settings in this repo use `online_mode = false` and `whitelist = false` for easy testing with cracked clients. Turn the whitelist on before you share a public address widely. To add a player to the whitelist, use the server console or `horizon-server --dir /var/lib/minecraft whitelist add NAME` inside the guest.

### Web panel

The Horizon panel runs at `http://127.0.0.1:8130` inside the guest. It accepts local connections only. Use `horizon-server panel` inside the guest to print a login link.

### playit.gg public access

The guest includes the playit.gg agent. First-time setup needs easy manual steps. Run them inside the guest:

```bash
sudo systemctl stop playit
playit        # follow the signup link and save your secret
sudo systemctl start playit
```

The pre-installed service is `playit.service`. See `REBUILD_GUIDE.md` for more detail.

## Directory Structure

```
├── build-assets/        # Horizon binaries and prepared game resources
├── docs/                # Architecture, cross-play, Geyser notes
├── iso/
│   └── rootfs/          # Source rootfs files used for the build
├── scripts/             # Build, test, and VM scripts
├── .github/             # CI workflow, contributing guide
├── bootable-minecraft-server.iso   # Build output (not tracked)
├── persistence.img                 # World/config disk (not tracked)
└── README.md
```

## Requirements

- **Guest**: x86-64 CPU, 2 GB RAM (tested with 2 GB), BIOS or UEFI
- **Build host**: Debian/Ubuntu or Arch-based Linux, root for the build scripts
- **VM mode**: `/dev/kvm` and QEMU
- **Ventoy**: GPT partition table on the USB drive
- **Game**: Minecraft: Java Edition 26.3 clients (Horizon implements that version natively)

## Documentation

- [REBUILD_GUIDE.md](REBUILD_GUIDE.md) - Build and rebuild steps
- [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) - Dependency details
- [README_VENTOY.md](README_VENTOY.md) - Ventoy setup
- [CRACKED_PLAYERS.md](CRACKED_PLAYERS.md) - Cracked client notes
- [GLOBAL_ACCESS.md](GLOBAL_ACCESS.md) - Public access notes
- [docs/HOSTING_PLAN.md](docs/HOSTING_PLAN.md) - Hosting service design: Horizon-only first, other engines later
- [docs/CROSS_PLAY.md](docs/CROSS_PLAY.md) - Cross-play notes (older notes; Bedrock needs Geyser, add later)

Older root-level planning docs (`BUILD.md`, `REBUILD_GUIDE.md`, `FINAL_*.md`, and similar) are historical. Some of them mention Alpine Linux, Java 25, or Minecraft JAR files. The current base is Debian 12, and Horizon is a native Rust program with no Java.

## GitHub Actions

The workflow in `.github/workflows/build.yml` builds the ISO and a 4 GB persistence image on pushes to `main` (and manual runs). Download both from the workflow run's Artifacts section.

## Contributing

1. Fork the repository and make a branch.
2. Run `bash -n scripts/*.sh` and test in QEMU.
3. Open a pull request. See `.github/CONTRIBUTING.md`.

## Credits

- [Horizon](https://github.com/horizon-rust/horizon) - Minecraft server
- [Debian](https://www.debian.org) - Base operating system
- [Ventoy](https://www.ventoy.net) - Bootable USB tool
- [playit.gg](https://playit.gg) - NAT traversal

## License

MIT - see [LICENSE](LICENSE).
