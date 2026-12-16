# Bootable Horizon Minecraft Server - Build Instructions

> **Historical note:** Parts of this document are out of date. See [README.md](README.md) for current build steps.

## Prerequisites

**Build Machine Requirements:**
- CachyOS (Arch-based) or any Arch-like distribution
- sudo access for package installation
- At least 4GB free disk space
- Internet connection (for package downloads)

## Step 1: Install Build Dependencies

```bash
cd /home/dio/bootable-minecraft-server
./scripts/install-build-deps.sh
```

Or manually:
```bash
# On CachyOS - first rate mirrors for faster downloads
sudo cachyos-rate-mirrors
sudo pacman -S --needed debootstrap grub libisoburn squashfs-tools fakeroot rsync qemu-system-x86 mtools debian-archive-keyring

# Optional: clear cached packages to save space
# sudo pacman -Scc
```

Note: `qemu-system-x86` is the package name. The command is `qemu-system-x86_64`.

## Step 2: Sync Horizon Binaries

The binaries must exist in `build-assets/binaries/`. If not present:

```bash
./scripts/sync-binaries.sh
```

Or manually:
```bash
mkdir -p build-assets/binaries
cp iso/rootfs/opt/minecraft/horizon-* build-assets/binaries/
chmod +x build-assets/binaries/*
```

## Step 3: Verify Resources

The resources must be properly prepared for Horizon:

```bash
ls build-assets/resources/horizon-resources.json  # Should exist
```

If missing, prepare them:
```bash
# Run horizon-prepare with your server.jar
horizon-prepare --prepare --server-jar build-assets/jars/server.jar --root /tmp/mc-prep
cp -r /tmp/mc-prep/.local/horizon-client/26.3/* build-assets/resources/
```

## Step 4: Build Debian RootFS

```bash
sudo ./scripts/build-debian-base.sh
```

This creates `/home/dio/bootable-minecraft-server/iso/rootfs-debian/` containing:
- Debian 12 bookworm minimal system
- Linux kernel
- Horizon Minecraft server (native Rust binary)
- Web panel on 127.0.0.1:8130
- Playit.gg tunnel agent
- NetworkManager for Wi-Fi
- SSH server
- Systemd services for auto-start

## Step 5: Create ISO

```bash
sudo ./scripts/create-bootable-iso.sh
```

This creates `bootable-minecraft-server.iso` (~800MB).

## Step 6: Test in QEMU

```bash
./scripts/test-vm.sh
```

Or manually:
```bash
qemu-system-x86_64 \
    -m 2G \
    -enable-kvm -cpu host \
    -netdev user,id=net0,hostfwd=tcp::25565-:25565 \
    -device virtio-net-pci,netdev=net0 \
    -serial mon:stdio \
    -cdrom bootable-minecraft-server.iso \
    -boot d \
    -display none \
    -vga none
```

## Step 7: Boot on Ventoy

1. Copy `bootable-minecraft-server.iso` to your Ventoy USB
2. Select the ISO from Ventoy menu
3. Choose "Boot Horizon Minecraft Server"

## Expected Boot Log

On successful boot, you should see:
```
...
[    5.2xx] horizon-server: Starting Horizon Minecraft Server
[    5.8xx] horizon-server: Done (X.XXXs), world HorizonWorld loaded
[    5.8xx] horizon-server: listening on 0.0.0.0:25565
[    5.8xx] status: TPS 20.0, 0.x ms average, 0 of 20 players
```

## Connecting to the Server

- **Minecraft Port:** 25565 (forwarded from QEMU or direct when booted)
- **Web Panel:** 127.0.0.1:8130 (localhost only)
- **Default Mode:** offline_mode = false (cracked players allowed)
- **Whitelisting:** Enabled by default - use `horizon-server cmd "whitelist add PlayerName"`

## Features

- **Bootable Debian 12** with live-boot and systemd
- **Horizon Minecraft server** (native Rust, no Java needed)
- **Web panel** on 127.0.0.1:8130
- **playit.gg integration** for global address (tunnels port 25565)
- **Wi-Fi ready** with NetworkManager
- **Persistence support** via MC_DATA labeled partition
- **Cracked players enabled** (online_mode = false) with whitelist

## Management Commands

```bash
# Add player to whitelist
horizon-server cmd "whitelist add PlayerName" --dir /var/lib/minecraft

# Set player as operator
horizon-server cmd "op PlayerName" --dir /var/lib/minecraft

# Backup server
horizon-server backup create --dir /var/lib/minecraft

# View logs
journalctl -u minecraft-server -f
```

## Global Access (playit.gg)

The ISO includes the playit.gg agent. After boot:

1. Run `/usr/local/bin/playit` (or just `playit`)
2. Follow the interactive setup:
   - Create account at playit.gg
   - Copy the "secret" from your dashboard
   - Paste it into the playit prompt
3. It will give you a public address to connect to

## Wi-Fi Connection

After boot, connect to Wi-Fi:
```bash
nmcli dev wifi connect "SSID" password "PASSWORD"
```

Or use the web panel at http://127.0.0.1:8130

## Troubleshooting Notes

### KVM Not Available
QEMU will fall back to software emulation if KVM is not present or `/dev/kvm` is not accessible. Performance will be slower but functionality is preserved.

### Persistence Not Mounting
If the persistence.img is not present or unlabeled, the server will run on tmpfs and lose data on reboot. Create with:
```bash
dd if=/dev/zero of=persistence.img bs=1M count=4096
mkfs.ext4 -L MC_DATA persistence.img
```

### Can't Join Server
1. Verify port 25565 is listening: `ss -tlnp | grep 25565`
2. Check whitelist: `horizon-server cmd "whitelist list" --dir /var/lib/minecraft`
3. Add player: `horizon-server cmd "whitelist add PlayerName" --dir /var/lib/minecraft`
4. Set online_mode if needed: Edit server.toml `online_mode = true`
