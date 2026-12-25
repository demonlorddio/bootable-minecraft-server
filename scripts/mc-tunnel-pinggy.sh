#!/bin/bash
# Public TCP tunnel for Minecraft via Pinggy free (no card).
# Reconnects when the 60-minute session ends and writes the current address to /run/mc-tunnel-address.
LOG=/var/log/mc-pinggy.log
ADDR=/run/mc-tunnel-address
while true; do
  echo "[$(date -u +%FT%TZ)] start tunnel" >> "$LOG"
  rm -f "$ADDR"
  ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
      -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes \
      -p 443 -R0:127.0.0.1:25565 tcp@free.pinggy.io 2>&1 </dev/null | \
  while IFS= read -r line; do
    echo "[$(date -u +%FT%TZ)] $line" >> "$LOG"
    url=$(printf "%s" "$line" | grep -oE "tcp://[A-Za-z0-9._-]+:[0-9]+" | head -n1)
    if [ -n "$url" ]; then
      printf "%s\n" "$url" > "$ADDR"
      echo "[$(date -u +%FT%TZ)] public address: $url" >> "$LOG"
      [ -x /usr/local/sbin/mc-dns-update.sh ] && /usr/local/sbin/mc-dns-update.sh
    fi
  done
  echo "[$(date -u +%FT%TZ)] tunnel closed, reconnecting" >> "$LOG"
  rm -f "$ADDR"
  sleep 3
done
