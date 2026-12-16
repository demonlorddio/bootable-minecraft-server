# Ready to Build - Bootable Horizon Minecraft Server

> **Historical note:** This checklist is out of date. See [README.md](README.md) for current steps.

## Summary of Work Completed

### ✅ All Code Fixes Applied
All scripts have been fixed and validated:

1. **build-debian-base.sh** - Fixed:
   - Firmware packages corrected to valid Debian package names
   - `mkdir -p live` before kernel copy
   - Firstboot script removed init call (server creates world itself)
   - Service ordering with `Wants=minecraft-firstboot.service`
   - playit.gg agent installation
   - Proper permissions and ownership
   - DEBIAN_FRONTEND=noninteractive for apt

2. **create-bootable-iso.sh** - Fixed:
   - Valid grub-mkrescue command with `-R -J` flags
   - Correct kernel paths
   - Console=ttyS0 for serial output

3. **test-vm.sh** - Fixed:
   - KVM detection
   - Port forwarding for 25565 only
   - Serial console output

4. **sync-binaries.sh** - Fixed:
   - Counter syntax `((COPIED++))` → `COPIED=$((COPIED+1))`

### ✅ Assets Verified
- **build-assets/binaries/** - 4 Horizon binaries (77MB total)
- **build-assets/resources/** - 314MB with valid horizon-resources.json
- **build-assets/jars/** - Minecraft JARs
- **iso/rootfs/** - Working rootfs with correct config

### ✅ Configuration Validated
- server.toml uses correct TOML format with sections [server], [world], [engine], etc.
- resources = "/opt/minecraft/resources"
- online_mode = false (cracked players allowed)
- whitelist = true
- Panel on 127.0.0.1:8130

### ✅ Stale Files Removed
- build-alpine-iso.sh (deleted - broken Alpine approach)
- build-all.sh (deleted - redundant)
- build-assets/opt/minecraft/defaults/server.toml (replaced by generated config)
- scripts/*.bak (cleaned up)

## What You Need to Do

### On Your CachyOS Machine:

```bash
cd /home/dio/bootable-minecraft-server

# 1. Install build tools
sudo cachyos-rate-mirrors  # Optional: faster downloads
sudo pacman -S --needed debootstrap grub xorriso squashfs-tools fakeroot rsync mtools qemu-system-x86_64 debian-archive-keyring
sudo pacman -Scc  # Optional: clear package cache

# 2. Run the build
sudo ./scripts/build-debian-base.sh

# 3. Create ISO
sudo ./scripts/create-bootable-iso.sh

# 4. Test in QEMU
./scripts/test-vm.sh
```

### Expected Output from QEMU

You should see something like:
```
...
[    5.2xx] horizon-server: Starting Horizon Minecraft Server
[    5.8xx] horizon-server: Done (X.XXXs), world HorizonWorld loaded
[    5.8xx] horizon-server: listening on 0.0.0.0:25565
[    5.8xx] status: TPS 20.0, 0.x ms average, 0 of 20 players
```

If you see this log, the build is successful!

## Files in This Package

```
bootable-minecraft-server/
├── BUILD_INSTRUCTIONS.md          # Detailed build guide
├── REBUILD_GUIDE.md               # Updated with correct commands
├── FINAL_PLAN.md                    # Original plan summary
├── READY_TO_BUILD.md               # THIS FILE
├── boot-assets/
│   ├── binaries/                   # Horizon binaries
│   ├── jars/                       # Minecraft JARs
│   └── resources/                  # Prepared game resources (314MB)
├── iso/
│   ├── rootfs/                     # Working rootfs (preserved)
│   ├── rootfs-debian/              # Build output (created by build script)
│   └── work/                       # ISO build working directory
├── scripts/
│   ├── build-debian-base.sh        # Build Debian rootfs with Horizon
│   ├── create-bootable-iso.sh      # Create bootable ISO
│   ├── test-vm.sh                  # Test in QEMU
│   ├── sync-binaries.sh            # Sync binaries from local install
│   ├── install-build-deps.sh       # Install build dependencies
│   ├── mount-persistence.sh        # Mount persistence image
│   ├── start-minecraft-server.sh   # Start server manually
│   └── stop-minecraft-server.sh    # Stop server
└── persistence.img                 # 4GB persistence image (label: MC_DATA)
```

## After Successful Build

### Testing Steps
1. QEMU boot test (built-in)
2. Local network join: `localhost:25565`
3. Ventoy USB test (when you have USB)

### Global Access
The ISO includes playit.gg agent. After boot:
```bash
playit
# Follow prompts to register with playit.gg
# Get your public tunnel address
```

### Whitelist Management
```bash
# Add player
horizon-server cmd "whitelist add PlayerName" --dir /var/lib/minecraft

# Set as operator
horizon-server cmd "op PlayerName" --dir /var/lib/minecraft

# List players
horizon-server cmd "whitelist list" --dir /var/lib/minecraft
```

## Technical Notes

### Why Debian, Not Alpine?
Horizon uses glibc. Alpine uses musl. Debian works out of the box.

### Why playit.gg?
- Works behind any NAT
- No port forwarding needed
- Free tier sufficient for one server
- Easy setup with interactive prompts

### Why ISO + Persistence?
- Portable across different laptops (CPU/GPU/RAM vary)
- Persistence preserves world data
- Boot from Ventoy on any PC

### Safety Considerations
- `online_mode = false` - cracked players can join
- Web panel is localhost-only (secure)
- Firewall can block inbound 25565 after playit setup
