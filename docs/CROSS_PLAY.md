# Cross-Play Compatibility

> **Note:** This is an older note. Horizon is native Rust for Minecraft: Java Edition 26.3 and does not speak Bedrock directly. Bedrock needs a proxy such as Geyser, which is not tested with Horizon and belongs to the later multi-engine plan in [HOSTING_PLAN.md](HOSTING_PLAN.md).

## Overview

The Horizon server uses standard Minecraft Java Edition protocol 26.3, which enables cross-play with various Minecraft platforms.

## Protocol Version

**Horizon Server Version**: Java Edition 26.3
**Port**: 25565 (default)
**Protocol**: Standard Minecraft protocol (not Bedrock)

## Java Edition Compatibility

### Standard Minecraft Players

Players using the official Minecraft launcher can join if:

1. **Using compatible version**: Minecraft 1.20.1 or later (protocol 26.3)
2. **Account type**:
   - Online mode: Microsoft account required (recommended)
   - Offline mode: Any username allowed (set `online_mode = false` in server.toml)
3. **Whitelisted**: Player must be on the whitelist or whitelist disabled

### Horizon Client Players

Players using the Horizon launcher have full compatibility and can use:
- Special Horizon client features
- Custom Horizon content
- Same world and gameplay

## Bedrock Edition Compatibility

Standard Horizon server does NOT support Bedrock clients directly (different protocol).

### Enabling Bedrock Cross-Play

To allow Bedrock players (phones, consoles, Windows 10/11):

1. **Install Geyser Standalone**:
   ```bash
   # Geyser allows Bedrock to connect to Java servers
   wget https://github.com/GeyserMC/Geyser/releases/latest/download/geyser-bundled.jar
   ```

2. **Configure Geyser** (`config.yml`):
   ```yaml
   remote:
     address: "127.0.0.1"
     port: 25565  # Horizon server port
   
   bedrock:
     address: "0.0.0.0"
     port: 19132  # Bedrock port
   ```

3. **Start Geyser**:
   ```bash
   java -jar geyser-bundled.jar
   ```

4. **Players connect to**:
   - Java: Direct connection to your server (port 25565)
   - Bedrock: Geyser proxy (port 19132)

### Floodgate for Bedrock Auth

For Bedrock players without Java licenses:
```bash
# Install Floodgate plugin
wget https://auth.floodgate.io/floodgate-all.jar
```

## Connection Examples

### Java Edition (Standard)

```
Direct Connect: your-server-ip:25565
```

### Horizon Client

1. Open Horizon Launcher
2. Add Server in Multiplayer menu
3. Enter: `your-server-ip:25565`
4. Connect

### Bedrock Edition (with Geyser)

```
Add Server:
- Name: Your Server
- IP: your-server-ip
- Port: 19132
```

## Cross-Play Considerations

| Feature | Java Edition | Horizon Client | Bedrock (Geyser) |
|---------|--------------|----------------|------------------|
| Chat | ✅ | ✅ | ✅ (translated) |
| Items | ✅ | ✅ | ✅ |
| Blocks | ✅ | ✅ | ✅ |
| Entities | ✅ | ✅ | ✅ (some limitations) |
| Redstone | ✅ | ✅ | ⚠️ Limited |
| Command Blocks | ✅ | ✅ | ⚠️ Limited |
| Resource Packs | ✅ | ✅ | ⚠️ Auto-applied |

## Whitelisting

Use horizon-ctl to manage whitelist:

```bash
# Add player
sudo /opt/minecraft/horizon-ctl whitelist add PlayerName

# Remove player
sudo /opt/minecraft/horizon-ctl whitelist remove PlayerName

# List whitelisted players
sudo /opt/minecraft/horizon-ctl whitelist list

# Toggle whitelist
sudo /opt/minecraft/horizon-ctl whitelist on|off
```

## Online Mode vs Offline Mode

### Online Mode (Recommended)
- Requires valid Microsoft accounts
- Player skins displayed correctly
- Anti-cheat active
- Set `online_mode = true` in server.toml

### Offline Mode
- No account validation
- Guest/gamertag mode
- No skins (default Steve/Alex)
- Set `online_mode = false` in server.toml

## Troubleshooting Cross-Play

### Players Can't Connect

1. Check firewall:
   ```bash
   sudo ufw allow 25565/tcp
   # For Bedrock: sudo ufw allow 19132/udp
   ```

2. Verify server is running:
   ```bash
   sudo /opt/minecraft/horizon-ctl status
   ```

3. Check if port is listening:
   ```bash
   ss -tlnp | grep 25565
   ```

### Whitelist Issues

```bash
# Check current whitelist
sudo /opt/minecraft/horizon-ctl whitelist list

# Add with UUID (for offline mode)
sudo /opt/minecraft/horizon-ctl whitelist add playername
```

### Version Mismatch

Ensure all players use compatible versions:
- Horizon: 26.3 (matches server)
- Minecraft Java: 1.20.1+
- Bedrock: Latest (via Geyser)
