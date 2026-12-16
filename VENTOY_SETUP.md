# Ventoy Setup Instructions for Bootable Minecraft Server

> **Note:** Some file names and commands here are older than the current build. The current image is a Debian 12 live ISO and Horizon is a native Rust server (no Java, no JVM settings). For RAM tuning, edit `view_distance` and `simulation_distance` in `server.toml`. See [README.md](README.md).

## Overview

This bootable Linux system runs the Horizon Rust-based Minecraft server. It can be booted from any x86_64 laptop via Ventoy USB.

## Files Required

1. `minecraft-rootfs.tar.gz` - Root filesystem archive (~530 MB)
2. `persistence.img` - Optional persistence image for data survival (4 GB)

## Step-by-Step Ventoy Setup

### 1. Verify Ventoy USB

Ensure your USB drive has Ventoy installed. The USB should have:
- EFI partition for UEFI boot
- Data partition for ISO files

### 2. Copy Files to USB

```bash
# Copy the rootfs archive to your Ventoy USB
cp minecraft-rootfs.tar.gz /path/to/ventoy/

# Optionally copy the persistence image
cp persistence.img /path/to/ventoy/
```

### 3. Create Persistence Partition (Recommended)

For world data to survive reboots, create a second partition:

**Using fdisk (from another Linux machine):**
```bash
# Identify your USB device
lsblk  # Look for the Ventoy USB

# Partition the USB
sudo fdisk /dev/sdX
  # n (new partition)
  # Partition number: 2
  # Default first sector
  # +4G (size)
  # t (change type)
  # 2
  # 83 (Linux)
  # w (write)

# Format the persistence partition
sudo mkfs.ext4 -L persistence /dev/sdX2
```

### 4. Boot from USB

1. Insert USB into target laptop
2. Enter BIOS/UEFI and select USB as boot device
3. In Ventoy menu, select `minecraft-rootfs.tar.gz`
4. Wait for system to boot (10-30 seconds)

## First Boot Instructions

After boot, you'll see a shell prompt. The Horizon server needs to be initialized:

### Option A: Auto-initialize (Recommended)

```bash
# Run initialization
/opt/minecraft/horizon-server init \
  --eula \
  --world "HorizonWorld" \
  --port 25565 \
  --whitelist \
  --player "YourName" \
  --yes

# Or for LAN/offline mode (no Microsoft account):
/opt/minecraft/horizon-server init \
  --eula \
  --world "HorizonWorld" \
  --port 25565 \
  --offline \
  --yes
```

### Option B: Full Initialization

```bash
# Initialize server with all options
/opt/minecraft/horizon-server init \
  --eula \
  --world "HorizonWorld" \
  --seed "minecraft-seed-here" \
  --port 25565 \
  --difficulty medium \
  --whitelist \
  --player "YourName" \
  --op "YourName" \
  --yes
```

### Start the Server

```bash
# Start server in background
/opt/minecraft/horizon-server start

# Check status
/opt/minecraft/horizon-server status

# View logs
/opt/minecraft/horizon-server logs -f
```

### Stop the Server

```bash
/opt/minecraft/horizon-server stop
```

## Connection from Minecraft

### Java Edition (Standard Minecraft)

1. Launch Minecraft Java Edition 1.20.1 or later
2. Select Multiplayer → Direct Connect
3. Enter: `your-server-ip:25565`
4. Click Connect

### Horizon Client

1. Open Horizon Launcher
2. Add Server in Multiplayer menu
3. Enter: `your-server-ip:25565`

### Bedrock Edition (with Geyser)

If you've added Geyser support:
1. Port 19132 UDP
2. Add server in Bedrock settings

## Firewall Configuration

If connecting from outside local network:
```bash
# Open Minecraft port
iptables -A INPUT -p tcp --dport 25565 -j ACCEPT

# For Bedrock (if Geyser installed)
iptables -A INPUT -p udp --dport 19132 -j ACCEPT

# Web panel port
iptables -A INPUT -p tcp --dport 8130 -j ACCEPT
```

## Management Commands

```bash
# Server lifecycle
/opt/minecraft/horizon-server start
/opt/minecraft/horizon-server stop
/opt/minecraft/horizon-server restart
/opt/minecraft/horizon-server status

# Player management
/opt/minecraft/horizon-server --dir /var/lib/minecraft init --whitelist --player "Name1" --op "Name1" --yes
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add PlayerName
/opt/minecraft/horizon-server --dir /var/lib/minecraft op PlayerName

# Console commands
/opt/minecraft/horizon-server cmd "say Hello World"
/opt/minecraft/horizon-server cmd "give @a diamond 64"

# Backups
/opt/minecraft/horizon-server backup
/opt/minecraft/horizon-server restore backup-name

# Web panel
/opt/minecraft/horizon-server panel
```

## Persistence Behavior

### With Persistence Partition (Recommended)
- World data (`/var/lib/minecraft/world/`) persists
- Server configuration persists
- Logs persist
- Just reboot to save state

### Without Persistence
- World data is lost on reboot
- Server resets to initial state
- Use for testing only

## Troubleshooting

### Server won't start
```bash
# Check binaries
ls -la /opt/minecraft/

# Check logs
cat /var/log/minecraft/logs/*.log
```

### Port already in use
```bash
# Find process using port
ss -tlnp | grep 25565

# Change port in config
/opt/minecraft/horizon-server config set server.port=25566
```

### Permission issues
```bash
# Fix permissions
chmod +x /opt/minecraft/horizon-*
```

## Hardware Requirements

| Minimum | Recommended |
|---------|-------------|
| 2GB RAM | 4GB+ RAM |
| 2 CPU cores | 4+ cores |
| 8GB USB drive | 16GB USB drive |

## Performance Tuning

Horizon does not use Java, so there are no JVM memory flags. Tune the world
settings in `server.toml` instead:

```bash
# Lower view distance to use less RAM and CPU
/opt/minecraft/horizon-server --dir /var/lib/minecraft config set server.view_distance=8 server.simulation_distance=6
```

## Files on USB

```
Ventoy USB:
├── minecraft-rootfs.tar.gz    (main bootable system)
├── persistence.img            (optional: 2GB+ ext4 image)
└── VENTOY_SETUP.md            (this file)
```

## Useful Links

- Horizon: https://playhorizon.dev
- Horizon GitHub: https://github.com/ludovic111/horizon
- GeyserMC: https://github.com/GeyserMC/Geyser
- Ventoy: https://www.ventoy.net
