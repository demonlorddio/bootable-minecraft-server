# Cracked/TLauncher Player Support

## Overview

This guide explains how to configure your Horizon Minecraft server to allow 
cracked players (including TLauncher users) to join your server.

---

## Configuration Already Done ✅

Your server is **already configured** for cracked players:

### server.toml (at `/var/lib/minecraft/server.toml` on the `MC_DATA` disk):
```toml
[server]
port = 25565
bind = ""
online_mode = false
whitelist = false
```

The ISO seed file is `iso/rootfs/var/lib/minecraft/server.toml`.

### What `online_mode = false` Does:

1. **Disables Microsoft Account validation**
   - Players don't need valid Mojang/Microsoft accounts
   - TLauncher and other cracked launchers work

2. **Allows any username**
   - Players can use any display name
   - No account migration required

3. **Enables offline mode**
   - Server operates in offline/LAN mode
   - Player skins default to Steve/Alex (no custom skins)
   - No UUID-based validation

---

## How Cracked Players Connect

### For TLauncher Users:

1. **Open TLauncher**
2. **Go to Multiplayer**
3. **Click "Direct Connect"** (or "Add Server")
4. **Enter**: `your-server-ip:25565`
5. **Connect**

### Username Tips:

- **Any name works**: "Player1", "TLauncherUser", "Steve", etc.
- **Avoid special characters**: Use alphanumeric names for best compatibility
- **Name length**: 1-16 characters

---

## Server Commands for Cracked Players

### Add to Whitelist (Recommended):

```bash
# Add a cracked player to whitelist
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add TLauncherUser

# List whitelisted players
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist list

# Remove from whitelist
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist remove TLauncherUser
```

### Make Operator:

```bash
# Give operator privileges
/opt/minecraft/horizon-server --dir /var/lib/minecraft op TLauncherUser

# Remove operator
/opt/minecraft/horizon-server --dir /var/lib/minecraft deop TLauncherUser
```

`horizon-ctl` is for the Horizon game client, not for server admin. Use
`horizon-server` or the server console for admin commands.

---

## Important Limitations

### ✅ What Works:
- Server startup and running
- World generation and gameplay
- Chat messaging
- Block placement/breaking
- Item crafting
- Command blocks (if enabled)
- Whitelist management
- Server backups

### ⚠️ What's Limited:
- **Player skins**: Default to Steve/Alex (no custom skins)
- **Cape systems**: Not supported
- **UUID-based plugins**: May not work
- **Microsoft authentication**: Disabled
- **Realms integration**: Not available

### 🔧 If You Need Skins Later:
Consider using **BungeeCord + Velocity** with **skin caching**, or 
upgrade to **online_mode = true** with Microsoft account authentication.

---

## Comparison: online_mode=true vs false

| Feature | online_mode=true | online_mode=false |
|---------|-----------------|-------------------|
| Microsoft account required | ✅ Yes | ❌ No |
| TLauncher compatible | ❌ No | ✅ Yes |
| Custom player skins | ✅ Yes | ❌ Default Steve/Alex |
| Username validation | ✅ Mojang API | ❌ Local only |
| Security level | Higher | Lower |
| Recommended for | Public servers | LAN/casual/private |

---

## Best Practices for Cracked Servers

### 1. **Use Whitelist** (Recommended)
```bash
# Only allow specific players
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add Friend1
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add Friend2

# Disable whitelist when done
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist off
```

### 2. **Set Player Limits**
```toml
# In server.toml
max_players = 10  # Limit to prevent abuse
```

### 3. **Enable Logging**
```bash
/opt/minecraft/horizon-server logs -f
# Or view last 100 lines
/opt/minecraft/horizon-server logs -n 100
```

### 4. **Regular Backups**
```bash
# Create backup
/opt/minecraft/horizon-server backup

# List backups
/opt/minecraft/horizon-server backups

# Restore from backup  
/opt/minecraft/horizon-server restore backup-name
```

### 5. **Restart Periodically**
- Restart server every 24-48 hours for stability
- Use: `/opt/minecraft/horizon-server restart`

---

## Player Connection Troubleshooting

### Common Issues & Fixes:

| Problem | Solution |
|---------|----------|
| "Invalid session server" | online_mode=false is set ✅ |
| "Connecting..." then disconnect | Check firewall/port 25565 |
| "Connection timed out" | Router port forwarding needed |
| "Unable to connect to world" | Verify server is running |
| "Kicked: Failed to verify profile" | online_mode=false should fix |
| "Wrong login" | Use any username, no auth needed |

### Name Format for TLauncher:

```
Recommended: Just use a simple name like "Player123"
Avoid: Special characters, emojis, or very long names
```

---

## If You Later Want Skins & Full Authentication

### To Enable online_mode=true:

1. **Get Microsoft accounts** for all players
2. **Change server.toml**:
   ```toml
   online_mode = true  # Was: false
   ```
3. **Restart server**:
   ```bash
   /opt/minecraft/horizon-server restart
   ```
4. **Players need Microsoft accounts** to join

### Alternative: Use a Proxy
- **BungeeCord + Floodgate** can bridge cracked/Java players
- More complex but maintains skin support
- See: https://github.com/GeyserMC/Floodgate

---

## Final Checklist

- [x] **online_mode = false** in server.toml ✅
- [ ] Port 25565 forwarded on router (for external access)
- [ ] Firewall allows TCP 25565
- [ ] Server local IP noted
- [ ] Whitelist configured (optional but recommended)
- [ ] Players have TLauncher or cracked launcher
- [ ] Players connect to: `your-ip:25565`

---

## Quick Start for Cracked Players

```bash
# Server already configured - just start it!
/opt/minecraft/horizon-server start

# Then players connect with:
# TLauncher: Direct Connect → your-ip:25565
# Minecraft Java: Multiplayer → Direct Connect → your-ip:25565

# To add whitelisted players:
/opt/minecraft/horizon-server --dir /var/lib/minecraft whitelist add YourFriendName

# To make someone operator:
/opt/minecraft/horizon-server --dir /var/lib/minecraft op YourFriendName
```

---

## References

- GeyserMC (Bedrock cross-play): https://github.com/GeyserMC/Geyser
- Floodgate (cracked to Java auth): https://github.com/GeyserMC/Floodgate
- Horizon Server: https://playhorizon.dev
- TLauncher: https://tlauncher.org
