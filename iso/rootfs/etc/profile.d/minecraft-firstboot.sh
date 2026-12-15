#!/bin/sh
# First boot initialization script
# Runs once to initialize the Minecraft server

INITIALIZED_MARKER="/var/lib/minecraft/.initialized"

if [ ! -f "$INITIALIZED_MARKER" ]; then
    # Create necessary directories
    mkdir -p /var/lib/minecraft/world
    mkdir -p /var/log/minecraft/logs
    mkdir -p /var/run/minecraft
    
    # Create default EULA
    echo "eula=true" > /var/lib/minecraft/eula.txt
    
    # Create default server config if not exists
    if [ ! -f /etc/minecraft/server.toml ]; then
        cat > /etc/minecraft/server.toml << 'CONF'
world = "HorizonWorld"
port = 25565
host = "0.0.0.0"
difficulty = "medium"
online_mode = true
max_players = 20
view_distance = 10
simulation_distance = 8
spawn_protection = true
whitelist = true
log_level = "info"
CONF
    fi
    
    # Mark as initialized
    touch "$INITIALIZED_MARKER"
    echo "Minecraft server initialized successfully"
fi
