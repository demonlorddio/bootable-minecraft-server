# GeyserMC Setup for Bedrock Cross-Play

> **Note:** This is an older note and it is not tested. Horizon is native Rust for Minecraft: Java Edition 26.3, so Geyser needs a compatible protocol and Java. Bedrock support belongs to the later multi-engine plan in [HOSTING_PLAN.md](HOSTING_PLAN.md).

This document explains how to add Bedrock Edition (console/mobile) cross-play support using GeyserMC.

## Overview

GeyserMC is a proxy that allows Bedrock Edition players to connect to Java Edition servers. When combined with Floodgate, Bedrock players can join without owning Java Edition.

## Architecture

```
Bedrock Client → Geyser Proxy (Port 19132) → Horizon Server (Port 25565)
                    ↑
              (Runs alongside Horizon)
```

## Installation

### Step 1: Download Geyser Standalone

```bash
cd /opt/minecraft/geyser
wget https://ci.opencollab.dev//Geyser/Geyser/artifacts/always-latest.zip
unzip always-latest.zip
```

### Step 2: Configure Geyser

Create /opt/minecraft/geyser/config.yml:

```yaml
# Geyser Configuration
remote:
  address: "127.0.0.1"
  port: 25565

bedrock:
  address: "0.0.0.0"
  port: 19132
  # Public address for external connections
  # public-address: "your-server-ip"

auth-type: "online"  # or "offline" for cracked servers

floodgate:
  enabled: true
  # Requires Floodgate proxy component for Bedrock players without Java licenses
```

### Step 3: Get Floodgate (Optional - for Bedrock players without Java)

```bash
# Download Floodgate proxy
wget https://ci.opencollab.dev/Floodgate/Floodgate/artifacts/always-latest.zip
unzip always-latest.zip -d /opt/minecraft/geyser/plugins/
```

### Step 4: Create Geyser Service

Create /etc/init.d/geyser:

```bash
#!/sbin/openrc-run
# GeyserMC Proxy for Bedrock cross-play

command="/usr/bin/java"
command_args="-jar /opt/minecraft/geyser/geyser.jar"
command_user="minecraft:minecraft"
pidfile="/var/run/geyser.pid"
output_log="/var/log/minecraft/logs/geyser.log"
error_log="/var/log/minecraft/logs/geyser.log"

depend() {
    need net
    after minecraft-server
}
```

## Usage

### Starting Geyser

```bash
# Start Geyser proxy
/opt/minecraft/geyser/start.sh

# Or use OpenRC
rc-service geyser start
```

### Connecting from Bedrock

```
Add Server:
- Name: Your Server Name
- IP: your-server-ip
- Port: 19132
```

## Firewall Configuration

Ensure these ports are open:
- 25565/tcp - Java Edition
- 19132/udp - Bedrock Edition (Geyser)

```bash
# Using iptables
iptables -A INPUT -p tcp --dport 25565 -j ACCEPT
iptables -A INPUT -p udp --dport 19132 -j ACCEPT

# Or using ufw
ufw allow 25565/tcp comment 'Minecraft Java'
ufw allow 19132/udp comment 'Geyser Bedrock'
```

## Troubleshooting

### Geyser Won't Start

```bash
# Check if Java is installed
java -version

# Check Geyser config
cat /opt/minecraft/geyser/config.yml

# View logs
cat /var/log/minecraft/logs/geyser.log
```

### Bedrock Players Can't Connect

1. Verify Geyser is running: rc-service geyser status
2. Check port is listening: ss -uln | grep 19132
3. Verify firewall allows UDP 19132

### Authentication Issues

If using online mode, ensure:
- Both Horizon server and Geyser are in online mode
- Floodgate is properly installed for Bedrock players

## Performance Notes

- Geyser uses additional memory (recommended +512MB RAM)
- UDP port 19132 must be forwarded if behind NAT
- Consider separate instance if hosting many Bedrock players

## References

- GeyserMC: https://github.com/GeyserMC/Geyser
- Floodgate: https://github.com/GeyserMC/Floodgate
- Configuration Guide: https://wiki.geysermc.org/
