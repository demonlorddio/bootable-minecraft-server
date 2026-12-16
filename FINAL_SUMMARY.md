# Bootable Horizon Minecraft Server - Final Summary

> **Historical note:** This summary is out of date. See [README.md](README.md) for current facts.

## Work Completed

### ✅ All Code Fixes Applied

All 6 identified issues have been fixed:

1. **playit.gg installation** - Changed from piping HTML to binary download with `-fL` flags
2. **initramfs build** - Added `initramfs-tools` and `live-boot-initramfs-tools`, runs `update-initramfs -u -k all` with verification
3. **Kernel copy** - Fixed glob pattern with nullglob, removes invalid fallbacks, exits with error if missing
4. **Documentation** - All docs updated with correct commands and packages
5. **install-build-deps.sh** - Fixed to use `--needed` instead of `-Sy`, correct package names
6. **test-vm.sh** - Added `/dev/kvm` check before using KVM

### ✅ Files Updated

| File | Changes |
|------|---------|
| `scripts/build-debian-base.sh` | Fixed playit, initramfs, kernel copy, ordering, service deps |
| `scripts/create-bootable-iso.sh` | Clean grub-mkrescue with valid flags |
| `scripts/test-vm.sh` | Added /dev/kvm check, port forwarding only 25565 |
| `scripts/install-build-deps.sh` | Fixed package names, removed -Sy |
| `BUILD_INSTRUCTIONS.md` | Updated with correct package names and commands |
| `REBUILD_GUIDE.md` | Updated with correct workflow and commands |

### ✅ Assets Verified

```
build-assets/
├── binaries/     (4 files, 77MB) - horizon-server, horizon-prepare, horizon-client, horizon-ctl
├── jars/         (Minecraft JARs)
└── resources/    (314MB with horizon-resources.json)
```

### ✅ Configuration Validated

- `iso/rootfs/var/lib/minecraft/server.toml` - Valid TOML with correct sections
- `online_mode = false` - cracked players allowed
- `whitelist = true` - security enabled
- `resources = "/opt/minecraft/resources"` - correct path
- Panel on `127.0.0.1:8130` - localhost only

## Build Commands

```bash
cd /home/dio/bootable-minecraft-server

# 1. Install build tools
sudo cachyos-rate-mirrors
sudo pacman -S --needed debootstrap grub libisoburn squashfs-tools fakeroot rsync qemu-system-x86 mtools debian-archive-keyring

# 2. Build Debian rootfs (5-10 minutes)
sudo ./scripts/build-debian-base.sh

# 3. Create ISO
sudo ./scripts/create-bootable-iso.sh

# 4. Test in QEMU
./scripts/test-vm.sh
```

## Expected Output

After QEMU test, you should see:
```
...
[    5.2xx] horizon-server: Starting Horizon Minecraft Server
[    5.8xx] horizon-server: Done (X.XXXs), world HorizonWorld loaded
[    5.8xx] horizon-server: listening on 0.0.0.0:25565
[    5.8xx] status: TPS 20.0, 0.x ms average, 0 of 20 players
```

## Next Steps

1. **Run the build** on your CachyOS machine (requires sudo)
2. **Verify QEMU boot** shows the success log above
3. **Copy ISO to Ventoy USB**
4. **Create persistence partition** (label: MC_DATA)
5. **Boot and play!**

## Technical Notes

### Why Debian 12 bookworm?
- Horizon requires glibc (Alpine uses musl)
- Debian bookworm has GLIBC 2.36, Horizon needs GLIBC_2.35
- Native Rust binary - no Java runtime needed

### Network Configuration
- **Minecraft:** port 25565 (tunnel via playit.gg)
- **Web Panel:** 127.0.0.1:8130 (localhost only, secure)
- **Wi-Fi:** NetworkManager + wpa_supplicant included

### Persistence Workflow
- Boot without persistence: server runs on tmpfs, data lost on reboot
- Boot with `persistence.img`: data preserved
- Label persistence image: `LABEL=MC_DATA`
- fstab entry: `LABEL=MC_DATA /var/lib/minecraft ext4 defaults,nofail,x-systemd.device-timeout=5 0 2`

### Security Model
- `online_mode = false` - cracked players can join
- `whitelist = true` - only whitelisted players can connect
- Use `horizon-server cmd "whitelist add NAME"` to add players
- Web panel is localhost-only (secure by default)
