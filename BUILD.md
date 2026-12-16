# Building the Bootable Horizon Minecraft Server ISO

> **Historical note:** This document is out of date. It describes an Alpine Linux and Java 25 build. The current build uses Debian 12 and native Rust Horizon (no Java). See [README.md](README.md) for current steps.

This document provides detailed instructions for building a bootable Alpine Linux ISO that can run on any laptop via Ventoy USB.

## Prerequisites

### On Your Build Machine

#### CachyOS/Arch Linux (Recommended)
```bash
# Install required packages
sudo pacman -S --needed \
    qemu-system-x86 qemu-img qemu-common \
    libisoburn \
    squashfs-tools \
    git curl wget unzip tar \
    rust cargo \
    openrc logrotate
```

#### Debian/Ubuntu
```bash
sudo apt install qemu-system-x86 qemu-utils xorriso squashfs-tools \
    git curl wget unzip tar build-essential
```

#### Fedora/RHEL
```bash
sudo dnf install qemu-system-x86_64 xorriso squashfs-tools \
    git curl wget unzip tar
```

**Note for CachyOS users:**
- `qemu-arch-extra` → Use `qemu-system-x86` (different package name)
- `xorriso` → Available as `libisoburn` in cachyos-extra-v3 repo
- `alpine-sdk` → Not available; use standard build tools instead

### Required Downloads

1. **Alpine Linux minirootfs** (minimal for USB boot):
   - Download from: https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-minirootfs-3.20.0-x86_64.tar.gz

2. **Horizon Server Binaries**:
   - Located at: /home/dio/Documents/horizon-linux-x86_64/
   - Contains: horizon-server, horizon-ctl, horizon-prepare

3. **Minecraft JAR Files**:
   - From: /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/minecraft/26.3/jars/
   - Required: server-game.jar, client.jar, server.jar

4. **Prepared Game Files**:
   - From: /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/horizon-client/26.3/
   - Required: registries.json, commands.json, facts.json, item-types.json

## Build Process

### Step 1: Create Working Directory

```bash
cd /home/dio/bootable-minecraft-server
mkdir -p iso/rootfs
```

### Step 2: Bootstrap Alpine Root Filesystem

```bash
cd iso/rootfs

# Download and extract Alpine minirootfs
wget https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-minirootfs-3.20.0-x86_64.tar.gz
tar xzf alpine-minirootfs-3.20.0-x86_64.tar.gz

# Create required directories
mkdir -p /opt/minecraft/{jars,mods,games}
mkdir -p /var/lib/minecraft/{world,backups}
mkdir -p /var/log/minecraft/logs
mkdir -p /etc/minecraft
mkdir -p /usr/local/bin
```

### Step 3: Install Packages (via apk in chroot)

```bash
# Mount necessary filesystems
mount -t proc /proc /proc
mount -t sysfs /sys /sys
mount -o bind /dev /dev

# Update package index
apk update

# Install runtime packages
apk add openjdk25-jdk python3 curl logrotate sudo openrc

# Unmount
umount /dev /sys /proc
```

### Step 4: Copy Horizon & Minecraft Files

```bash
# Copy horizon binaries from host
cp /home/dio/Documents/horizon-linux-x86_64/horizon-server \
   /home/dio/Documents/horizon-linux-x86_64/horizon-ctl \
   /home/dio/Documents/horizon-linux-x86_64/horizon-prepare \
   /opt/minecraft/

# Copy JAR files
cp /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/minecraft/26.3/jars/*.jar \
   /opt/minecraft/jars/

# Copy prepared game files
cp -r /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/horizon-client/26.3/*.json \
   /opt/minecraft/
```

### Step 5: Create OpenRC Init Scripts

Create /etc/init.d/minecraft-server:

```bash
#!/sbin/openrc-run
# Horizon Minecraft Server

command="/opt/minecraft/horizon-ctl"
command_args="start"
command_user="minecraft:minecraft"
pidfile="/var/run/minecraft-server.pid"
output_log="/var/log/minecraft/logs/server.log"
error_log="/var/log/minecraft/logs/server.log"

depend() {
    need net
    use dns
}

start_pre() {
    mkdir -p /var/lib/minecraft
    mkdir -p /var/log/minecraft/logs
    
    if [ ! -f /var/lib/minecraft/world/server.toml ]; then
        einfo "Initializing Minecraft server..."
        cd /var/lib/minecraft
        su -s /bin/sh -c "/opt/minecraft/horizon-ctl init --eula --world HorizonWorld --port 25565 --whitelist --yes" minecraft 2>/dev/null || true
    fi
}
```

Make it executable:
```bash
chmod +x /etc/init.d/minecraft-server
rc-update add minecraft-server default
```

### Step 6: Create Minecraft User

```bash
addgroup -S minecraft
adduser -S -G minecraft -h /var/lib/minecraft -s /bin/sh minecraft
```

### Step 7: Set Permissions

```bash
chown -R minecraft:minecraft /var/lib/minecraft
chown -R minecraft:minecraft /var/log/minecraft
chown -R minecraft:minecraft /opt/minecraft
chmod +x /opt/minecraft/horizon-*
```

### Step 8: Create Default Configuration

Create /etc/minecraft/server.toml:

```toml
# Horizon Minecraft Server Configuration
world = "HorizonWorld"
port = 25565
host = "0.0.0.0"
difficulty = "medium"
online_mode = true
max_players = 20
view_distance = 10
simulation_distance = 8
spawn_protection = true
whitelist = true
log_level = "info"
```

### Step 9: Create Boot Script

Create /usr/local/bin/start-server.sh:

```bash
#!/bin/bash
cd /var/lib/minecraft
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk
export PATH=$PATH:$JAVA_HOME/bin
/opt/minecraft/horizon-ctl start
```

```bash
chmod +x /usr/local/bin/start-server.sh
```

### Step 10: Create ISO

```bash
cd /home/dio/bootable-minecraft-server/iso

# Create ISO with boot configuration
xorriso -as mkisofs \
  -o minecraft-server.iso \
  -V "HOPE-MC-LIVE" \
  -R -J \
  -b isolinux/isolux.bin \
  -no-emul-boot \
  -boot-load-size 4 \
  -boot-info-table \
  -isohybrid-mbr /usr/lib/ISOLINUX/ISOLINUX.BIN \
  rootfs/
```

### Step 11: Create Persistence Image (Optional)

```bash
# Create 2GB persistent storage
cd /home/dio/bootable-minecraft-server
dd if=/dev/zero of=persistence.img bs=1M count=2048
mkfs.ext4 persistence.img
```

## Ventoy Setup

### Adding to Ventoy USB

1. Copy minecraft-server.iso to your Ventoy USB drive
2. Copy persistence.img to the same USB drive (if using)
3. Boot from Ventoy and select the ISO

### Ventoy Configuration (Optional)

Create ventoy.json in the same directory:

```json
{
    "menu_alias": [
        {
            "image": "/minecraft-server.iso",
            "alias": "Horizon Minecraft Server"
        }
    ],
    "persistence": [
        {
            "image": "/persistence.img",
            "mount_point": "/mnt/persistence"
        }
    ]
}
```

## Testing the Build

### QEMU Test

```bash
# Test in QEMU
qemu-system-x86_64 \
  -m 2G \
  -cdrom minecraft-server.iso \
  -boot d \
  -netdev user,id=net0,hostfwd=tcp::25565-:25565 \
  -device virtio-net-pci,netdev=net0
```

### Real Hardware Test

1. Plug USB into any laptop
2. Boot from USB (enter BIOS/UEFI and select USB as boot device)
3. Wait for Alpine to load
4. Server should start automatically, or run:
   /usr/local/bin/start-server.sh

## Troubleshooting

### Server Won't Start

```bash
# Check if Java is installed
java -version

# Check if binaries exist
ls -la /opt/minecraft/

# Check logs
cat /var/log/minecraft/*.log
```

### Port Already In Use

```bash
# Check what's using port 25565
ss -tlnp | grep 25565

# Change port in configuration
sed -i 's/port = 25565/port = 25566/' /etc/minecraft/server.toml
```

### Permission Denied

```bash
# Fix permissions
chown -R minecraft:minecraft /var/lib/minecraft
chmod +x /opt/minecraft/horizon-*
```

### Memory Issues

```bash
# Adjust JVM settings
# Edit /opt/minecraft/jvm.args
-Xms512M
-Xmx1024M
```

## Build Verification

After building, verify:

1. Horizon binaries present at /opt/minecraft/
2. JAR files at /opt/minecraft/jars/
3. Prepared game files at /opt/minecraft/*.json
4. Minecraft user created
5. Init script configured
6. ISO created and bootable

## Quick Start (After Boot)

```bash
# Check server status
/opt/minecraft/horizon-ctl status

# View logs
/opt/minecraft/horizon-ctl logs -f

# Add operators
/opt/minecraft/horizon-ctl op YourName

# Add more players to whitelist
/opt/minecraft/horizon-ctl whitelist add PlayerName

# Enable web panel
/opt/minecraft/horizon-ctl panel  # Get login link
```

---

## Cross-Play Compatibility

### Standard Minecraft Java Edition Players
Yes! Standard Minecraft players can join directly!

- Horizon server uses Java Edition protocol 26.3 (Minecraft 1.20.1+)
- Connects via port 25565
- Works with official Minecraft launcher
- Online mode (Microsoft auth) or offline mode (for LAN)

### Horizon Client Players
Full compatibility - Players using the Horizon launcher have seamless experience with all features.

### Bedrock Edition Players
Requires Geyser proxy - Optional setup for consoles, mobile, Windows 10/11.

See docs/GEYER_SETUP.md for Bedrock cross-play configuration.

---

## File Sizes Estimate

| Component | Size |
|-----------|------|
| Alpine ISO (squashfs) | ~100 MB |
| Horizon binaries | ~55 MB |
| Minecraft JARs | ~69 MB |
| Prepared files | ~200 MB |
| Total (compressed) | ~350 MB |

