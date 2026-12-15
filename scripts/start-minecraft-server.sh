#!/bin/bash
# Start Horizon Minecraft Server
# Run as root or with sudo

set -e

MINECRAFT_DIR="/var/lib/minecraft"
HORIZON_BIN="/opt/minecraft/horizon-server"
HORIZON_CTL="/opt/minecraft/horizon-ctl"

# Ensure directories exist
mkdir -p "$MINECRAFT_DIR"
mkdir -p "$(dirname /var/log/minecraft)"

# Change to server directory
cd "$MINECRAFT_DIR"

# Check if server is already initialized
if [ ! -f "server.toml" ] && [ ! -f "eula.txt" ]; then
    echo "Initializing Minecraft server..."
    "$HORIZON_BIN" init \
        --eula \
        --world "HorizonWorld" \
        --port 25565 \
        --whitelist \
        --yes
fi

# Start server
echo "Starting Horizon Minecraft Server..."
exec "$HORIZON_BIN" run
