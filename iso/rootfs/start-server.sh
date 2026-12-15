#!/bin/bash
# Horizon Minecraft Server - Startup Script
# Run this after booting

set -e

MINECRAFT_DIR="/var/lib/minecraft"
HORIZON_CTL="/opt/minecraft/horizon-ctl"
CONFIG_DIR="/etc/minecraft"
LOG_DIR="/var/log/minecraft"

echo "=========================================="
echo "Horizon Minecraft Server Startup"
echo "=========================================="

# Mount filesystems
mount -t proc proc /proc 2>/dev/null || true
mount -t sysfs sysfs /sys 2>/dev/null || true
mount -t devtmpfs devtmpfs /dev 2>/dev/null || true

# Create directories
mkdir -p "$MINECRAFT_DIR" "$LOG_DIR" "$LOG_DIR/logs" "$CONFIG_DIR" /var/run

# Initialize server if needed
if [ ! -f "$MINECRAFT_DIR/world/server.toml" ]; then
    echo ""
    echo "Initializing Minecraft server..."
    cd "$MINECRAFT_DIR"
    "$HORIZON_CTL" init --eula --world "HorizonWorld" --port 25565 --whitelist --yes
    touch "$MINECRAFT_DIR/.initialized"
fi

echo ""
echo "Starting server..."
echo ""

# Start the server
cd "$MINECRAFT_DIR"
exec "$HORIZON_SERVER" start 2>/dev/null || exec "$HORIZON_CTL" start
