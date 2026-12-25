#!/usr/bin/env bash
# Restart tailscaled when an online, active peer stops sending data over Tailscale.
# Run on the VM every 30 s by ts-watchdog.timer.
set -u

LOG=/var/log/ts-watchdog.log
STAMP=/run/ts-watchdog.last-restart
STALE_SECONDS=120
COOLDOWN_SECONDS=300

json=$(tailscale status --json 2>/dev/null) || exit 0

now=$(date +%s)
stale=0
rows=$(printf '%s' "$json" | python3 -c '
import json, sys, datetime
d = json.load(sys.stdin)
for p in d.get("Peer", {}).values():
    if not p.get("Online"):
        continue
    hs = p.get("LastHandshake") or ""
    if hs.startswith("0001-01-01"):
        age = 10**9
    else:
        t = datetime.datetime.fromisoformat(hs.replace("Z", "+00:00"))
        age = int(datetime.datetime.now(datetime.timezone.utc).timestamp() - t.timestamp())
    print(p.get("HostName"), int(bool(p.get("Active"))), age, p.get("CurAddr") or "-", p.get("Relay") or "-")
' 2>/dev/null) || exit 0

while read -r name active age cur relay; do
  [ -z "${name:-}" ] && continue
  if [ "$active" = "1" ] && [ "$age" -gt "$STALE_SECONDS" ]; then
    stale=1
    echo "$(date -u +%FT%TZ) stale peer: $name active=1 handshake_age=${age}s cur=$cur relay=$relay" >> "$LOG"
  fi
done <<< "$rows"

[ "$stale" = "1" ] || exit 0

last=0
[ -f "$STAMP" ] && last=$(cat "$STAMP" 2>/dev/null || echo 0)
if [ $((now - last)) -lt "$COOLDOWN_SECONDS" ]; then
  echo "$(date -u +%FT%TZ) stale, but cooldown active" >> "$LOG"
  exit 0
fi

echo "$now" > "$STAMP"
echo "$(date -u +%FT%TZ) restarting tailscaled" >> "$LOG"
systemctl restart tailscaled
