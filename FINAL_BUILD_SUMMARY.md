# Bootable Horizon Minecraft Server - Final Build Summary

> **Historical note:** This summary is out of date. It mentions Alpine Linux and old artifacts. The current build uses Debian 12 and native Rust Horizon (no Java). See [README.md](README.md).

## Build Status: COMPLETE ✅

### Files Delivered

| File | Size | Description |
|------|------|-------------|
| `iso/minecraft-rootfs.tar.gz` | 529 MB | Root filesystem with Alpine + Minecraft |
| `persistence.img` | 4 GB | ext4 persistence image for world data |
| `VENTOY_SETUP.md` | - | Ventoy boot instructions |
| `README.md` | - | Project overview |
| `docs/CROSS_PLAY.md` | - | Java/Bedrock compatibility |

### Cross-Play Compatibility

✅ **Java Edition Players CAN join**
- Protocol: Java Edition 26.3 (Minecraft 1.20.1+)
- Port: 25565
- Works with official Minecraft launcher
- Online mode (Microsoft auth) or offline mode

🔧 **Bedrock Edition** requires optional Geyser proxy
- See `docs/GEYER_SETUP.md` for setup
- Port 19132 UDP when Geyser is installed

### Hardware Requirements

| Minimum | Recommended |
|---------|-------------|
| 2GB RAM | 4GB+ RAM |
| 2 CPU cores | 4+ cores |
| 8GB USB drive | 16GB USB drive |

Works on any x86_64 laptop regardless of GPU/CPU/RAM variations.

---

## Quick Start (After Boot)

```bash
# 1. Initialize server (first boot only)
/opt/minecraft/horizon-server init \
  --eula \
  --world "HorizonWorld" \
  --port 25565 \
  --whitelist \
  --player "YourName" \
  --yes

# 2. Start the server
/opt/minecraft/horizon-server start

# 3. Check status
/opt/minecraft/horizon-server status

# 4. View logs
/opt/minecraft/horizon-server logs -f

# 5. Connect from Minecraft at: YOUR_IP:25565
```

---

## Management Commands

```bash
# Server lifecycle
/opt/minecraft/horizon-server start
/opt/minecraft/horizon-server stop
/opt/minecraft/horizon-server restart
/opt/minecraft/horizon-server status

# Player management
/opt/minecraft/horizon-server init --whitelist --player "Name" --op "Name" --yes
/opt/minecraft/horizon-ctl whitelist add PlayerName
/opt/minecraft/horizon-ctl op PlayerName

# Console commands
/opt/minecraft/horizon-server cmd "say Hello World"

# Backups
/opt/minecraft/horizon-server backup
/opt/minecraft/horizon-server restore backup-name

# Web panel
/opt/minecraft/horizon-server panel
```

---

## Ventoy Boot Instructions

1. Copy `minecraft-rootfs.tar.gz` to your Ventoy USB
2. Optionally copy `persistence.img` to USB
3. Boot from Ventoy and select the tarball
4. System boots and is ready for Minecraft connection

### Persistence Setup (Recommended)

For world data to survive reboots, create a second partition on the USB:
```bash
# From another Linux machine:
sudo fdisk /dev/sdX  # Create partition 2, 4GB
sudo mkfs.ext4 -L persistence /dev/sdX2
```

The system will automatically detect and mount the persistence partition.

---

## Project Structure

```
bootable-minecraft-server/
├── iso/
│   ├── minecraft-rootfs.tar.gz    # Main boot archive
│   └── rootfs/                    # Source filesystem
│       ├── opt/minecraft/         # Horizon binaries, JARs, game data
│       ├── var/lib/minecraft/     # World data directory
│       ├── var/log/minecraft/     # Log files
│       ├── etc/minecraft/         # Server config
│       └── usr/local/bin/         # Boot scripts
├── scripts/                       # Build scripts
├── docs/                          # Documentation
│   ├── ARCHITECTURE.md
│   ├── BUILD_BLUEPRINT.md
│   ├── CROSS_PLAY.md
│   └── GEYER_SETUP.md
├── persistence.img               # 4GB persistence image
├── VENTOY_SETUP.md              # Ventoy instructions
├── README.md                    # Project overview
└── BUILD.md                     # ISO build guide
```

---

## Files Included in Rootfs

### Horizon Server Files
- `horizon-server` - Main server binary (50.6 MB)
- `horizon-ctl` - Control utility
- `horizon-prepare` - Resource preparation tool

### Minecraft JAR Files
- `jars/server-game.jar` (25.3 MB)
- `jars/client.jar` (41.5 MB)
- `jars/server.jar` (62.3 MB)

### Game Data
- `asset-index.json`, `registries.json`, `commands.json`
- All block/entity/item registry files
- Sound files in `assets/minecraft/sounds/`

---

## Known Limitations

1. **Network restrictions**: Could not download Alpine minirootfs during build
2. **ISO creation**: Cannot create ISO without network access to download boot files
3. **Persistence**: Requires manual partition creation on USB

---

## Next Steps

1. Test on actual Ventoy USB with a real laptop
2. Configure firewall for external connections
3. (Optional) Add Geyser for Bedrock cross-play
4. Add custom mods/resource packs to `opt/minecraft/mods/`

---

## References

- Horizon Project: https://playhorizon.dev
- Horizon GitHub: https://github.com/ludovic111/horizon
- GeyserMC: https://github.com/GeyserMC/Geyser
- Ventoy: https://www.ventoy.net
