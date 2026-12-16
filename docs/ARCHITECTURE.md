# Bootable Horizon Minecraft Server - Architecture Blueprint

> **Historical note:** This document is out of date. It describes Alpine Linux and a Java 25 runtime. The current build uses Debian 12, and Horizon is native Rust with no Java. See [../README.md](../README.md).

## Executive Summary

This document presents a comprehensive blueprint for a **bootable Alpine Linux live USB** that can be used with **Ventoy** to host a **Horizon Rust-based Minecraft server**. The solution is designed to be portable across varying hardware configurations (different CPUs, GPUs, RAM) with persistent data storage and cross-play support.

---

## 1. Research Summary: Key Findings

### 1.1 Horizon Server Technical Stack
- **Engine**: Rust-based Minecraft server engine
- **Protocol**: Java Edition 26.3 (1.20.1+)
- **Native Binaries**: 
  - `horizon-server` (50.6 MB) - Main server binary
  - `horizon-ctl` (1.1 MB) - Control utility with whitelist, ops, logs, backup, status commands
  - `horizon-prepare` (1.9 MB) - Resource preparation tool
- **Dependencies**:
  - Java 25 runtime (OpenJDK 25 or GraalVM)
  - Pre-prepared game files from `horizon-client/26.3/` directory
  - `server-game.jar`, `client.jar`, and asset registry files

### 1.2 Cross-Play Analysis
| Platform | Connectivity | Notes |
|----------|-------------|-------|
| **Java Edition (Standard)** | Direct | Protocol 26.3, port 25565 |
| **Horizon Client** | Seamless | Full feature parity |
| **Bedrock Edition** | Requires Geyser | Uses Geyser standalone proxy |

### 1.3 Hardware Requirements
| Component | Minimum | Recommended |
|-----------|---------|-------------|
| RAM | 2GB | 4GB+ |
| CPU | 2 cores | 4+ cores |
| Storage | 8GB USB | 16GB+ USB |
| GPU | Any (server mode) | Any (rendering offloaded) |

### 1.4 Java 25 Availability
- **Alpine Linux**: OpenJDK 25 is available via `apk add openjdk25-jdk`
- **Alternative**: GraalVM CE 25.x for better performance
- **Verification**: `java -version` should show `25.x.x`

### 1.5 GeyserMC (Bedrock Cross-Play)
- **Standalone Proxy**: `geyser-bundled.jar`
- **Configuration**:
  ```yaml
  remote:
    address: "127.0.0.1"
    port: 25565
  bedrock:
    address: "0.0.0.0"
    port: 19132
  ```
- **Floodgate**: For Bedrock players without Java licenses

---

## 2. System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Ventoy USB Drive                              │
├─────────────────────────────────────────────────────────────────────┤
│  Partition 1: Ventoy EFI Boot (FAT32)                               │
│  Partition 2: Alpine Live System (SquashFS)                        │
│  Partition 3: Persistence Overlay (ext4/overlayfs)                   │
└─────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      Alpine Linux Live System                       │
├─────────────────────────────────────────────────────────────────────┤
│  /opt/minecraft/                                                     │
│    ├─ horizon-server      (Rust Minecraft server binary)           │
│    ├─ horizon-ctl         (Control CLI)                             │
│    ├─ horizon-prepare     (Asset preparator)                        │
│    ├─ jars/                                                           │
│    │   ├─ server-game.jar                                             │
│    │   └─ client.jar                                                │
│    └─ mods/               (Resource packs, datapacks)               │
│                                                                      │
│  /var/lib/minecraft/                                               │
│    ├─ world/              (World data - persistent)                  │
│    ├─ backups/            (Backup archive)                           │
│    └─ server.toml         (Configuration)                           │
│                                                                      │
│  /var/log/minecraft/                                               │
│    └─ logs/               (Server logs)                             │
│                                                                      │
│  /etc/systemd/system/                                               │
│    └─ minecraft-server.service                                    │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 3. Boot Flow & Persistence

### 3.1 Boot Process
1. Ventoy menu → Select `alpine-minecraft-server.iso`
2. Alpine init scripts run
3. `mount-persistence.sh` detects and mounts persistence partition
4. `/etc/init.d/minecraft-server` starts via OpenRC
5. Server auto-starts if not running, or waits for manual command

### 3.2 Persistence Mechanism
```
overlayfs:
  ├── lower: SquashFS image (read-only ISO layer)
  ├── upper: ext4 partition on USB (writable changes)
  └── merged: /var/lib/minecraft, /opt/minecraft/logs
```

### 3.3 Hardware Adaptation
- **CPU**: Dynamically adjusts thread count via `--threads N` in server.toml
- **RAM**: JVM args tuned for low-memory (e.g., `-Xmx1024m -Xms512m`)
- **GPU**: No GPU acceleration needed for server mode

---

## 4. Performance Optimizations

### 4.1 JVM Tuning
```bash
# Recommended JVM flags in /opt/minecraft/jvm.args
-Xms512M
-Xmx1024M
-XX:+UseG1GC
-XX:MaxGCPauseMillis=100
-XX:+UnlockExperimentalVMOptions
-XX:+DisableExplicitGC
-XX:+AlwaysPreTouch
```

### 4.2 Horizon Server Config
```toml
# /etc/minecraft/server.toml
view_distance = 10           # Lower for less RAM
simulation_distance = 8      # Reduced simulation load
tick_rate = 20
max_tick_time = 60000
sync_chunkwrites = true      # Thread-safe chunk writes
```

### 4.3 System-Level Tuning
- Disable unnecessary services (Bluetooth, printing)
- Use `nohup` for server process
- CPU governor: `performance` mode for dedicated host

---

## 5. Network & Firewall

### 5.1 Required Ports
| Port | Protocol | Purpose |
|------|----------|---------|
| 25565 | TCP | Minecraft Java Edition |
| 19132 | UDP | Geyser Bedrock (optional) |
| 8130 | TCP | Web management panel |

### 5.2 Firewall Configuration
```bash
# Alpine with apk add unconfused-firewall
ufw allow 25565/tcp comment 'Minecraft'
ufw allow 19132/udp comment 'Geyser Bedrock'
ufw allow 8130/tcp comment 'Minecraft Panel'
```

---

## 6. Management Interfaces

### 6.1 CLI (horizon-ctl)
```bash
# Server lifecycle
/opt/minecraft/horizon-ctl start
/opt/minecraft/horizon-ctl stop
/opt/minecraft/horizon-ctl restart
/opt/minecraft/horizon-ctl status

# Player management
/opt/minecraft/horizon-ctl whitelist add PlayerName
/opt/minecraft/horizon-ctl op PlayerName
/opt/minecraft/horizon-ctl deop PlayerName

# Console access
/opt/minecraft/horizon-ctl cmd "say Hello World"

# Logs & debugging
/opt/minecraft/horizon-ctl logs -f
```

### 6.2 Web Panel
- URL: `http://<server-ip>:8130`
- Features: Player list, chat, server commands, world backups
- Authentication: One-time login link via `./horizon-server panel`

### 6.3 SystemD Service (for installed mode)
```ini
[Unit]
Description=Horizon Minecraft Server
After=network.target

[Service]
Type=simple
User=minecraft
Group=minecraft
WorkingDirectory=/var/lib/minecraft
ExecStart=/opt/minecraft/horizon-server run
ExecStop=/opt/minecraft/horizon-server stop
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
```

---

## 7. Backup & Recovery

### 7.1 Automated Backups
```bash
/opt/minecraft/horizon-ctl backup daily-$(date +%Y%m%d)
/opt/minecraft/horizon-ctl backups --json  # List backups
/opt/minecraft/horizon-ctl restore backup-2024-01-15
```

### 7.2 Persistence Image Creation
```bash
# Create 2GB persistent storage
dd if=/dev/zero of=persistence.img bs=1M count=2048
mkfs.ext4 persistence.img
```

---

## 8. Build Instructions (Summary)

### 8.1 Prerequisite Downloads
1. Alpine minirootfs ISO (`alpine-standard-3.20.0-x86_64.iso`)
2. Horizon binaries from `/home/dio/Documents/horizon-linux-x86_64/`
3. Java 25 runtime packages
4. Geyser standalone proxy (optional, for Bedrock)

### 8.2 ISO Creation Steps
1. Extract Alpine to working directory
2. Install packages: `openjdk25-jdk`, `python3`, `curl`, `sudo`
3. Copy Horizon binaries to `/opt/minecraft/`
4. Copy JAR files and prepared game files to `/opt/minecraft/jars/`
5. Configure systemd service / init scripts
6. Build ISO with `xorriso` or create Ventoy-compatible image

### 8.3 Ventoy Setup
1. Add Alpine ISO to Ventoy USB
2. Create second partition for persistence (`/dev/sda2`)
3. Include `persistence.img` for data survival

---

## 9. Known Limitations & Mitigations

| Issue | Impact | Mitigation |
|-------|--------|------------|
| GPU drivers vary | None (server mode) | Use Mesa software rendering fallback |
| Java 25 Alpine packages | May need testing | Fallback to GraalVM CE |
| Bedrock support | Requires Geyser | Include Geyser setup script |
| Memory constraints | Server stability | Auto-tune JVM based on RAM |
| Port conflicts | Connection issues | Configurable port in server.toml |

---

## 10. Deployment Checklist

- [ ] Download Alpine minirootfs ISO
- [ ] Create persistence partition (2GB+)
- [ ] Install Horizon server to `/opt/minecraft/`
- [ ] Copy JAR files from `~/.local/share/horizon-launcher/.../26.3/jars/`
- [ ] Configure `server.toml` with world settings
- [ ] Set up systemd service or init scripts
- [ ] Test initial boot and server start
- [ ] Configure firewall (ufw)
- [ ] Test with standard Minecraft Java client
- [ ] (Optional) Install and configure Geyser for Bedrock
