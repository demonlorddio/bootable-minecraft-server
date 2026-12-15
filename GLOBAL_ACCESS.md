# Global Access Configuration for External Players

## Problem: Players Can't Connect from Outside Your Network

When players outside your local network try to join, they need:

1. **Port forwarding** on your router
2. **Static/public IP** address
3. **Firewall rules** on the server

---

## Step 1: Find Your Public IP

### Options:

**A. Check online:**
```bash
# After booting the server
curl -v ifconfig.me
curl -v ipinfo.io/ip
curl -v whatismyip.akamai.com
```

**B. From another device:**
- Visit: https://whatismyipaddress.com
- Or Google: "what is my ip"

---

## Step 2: Configure Port Forwarding on Router

### Required Port: **25565 (TCP)**

### For Common Routers:

**TP-Link:**
1. Log into router: `192.168.1.1` or `192.168.0.1`
2. Go to: **Forwarding** → **Virtual Server**
3. Add:
   - Service Name: `Minecraft`
   - External Port: `25565`
   - Internal Port: `25565`
   - Internal IP: `[server-local-ip]`
   - Protocol: `TCP`
   - Enable: ✓

**Netgear:**
1. Log into router: `192.168.1.1`
2. Go to: **Advanced** → **Setup** → **Port Forwarding/Port Triggering**
3. Add custom service:
   - Service Name: `Minecraft`
   - External Port: `25565`
   - Protocol: `TCP`
   - Internal IP: `[server-local-ip]`
   - Internal Port: `25565`

**ASUS:**
1. Log into router: `192.168.1.1`
2. Go to: **Network AICloud** → **Port Forwarding**
3. Add:
   - Service Name: `Minecraft`
   - WAN Port: `25565`
   - LAN IP: `[server-local-ip]`
   - LAN Port: `25565`

---

## Step 3: Find Server Local IP

After booting the server:

```bash
# Method 1: Check network config
ip addr show

# Method 2: Use hostname
hostname -I

# Method 3: Check default route
ip route show

# Typical output will show something like:
# inet 192.168.1.100/24 brd 192.168.1.255 scope global dynamic noprefixroute eth0
```

---

## Step 4: Test Port Forwarding

### Using canyousee.me:

```bash
# After setting up port forwarding
curl -v https://canyousee.me:25565

# Or use telnet
telnet yourdomain.com 25565
```

### Expected Results:
- ✅ **Connection timed out** = Port forwarding working (connection reached router)
- ❌ **Connection refused** = Server not running
- ❌ **No route to host** = Port forwarding not configured

---

## Step 5: DNS Setup (Optional - for domain names)

### Using No-IP or DuckDNS:

1. **Create free account** at:
   - https://noip.com
   - Or https://duckdns.org

2. **Install dynamic DNS client** on the server:
   ```bash
   # After booting Alpine
   apk add ddclient  # or manual installation
   
   # Or configure router's DDNS feature
   ```

3. **Point domain to your IP:**
   - `yourserver.duckdns.org` → your-public-ip

4. **Players connect to:**
   - `yourserver.duckdns.org:25565`

---

## Step 6: Firewall Configuration

### On the Server (Alpine Linux):

```bash
# Allow Minecraft port through firewall
iptables -A INPUT -p tcp --dport 25565 -j ACCEPT

# Or using ufw (if installed)
ufw allow 25565/tcp

# Verify rules
iptables -L -n -v
```

### For Bedrock + Geyser (optional):

```bash
# Also open UDP 19132 for Bedrock via Geyser
iptables -A INPUT -p udp --dport 19132 -j ACCEPT
```

---

## Step 7: Server Configuration for External Access

### Update server.toml (already done):

```toml
# Already configured in iso/rootfs/etc/minecraft/server.toml
host = "0.0.0.0"  # Binds to all interfaces
online_mode = false  # Allows cracked/tlauncher players
port = 25565
```

### Ensure server is listening:

```bash
# Check if server is listening
ss -tlnp | grep 25565

# If nothing shows, start the server
/opt/minecraft/horizon-server start

# Verify again
ss -tlnp | grep 25565
```

---

## Step 8: Full External Access Checklist

| Item | Status | Action |
|------|--------|--------|
| Public IP known | ❓ | Run `curl ifconfig.me` |
| Port 25565 forwarded | ❓ | Configure router |
| Server local IP noted | ❓ | Run `ip addr` |
| Firewall allows 25565 | ❓ | `iptables -A INPUT -p tcp --dport 25565 -j ACCEPT` |
| Server running | ❓ | `/opt/minecraft/horizon-server start` |
| online_mode=false in config | ✅ | Already set |
| TLauncher compatibility | ✅ | online_mode=false enables it |

---

## Step 9: Player Connection Instructions

### For Java Edition Players:

```
Connection: your-public-ip:25565
# Or with domain:
# yourdomain.duckdns.org:25565
```

### For TLauncher/Cracked Players:

```
✅ Already configured! 
- Set online_mode = false in server.toml
- Players can use any username (no Microsoft account needed)
- Example: "TLauncherUser123"
```

### Connection Troubleshooting:

| Issue | Fix |
|-------|-----|
| "Connection timed out" | Check port forwarding |
| "Connection refused" | Ensure server is running |
| "Invalid session server" | online_mode=false should fix this |
| "Wrong port" | Verify port 25565 forwarding |
| "Connection lost" | Check firewall/iptables |

---

## Step 10: Recommended Security

While `online_mode = false` allows cracked players, consider:

1. **Use whitelist** (already enabled: `whitelist = true`)
   ```bash
   /opt/minecraft/horizon-ctl whitelist add TrustedPlayerName
   ```

2. **Limit player count** (set in server.toml: `max_players = 20`)

3. **Enable logging** to monitor connections

4. **Consider Geyser only if needed** for Bedrock (adds complexity)

---

## Quick Commands Summary

```bash
# 1. Check public IP
curl ifconfig.me

# 2. Check server status  
/opt/minecraft/horizon-server status

# 3. Verify port listening
ss -tlnp | grep 25565

# 4. Add player to whitelist
/opt/minecraft/horizon-ctl whitelist add Playername

# 5. Make player operator
/opt/minecraft/horizon-ctl op Playername

# 6. View current whitelist
/opt/minecraft/horizon-ctl whitelist list
```

---

## DNS Services (Free Options)

| Service | Setup Difficulty | Cost |
|---------|-----------------|------|
| **DuckDNS** | Easy | Free |
| **No-IP** | Medium | Free/Paid |
| **Cloudflare DDNS** | Hard | Free (with Cloudflare) |
| **Self-hosted** | Hard | Free |

### DuckDNS Quick Setup:
1. Register at https://duckdns.org
2. Add: `export SUBCOOKIE=yourcookie`
3. Configure router DDNS or run:
   ```bash
   curl "https://www.duckdns.org/update/?domains=yourdomain&token=YOURTOKEN"
   ```

Now players can connect via: `yourdomain.duckdns.org:25565`
