# Bootable Horizon Minecraft Server

A bootable Linux server ISO that runs the [Horizon](https://github.com/horizonmc/horizon) Minecraft server, designed to run on any x86_64 laptop via Ventoy USB.

## Features

- **Horizon Minecraft Server** - Native Rust server implementation
- **Cracked/TLauncher support** - `online_mode = false` enabled
- **playit.gg global access** - Built-in NAT traversal
- **Web management panel** - Native Horizon panel on http://127.0.0.1:8130
- **Persistent storage** - 4GB ext4 disk image for world saves
- **Wi-Fi ready** - NetworkManager + firmware packages

## Quick Start

### Local Test (QEMU)

```bash
# Install dependencies (CachyOS/Arch)
sudo pacman -S --needed debootstrap grub libisoburn squashfs-tools fakeroot rsync qemu-system-x86 mtools

# Build
sudo ./scripts/build-debian-base.sh
sudo ./scripts/create-bootable-iso.sh

# Test
./scripts/test-vm.sh
```

### Ventoy USB

1. Install Ventoy on USB drive
2. Copy `bootable-minecraft-server.iso` to USB
3. Create ext4 partition, label `MC_DATA`
4. Boot and select ISO

## Build Scripts

| Script | Description |
|--------|-------------|
| `scripts/build-debian-base.sh` | Creates Debian 12 rootfs with Horizon |
| `scripts/create-bootable-iso.sh` | Builds bootable ISO with GRUB |
| `scripts/test-vm.sh` | Tests ISO in QEMU |
| `scripts/sync-binaries.sh` | Copies Horizon binaries to build-assets |

## Directory Structure

```
├── build-assets/
│   ├── binaries/        # Horizon binaries (4 files)
│   ├── jars/            # Minecraft JARs
│   └── resources/       # Prepared game resources (314MB)
├── iso/
│   ├── rootfs/          # Original working rootfs (preserved)
│   └── rootfs-debian/   # Build output
├── scripts/             # Build and test scripts
└── bootable-minecraft-server.iso  # Final output
```

## Server Management

```bash
# SSH into the running VM (if SSH enabled)
sudo systemctl status minecraft-server

# Stop server
sudo systemctl stop minecraft-server

# Check logs
journalctl -u minecraft-server -f
```

### First Boot Instructions

After booting from USB:
1. System boots, kernel loads, first-boot service seeds config
2. `horizon-server` starts, listens on `0.0.0.0:25565`
3. Web panel available at http://127.0.0.1:8130
4. Add operators: `horizon-server op YourName`
5. Add to whitelist: `horizon-server cmd "whitelist add PlayerName"`

### playit.gg Global Access

```bash
# Stop the pre-installed service
sudo systemctl stop playit

# Run playit interactively to get your signup link
playit

# Follow the link, copy the secret from your playit.gg dashboard,
# paste it when prompted, then Ctrl+C to exit

# Start the service again
sudo systemctl start playit
```

## Configuration

Edit `/var/lib/minecraft/server.toml` after mounting persistence:

```toml
[server]
port = 25565
bind = "0.0.0.0"
motd = "A Minecraft Server"
max_players = 20
online_mode = false
whitelist = true
view_distance = 10

[world]
name = "HorizonWorld"
game_mode = "survival"
difficulty = "easy"
```

## Requirements

- **Guest**: x86_64 CPU, 2GB+ RAM, UEFI or BIOS
- **Host (build)**: CachyOS/Arch Linux with glibc, KVM recommended
- **Ventoy**: GPT partition table

## Documentation

- [REBUILD_GUIDE.md](REBUILD_GUIDE.md) - Build instructions
- [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) - Dependency details
- [README_VENTOY.md](README_VENTOY.md) - Ventoy setup

## Contributing

1. Fork the repository
2. Make changes
3. Submit pull request

## License

MIT - See LICENSE file

## Credits

- [Horizon Minecraft](https://github.com/horizonmc/horizon) - Rust-based Minecraft server
- [Debian](https://debian.org) - Base operating system
- [Ventoy](https://www.ventoy.net) - Boot ISO tool

---

## Deploying to GitHub

To deploy this project to GitHub:

```bash
# 1. Create repository
gh repo create your-username/bootable-minecraft-server --public --description "Bootable Linux server running Horizon Minecraft"

# 2. Push code
git add .
git commit -m "Initial commit: Bootable Horizon Minecraft Server"
git push -u origin main
```

## Artifacts

The build workflow automatically creates two artifacts:
- `bootable-minecraft-server.iso` - The bootable image
- `persistence-image` - 4GB ext4 disk image for world saves

Download from the Actions tab after a successful build.

## Releases

Create a release to distribute ISOs:

```bash
gh release create v1.0.0 \
    --title "First Release" \
    --notes "Bootable Horizon Minecraft Server ISO"
```
