# Bootable Horizon Minecraft Server - Build Blueprint

> **Historical note:** This blueprint is out of date. It describes Alpine Linux and a Java 25 runtime. The current build uses Debian 12, and Horizon is native Rust with no Java. See [../README.md](../README.md).

## Project Objective

Create a **bootable Alpine Linux live USB** that can be used with **Ventoy** to host a **Horizon Rust-based Minecraft server**. The solution must be portable across varying hardware configurations (different CPUs, GPUs, RAM) with persistent data storage and cross-play support.

---

## Phase 1: Research & Analysis ✅ COMPLETE

### 1.1 Horizon Server Technical Stack
- **Engine**: Rust-based Minecraft server engine (Java Edition 26.3)
- **Native Binaries** (at `/home/dio/Documents/horizon-linux-x86_64/`):
  - `horizon-server` (50.6 MB) - Main server binary
  - `horizon-ctl` (1.1 MB) - Control utility with whitelist, ops, logs, backup, status commands  
  - `horizon-prepare` (1.9 MB) - Resource preparation tool

### 1.2 Minecraft JAR Files (located at `~/.local/share/horizon-launcher/...`)
- `/home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/minecraft/26.3/jars/`
  - `client.jar` (41.5 MB)
  - `server-game.jar` (25.3 MB)  
  - `server.jar` (62.3 MB)

### 1.3 Prepared Game Files (from `horizon-prepare`)
- Located at `~/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/horizon-client/26.3/`
- Key files: `registries.json`, `commands.json`, `facts.json`, `item-types.json`, `entity-types.json`, `block-behaviours.json`, `gameplay-facts.json`, etc.

### 1.4 Cross-Play Compatibility
| Platform | Connectivity | Notes |
|----------|-------------|-------|
| **Java Edition (Standard)** | Direct | Protocol 26.3, port 25565 |
| **Horizon Client** | Seamless | Full feature parity |
| **Bedrock Edition** | Requires Geyser | Uses Geyser standalone proxy |

---

## Phase 2: System Architecture Blueprint

### 2.1 Base OS Choice: Alpine Linux 3.20
**Rationale:**
- Minimal footprint (~100MB compressed)
- Excellent container/live USB support
- OpenRC for lightweight init
- Available OpenJDK 25+ packages

### 2.2 File System Layout

```
/ (root filesystem from SquashFS - read-only)
├── /opt/minecraft/
│   ├── horizon-server      (Rust Minecraft server binary)
│   ├── horizon-ctl         (Control CLI)
│   ├── horizon-prepare     (Asset preparator)
│   ├── jars/
│   │   ├── server-game.jar
│   │   ├── client.jar
│   │   └── server.jar
│   └── mods/               (Resource packs, datapacks)
├── /var/lib/minecraft/
│   ├── world/              (World data - persistent)
│   ├── backups/            (Backup archive)
│   └── server.toml         (Configuration)
├── /var/log/minecraft/
│   └── logs/               (Server logs)
└── /etc/minecraft/
    └── server.toml         (Runtime configuration)
```

### 2.3 Persistence Mechanism
```
overlayfs:
  ├── lower: SquashFS image (read-only ISO layer)
  ├── upper: ext4 partition on USB (writable changes)
  └── merged: /var/lib/minecraft, /opt/minecraft/logs
```

---

## Phase 3: Build Process

### 3.1 Prerequisites for Build Machine
```bash
# Required tools (install on build machine)
# Debian/Ubuntu:
sudo apt install qemu-system-x86 qemu-utils xorriso squashfs-tools alpine-sdk git curl wget

# Fedora/RHEL:
sudo dnf install qemu-system-x86_64 xorriso squashfs-tools git curl

# CachyOS/Arch:
sudo pacman -S --needed \
    qemu-system-x86 qemu-img qemu-common \
    libisoburn \
    squashfs-tools \
    git curl wget \
    rust cargo \
    openrc logrotate
```

### 3.2 Required Downloads

1. **Alpine Linux minirootfs** (v3.20.0 for x86_64):
   ```
   https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-minirootfs-3.20.0-x86_64.tar.gz
   ```

2. **Horizon Server Binaries**:
   - Source: `/home/dio/Documents/horizon-linux-x86_64/`
   - Verify: `./horizon-server --help` shows all commands

3. **Java 25 Runtime** (for Alpine chroot):
   - Package: `openjdk25-jdk` (available in Alpine repos)
   - Alternative: GraalVM CE 25.x

---

## Phase 4: ISO Build Steps

### Step 1: Create Working Directory Structure
```bash
cd /home/dio/bootable-minecraft-server
mkdir -p iso/rootfs/{opt,var,etc,usr/local/bin}
mkdir -p iso/rootfs/opt/minecraft/{jars,mods}
mkdir -p iso/rootfs/var/{lib,log}/minecraft
mkdir -p iso/rootfs/etc/minecraft
```

### Step 2: Bootstrap Alpine Root Filesystem
```bash
cd iso/rootfs
# Download and extract Alpine minirootfs
wget https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-minirootfs-3.20.0-x86_64.tar.gz
tar xzf alpine-minirootfs-3.20.0-x86_64.tar.gz --strip=1

# Create required directories
mkdir -p /opt/minecraft/jars
mkdir -p /opt/minecraft/mods
mkdir -p /var/lib/minecraft/{world,backups}
mkdir -p /var/log/minecraft/logs
mkdir -p /etc/minecraft
```

### Step 3: Install Packages in Chroot
```bash
# Mount necessary filesystems
mount -t proc /proc /proc
mount -t sysfs /sys /sys
mount -o bind /dev /dev

# Update package index
apk update

# Install runtime packages
apk add openjdk25-jdk python3 curl logrotate sudo

# Install OpenRC for service management
apk add openrc

# Unmount
umount /dev /sys /proc
```

### Step 4: Copy Horizon & Minecraft Files
```bash
cd /home/dio/bootable-minecraft-server

# Copy Horizon binaries
cp /home/dio/Documents/horizon-linux-x86_64/horizon-server \
   /home/dio/Documents/horizon-linux-x86_64/horizon-ctl \
   /home/dio/Documents/horizon-linux-x86_64/horizon-prepare \
   iso/rootfs/opt/minecraft/

# Copy JAR files
mkdir -p iso/rootfs/opt/minecraft/jars
cp /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/minecraft/26.3/jars/*.jar \
   iso/rootfs/opt/minecraft/jars/

# Copy prepared game files
cp -r /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/horizon-client/26.3/*.json \
   iso/rootfs/opt/minecraft/

# Copy assets directory
cp -r /home/dio/.local/share/horizon-launcher/versions/native-fdc87ae-99497332ec31/.local/horizon-client/26.3/assets \
   iso/rootfs/opt/minecraft/
```

### Step 5: Create OpenRC Init Scripts

Create `iso/rootfs/etc/init.d/minecraft-server`:
```bash
#!/sbin/openrc-run
# Horizon Minecraft Server

command="/opt/minecraft/horizon-ctl"
command_args="start"
command_user="minecraft:minecraft"
pidfile="/var/run/minecraft-server.pid"
output_log="/var/log/minecraft/logs/server.log"
error_log="/var/log/minecraft/logs/server.log"
start-stop-daemon_wrapper="/usr/bin/daemonize"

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
        su -s /bin/sh -c "/opt/minecraft/horizon-ctl init --eula --world HorizonWorld --port 25565 --whitelist --yes" minecraft
    fi
}
```

Make executable and configure:
```bash
chmod +x iso/rootfs/etc/init.d/minecraft-server
# Add to default runlevel (in chroot):
# rc-update add minecraft-server default
```

### Step 6: Create Minecraft User
```bash
# Add to ISO rootfs
groupadd -r minecraft
useradd -r -g minecraft -d /var/lib/minecraft -s /bin/sh minecraft
```

### Step 7: Set Permissions
```bash
chown -R minecraft:minecraft /var/lib/minecraft
chown -R minecraft:minecraft /var/log/minecraft
chown -R minecraft:minecraft /opt/minecraft
chmod +x /opt/minecraft/horizon-*
```

### Step 8: Create Server Configuration
Create `iso/rootfs/etc/minecraft/server.toml`:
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

### Step 9: Create Boot Scripts

Create `iso/rootfs/usr/local/bin/start-server.sh`:
```bash
#!/bin/bash
set -e

MINECRAFT_DIR="/var/lib/minecraft"
HORIZON_CTL="/opt/minecraft/horizon-ctl"

cd "$MINECRAFT_DIR"

if [ ! -f "world/server.toml" ]; then
    echo "Initializing server..."
    "$HORIZON_CTL" init --eula --world "HorizonWorld" --port 25565 --whitelist --yes
fi

echo "Starting Horizon Minecraft Server..."
exec "$HORIZON_CTL" start
```

Create `iso/rootfs/usr/local/bin/stop-server.sh`:
```bash
#!/bin/bash
/opt/minecraft/horizon-ctl stop
```

Create `iso/rootfs/usr/local/bin/mount-persistence.sh`:
```bash
#!/bin/bash
MOUNT_POINT="/mnt/persistence"

# Check for persistence partition/image
if [ -b "/dev/mmcblk0p2" ]; then
    mkdir -p "$MOUNT_POINT"
    mount "/dev/mmcblk0p2" "$MOUNT_POINT" 2>/dev/null && {
        echo "Mounted persistence from /dev/mmcblk0p2"
        mount --bind "$MOUNT_POINT/var/lib/minecraft" /var/lib/minecraft 2>/dev/null || true
        exit 0
    }
elif [ -b "/dev/sda2" ]; then
    mkdir -p "$MOUNT_POINT"
    mount "/dev/sda2" "$MOUNT_POINT" 2>/dev/null && {
        echo "Mounted persistence from /dev/sda2"
        mount --bind "$MOUNT_POINT/var/lib/minecraft" /var/lib/minecraft 2>/dev/null || true
        exit 0
    }
fi

echo "No persistence partition found"
```

```bash
chmod +x iso/rootfs/usr/local/bin/*.sh
```

### Step 10: Configure First Boot

Create `iso/rootfs/etc/init.d/rc-local` or use `/etc/profile.d/` for auto-start:
```bash
#!/bin/bash
# Auto-start Minecraft server on first boot
# /etc/init.d/minecraft-server already handles this via start_pre
```

### Step 11: Build the ISO

Using `xorriso` or `mkisofs`:
```bash
cd /home/dio/bootable-minecraft-server/iso

# Create ISO with boot configuration
xorriso -as mkisofs \
  -o minecraft-server.iso \
  -b isolinux/isolinux.bin \
  -no-emul-boot \
  -boot-load-size 4 \
  -boot-info-table \
  -c isolinux/boot.cat \
  -isohybrid-mbr /usr/lib/ISOLINUX/ISOLINUX.BIN \
  rootfs/
```

**Note:** For Alpine live USB, we can use `archiso` or create a custom ISO with proper boot files. Alternative: use Alpine's prebuilt ISO and add our customizations via overlay.

---

## Phase 5: Persistence Setup

### 5.1 Create Persistence Image
```bash
cd /home/dio/bootable-minecraft-server
dd if=/dev/zero of=persistence.img bs=1M count=2048
mkfs.ext4 persistence.img
```

### 5.2 Ventoy USB Layout
```
Ventoy USB Drive:
├── Partition 1: Ventoy EFI Boot (FAT32) - auto-managed by Ventoy
├── Partition 2 (Optional): Data partition (ext4) for extra storage
└── Files:
    ├── minecraft-server.iso (main ISO)
    └── persistence.img (optional overlay)
```

---

## Phase 6: Testing & Verification

### 6.1 QEMU Test Command
```bash
qemu-system-x86_64 \
  -m 2G \
  -cdrom minecraft-server.iso \
  -boot d \
  -netdev user,id=net0,hostfwd=tcp::25565-:25565 \
  -device virtio-net-pci,netdev=net0
```

### 6.2 On First Boot
```bash
# Check if server is running
/opt/minecraft/horizon-ctl status

# View logs
/opt/minecraft/horizon-ctl logs -f

# Add operators
/opt/minecraft/horizon-ctl op YourName

# Get web panel link
/opt/minecraft/horizon-ctl panel
```

---

## Phase 7: Known Issues & Mitigations

| Issue | Impact | Mitigation |
|-------|--------|------------|
| GPU drivers vary | None (server mode) | Use Mesa software rendering fallback |
| Java 25 Alpine packages | May need testing | Fallback to GraalVM CE |
| Bedrock support | Requires Geyser | Include Geyser setup script |
| Memory constraints | Server stability | Auto-tune JVM based on RAM |
| Port conflicts | Connection issues | Configurable port in server.toml |

---

## Phase 8: Build Status Checklist

### Prerequisites ✅
- [ ] Alpine Linux minirootfs downloaded
- [ ] Horizon server binaries available
- [ ] Minecraft JAR files available
- [ ] Prepared game files available

### Build Steps
- [ ] Create working directory structure
- [ ] Bootstrap Alpine rootfs
- [ ] Install packages in chroot
- [ ] Copy Horizon & Minecraft files
- [ ] Create OpenRC init scripts
- [ ] Create Minecraft user
- [ ] Set permissions
- [ ] Create server configuration
- [ ] Create boot scripts
- [ ] Build ISO

### Testing
- [ ] QEMU test
- [ ] Ventoy USB test
- [ ] Cross-play verification

---

## File Sizes Estimate

| Component | Size |
|-----------|------|
| Alpine ISO (squashfs) | ~100 MB |
| Horizon binaries | ~55 MB |
| Minecraft JARs | ~69 MB |
| Prepared files | ~200 MB |
| **Total (compressed)** | ~350 MB |

---

## Next Steps After Boot

On first boot:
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

## References

- Horizon Project: https://github.com/ludovic111/horizon
- Horizon Website: https://playhorizon.dev
- GeyserMC: https://github.com/GeyserMC/Geyser
- Alpine Linux: https://alpinelinux.org
- Ventoy: https://www.ventoy.net
