#!/bin/bash
# Publish the current Pinggy tunnel address as a fixed Minecraft name on deSEC.
# Reads the public address from /run/mc-tunnel-address and updates one SRV record:
#   _minecraft._tcp.<MC_DOMAIN>  ->  0 0 <port> <tunnel host>.
# Players type just <MC_DOMAIN> in Minecraft (no port). The client looks up the
# SRV record and connects to the current Pinggy host and port.
#
# Config file: /etc/mc-dns.conf (chmod 600)
#   DESEC_TOKEN=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
#   MC_DOMAIN=myname.dedyn.io
#
# Run after each tunnel start. mc-dns.timer also runs it every 5 minutes as a retry.
set -u

CONF=/etc/mc-dns.conf
ADDR=/run/mc-tunnel-address
LOG=/var/log/mc-dns.log
STATE=/run/mc-dns.last
API=https://desec.io/api/v1/domains

log() { echo "[$(date -u +%FT%TZ)] $*" >> "$LOG"; }

[ -r "$CONF" ] || exit 0
# shellcheck disable=SC1090
. "$CONF"
[ -n "${DESEC_TOKEN:-}" ] && [ -n "${MC_DOMAIN:-}" ] || exit 0

addr=$(cat "$ADDR" 2>/dev/null) || exit 0
addr=${addr#tcp://}
host=${addr%:*}
port=${addr##*:}
case "$host" in *.*) ;; *) exit 0 ;; esac
case "$port" in *[!0-9]*|"") exit 0 ;; esac

# Skip the API call when the record already matches the current address.
want="$host:$port"
[ "$(cat "$STATE" 2>/dev/null)" = "$want" ] && exit 0

record="0 0 $port $host."
payload=$(jq -n --arg rec "$record" \
  '{subname: "_minecraft._tcp", type: "SRV", ttl: 60, records: [$rec]}')
[ -n "$payload" ] || { log "jq failed to build payload"; exit 1; }

body=$(mktemp)
code=$(curl -sS -m 20 -o "$body" -w '%{http_code}' -X PUT \
  "$API/$MC_DOMAIN/rrsets/_minecraft._tcp/SRV/" \
  -H "Authorization: Token $DESEC_TOKEN" \
  -H 'Content-Type: application/json' \
  -d "$payload" 2>>"$LOG")
rc=$?
if [ "$rc" = "0" ] && [ "${code#2}" != "$code" ]; then
  echo "$want" > "$STATE"
  log "SRV set: _minecraft._tcp.$MC_DOMAIN -> $record"
  rm -f "$body"
  exit 0
fi

# Keep the token out of the log.
err=$(head -c 300 "$body" 2>/dev/null | tr '\n' ' ')
log "update failed (curl=$rc http=$code): $err"
rm -f "$body"
exit 1
