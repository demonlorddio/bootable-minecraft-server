# Bootable Horizon Minecraft Server - Final Build Plan

> **Historical note:** This plan is out of date. See [README.md](README.md) for current facts.

## What Has Been Done

### Research Completed
1. ✅ Analyzed Horizon Minecraft server architecture
2. ✅ Identified glibc vs musl libc compatibility issues (Horizon needs glibc)
3. ✅ Validated Horizon's TOML config schema
4. ✅ Tested horizon-prepare for resource generation
5. ✅ Verified Horizon server runs correctly

### Infrastructure Created
1. ✅ Fixed `scripts/sync-binaries.sh` - counter syntax bug fixed
2. ✅ Created `scripts/build-debian-base.sh` - complete rebuild with fixes
3. ✅ Created `scripts/create-bootable-iso.sh` - simplified ISO creation
4. ✅ Created `scripts/test-vm.sh` - QEMU test script
5. ✅ Created `BUILD_INSTRUCTIONS.md` - comprehensive build documentation

### Assets Prepared
1. ✅ `build-assets/binaries/` - Horizon binaries (4 files)
2. ✅ `build-assets/resources/` - Minecraft game resources (314MB with manifest)
3. ✅ `build-assets/jars/` - Minecraft JAR files
4. ✅ `iso/rootfs/opt/minecraft/` - Binaries and resources ready
5. ✅ `iso/rootfs/var/lib/minecraft/server.toml` - Valid config
6. ✅ `iso/rootfs/var/lib/minecraft/eula.txt` - EULA accepted
7. ✅ `iso/rootfs/opt/minecraft/defaults/` - Seed config for first boot

### Critical Bugs Fixed
1. ✅ Firmware packages: `firmware-iwlwifi firmware-realtek firmware-atheros firmware-brcm80211 firmware-misc-nonfree`
2. ✅ mkdir -p live/ before kernel copy
3. ✅ Firstboot script no longer calls init on existing config
4. ✅ Service ordering: After=minecraft-firstboot.service
5. ✅ ISO creation: Simple grub-mkrescue without invalid flags
6. ✅ Console serial output: Added console=ttyS0 to kernel params
7. ✅ Removed invalid /etc/minecraft/server.toml (wrong format)

## What Remains

### Build Steps (requires sudo)
```bash
# 1. Install build tools
sudo pacman -S --needed debootstrap grub xorriso squashfs-tools fakeroot rsync qemu-full

# 2. Build Debian rootfs (5-10 minutes)
sudo ./scripts/build-debian-base.sh

# 3. Create ISO
sudo ./scripts/create-bootable-iso.sh

# 4. Test in QEMU
./scripts/test-vm.sh
```

### What the ISO Will Contain
- Debian 12 bookworm minimal system
- Linux kernel 5.x+
- Horizon Minecraft server (native Rust binary)
- Web panel on 127.0.0.1:8130
- Playit.gg tunnel agent (for external access)
- NetworkManager for Wi-Fi
- SSH server
- Systemd services for auto-start

### Network Configuration
- **Minecraft Port:** 25565
- **Web Panel:** 127.0.0.1:8130 (localhost only)
- **Default Mode:** offline_mode = false (cracked players allowed)
- **Whitelisting:** Enabled by default

### Global Address (playit.gg)
The ISO includes playit.gg agent for global access:
1. First boot, run: `playit setup`
2. Get your tunnel address
3. Share with players (they connect to playit address:25565)

### Wi-Fi Support
The ISO includes:
- NetworkManager
- wpa_supplicant
- Common firmware packages

Connect via:
```bash
nmcli dev wifi connect "SSID" password "PASSWORD"
```

## Next Steps for User

1. **Run the build** on your CachyOS machine (requires sudo)
2. **Test in QEMU** to verify boot and server operation
3. **Copy ISO to Ventoy USB**
4. **Boot and play!**

## Troubleshooting Notes

### KVM Not Available
QEMU will fall back to software emulation if KVM is not present. Performance will be slower but functionality is preserved.

### Persistence Not Mounting
If the persistence.img is not present or unlabeled, the server will run on tmpfs and lose data on reboot. Create with:
```bash
dd if=/dev/zero of=persistence.img bs=1M count=4096
mkfs.ext4 -L MC_DATA persistence.img
```

### Can't Join Server
1. Verify port 25565 is listening: `netstat -tlnp | grep 25565`
2. Check whitelist: `horizon-server cmd "whitelist list"`
3. Add player: `horizon-server cmd "whitelist add PlayerName"`
4. Set online_mode if needed: Edit server.toml `online_mode = true`
