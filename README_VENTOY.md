# Bootable Horizon Minecraft Server - Ventoy Setup

> **Note:** Some file names and steps here are older than the current build. The current image is a Debian 12 live ISO (`bootable-minecraft-server.iso`) and Horizon is a native Rust server for Minecraft: Java Edition 26.3 (no Java). See [README.md](README.md) for current facts.

## Overview

This is a bootable Linux-based Minecraft server using Horizon, a native Rust server for Minecraft: Java Edition 26.3. It does not need Java.

## Files

- `minecraft-rootfs.tar.gz` - Root filesystem archive (~500MB)
- `boot/` - Boot loader configuration
- `server-config/` - Server configuration files

## Quick Start (Ventoy)

1. Copy `minecraft-rootfs.tar.gz` to your Ventoy USB drive
2. Create a persistence partition (ext4, 2GB+):
   - Partition 2: persistence data storage
3. Boot from Ventoy

## Manual Boot (No Persistence)

After boot, run:
```bash
# Mount necessary filesystems
mount -t proc proc /proc
mount -t sysfs sysfs /sys  
mount -t devtmpfs devtmpfs /dev

# Initialize server if needed
cd /var/lib/minecraft
if [ ! -f world/server.toml ]; then
    /opt/minecraft/horizon-ctl init --eula --world HorizonWorld --port 25565 --whitelist --yes
fi

# Start server
/opt/minecraft/horizon-ctl start
```

## Server Management Commands

```bash
# Start server
/opt/minecraft/horizon-ctl start

# Stop server  
/opt/minecraft/horizon-ctl stop

# Check status
/opt/minecraft/horizon-server --dir /var/lib/minecraft status

# View logs
/opt/minecraft/horizon-server --dir /var/lib/minecraft logs -f

# Add player to whitelist
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add PlayerName

# Make player operator
/opt/minecraft/horizon-server --dir /var/lib/minecraft op PlayerName

# Get web panel link
/opt/minecraft/horizon-ctl panel

# Backup world
/opt/minecraft/horizon-ctl backup

# Restore from backup
/opt/minecraft/horizon-ctl restore <backup-name>
```

## Cross-Play Compatibility

✅ **Standard Minecraft Java Edition players CAN join**
- Port: 25565
- Protocol: Java Edition 26.3 (1.20.1+)
- Works with official Minecraft launcher
- Online mode (Microsoft auth) or offline mode

🔧 **Bedrock Edition requires Geyser proxy** (optional)
- Install Geyser for Bedrock cross-play
- See docs/GEYER_SETUP.md

## Hardware Requirements

| Minimum | Recommended |
|---------|-------------|
| 2GB RAM | 4GB+ RAM |
| 2 CPU cores | 4+ cores |
| 8GB USB | 16GB USB |

## Cross-Platform Notes

- Works on any x86_64 laptop
- No GPU acceleration needed (server mode)
- CPU-only operation
- Works with CachyOS, Arch, Debian, Ubuntu, Fedora

## Persistence Setup

For data to survive reboots, create a persistence partition:

```bash
# Create 2GB ext4 partition as partition 2
dd if=/dev/zero of=/dev/sdX2 bs=1M count=2048
mkfs.ext4 /dev/sdX2

# Or use a file:
dd if=/dev/zero of=persistence.img bs=1M count=2048
mkfs.ext4 persistence.img
```

## Troubleshooting

### Server won't start
```bash
# Check binaries
ls -la /opt/minecraft/

# Check logs
cat /var/log/minecraft/*.log
```

### Port already in use
```bash
# Find process using port
ss -tlnp | grep 25565

# Change port in config
/etc/minecraft/server.toml
```

### Permission issues
```bash
# Fix permissions
chown -R root:root /var/lib/minecraft
chmod +x /opt/minecraft/horizon-*
```

# USB Flash Drive Instructions

## Quick Flash (Recommended)

The simplest method uses `dd` via the included script:

```bash
cd /home/dio/bootable-minecraft-server

# 1. Identify your USB device
lsblk -o NAME,SIZE,MODEL

# 2. Run the flash script (replace /dev/sdX with your USB)
./scripts/quick-flash.sh /dev/sdX
```

## Advanced Flash

For more control, use the interactive script:

```bash
./scripts/wipe-and-flash.sh /dev/sdX
```

This script will:
1. Prompt for confirmation
2. Wipe old data from the USB
3. Flash the ISO using Balena Etcher or xorriso
4. Verify the ISO structure

## Manual Method with Balena Etcher

1. Open Balena Etcher
2. Click "Flash from file" and select:
   `bootable-minecraft-server.iso`
3. Click "Select target" and choose your USB device
4. Click "Flash!"

## Verifying the Flash

After flashing, verify the USB:

```bash
# Check if it mounted
lsblk -f | grep sdX

# View ISO contents (if mounted at /mnt)
ls /mnt/

# Or use 7z to peek inside
7z l bootable-minecraft-server.iso
```

## Expected Output

The USB should contain:
- `EFI/` - EFI bootloader
- `boot/` - Boot files  
- `live/` - Kernel and initramfs
- `live/filesystem.squashfs` - Debian root filesystem
- `persistence.conf` - Persistence configuration

## Boot Instructions

1. Insert USB into target computer
2. Power on and enter BIOS/UEFI (F2, F12, DEL during boot)
3. Set USB as first boot device
4. Save and exit

On first boot:
- Login: `user` (no password)
- Server starts automatically on `*:25565`
- Web panel: http://127.0.0.1:8130

