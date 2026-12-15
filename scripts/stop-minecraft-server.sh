#!/bin/bash
# Stop Horizon Minecraft Server gracefully

HORIZON_BIN="/opt/minecraft/horizon-server"

echo "Stopping Horizon Minecraft Server..."
"$HORIZON_BIN" stop
