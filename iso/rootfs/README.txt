========================================
Horizon Minecraft Server - Live USB
========================================

USAGE:
1. Boot from USB (Ventoy menu)
2. Wait for startup (server auto-starts)
3. Connect via Minecraft at: YOUR_IP:25565

MANUAL COMMANDS:
- Start server: /usr/local/bin/start-server.sh
- Stop server:  /usr/local/bin/stop-server.sh
- Check status: /opt/minecraft/horizon-ctl status
- View logs:    /opt/minecraft/horizon-ctl logs -f
- Add player:   /opt/minecraft/horizon-ctl whitelist add PlayerName

PERSISTENCE:
For data to survive reboots, create a persistence partition:
  - Partition 2: ext4 format (2GB+ recommended)

WEB PANEL:
Access at http://localhost:8130 after server starts

RESOURCES:
- Horizon: https://playhorizon.dev
- GeyserMC: https://github.com/GeyserMC/Geyser
