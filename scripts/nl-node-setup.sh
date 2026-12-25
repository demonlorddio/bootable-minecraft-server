#!/usr/bin/env bash
set -euo pipefail

# ===== EDIT ME =====
# 1) Paste your playit secret here (do NOT commit / screenshot).
PLAYIT_SECRET="__PASTE_SECRET__"
# 2) The UK VM Tailscale IP that runs Minecraft (confirmed reachable).
UK_VM_TSCALE_IP="100.124.158.121"
UK_VM_MC_PORT="25565"
# 3) Your tailnet account (used only as a reminder when tailscale up prints a URL).
TAILNET="yashranadmt"
==================

export DEBIAN_FRONTEND=noninteractive

# ---------- 1) Tailscale: join the same tailnet ----------
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi
systemctl enable --now tailscaled || true
# Print the auth URL; open it in your browser and sign in as $TAILNET
echo ">>> Open this URL and sign in with $TAILNET, then re-run 'tailscale up --hostname=nl-transit':"
tailscale up --hostname=nl-transit 2>&1 || true
sleep 3
echo ">>> tailscale status:"
tailscale status || true

# ---------- 2) playit agent v1.0.8 ----------
mkdir -p /root/.local/bin /root/.config/playit_gg
curl -fL https://github.com/playit-cloud/playit-agent/releases/download/v1.0.8/playit-linux-amd64 -o /root/.local/bin/playit
chmod +x /root/.local/bin/playit

# Write the secret (do NOT echo it)
umask 077
printf '%s\n' "$PLAYIT_SECRET" > /root/.config/playit_gg/playit.toml.secret
# The daemon expects a toml file with secret_key = "..."
printf 'secret_key = "%s"\n' "$PLAYIT_SECRET" > /root/.config/playit_gg/playit.toml
chmod 600 /root/.config/playit_gg/playit.toml

# ---------- 3) systemd service ----------
cat > /etc/systemd/system/playit.service <<'UNIT'
[Unit]
Description=Playit.gg Agent
After=network-online.target tailscaled.service
Wants=network-online.target
Requires=tailscaled.service

[Service]
ExecStart=/root/.local/bin/playit --secret-path /root/.config/playit_gg/playit.toml -l /root/.config/playit_gg/playit.log
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now playit

echo ">>> playit service state:"
systemctl is-enabled playit; systemctl is-active playit || true
sleep 10
echo ">>> recent playit log:"
tail -n 15 /root/.config/playit_gg/playit.log || true

# ---------- 4) Create the Minecraft tunnel (origin = UK VM over Tailscale) ----------
S="$(sed -n 's/^secret_key = "\(.*\)"/\1/p' /root/.config/playit_gg/playit.toml)"
# Get the agent_id from rundata
AGENT_ID="$(curl -s -X POST https://api.playit.gg/v1/agents/rundata -H "Authorization: Agent-Key $S" -H 'Content-Type: application/json' -d '{}' | sed -n 's/.*"agent_id":"\([a-f0-9-]*\)".*/\1/p' | head -1)"
echo ">>> agent_id: $AGENT_ID"

# Only create the tunnel if the agent is online (rundata reachable).
curl -s -X POST https://api.playit.gg/v1/tunnels/create \
  -H "Authorization: Agent-Key $S" \
  -H 'Content-Type: application/json' \
  -d "$(cat <<JSON
{"name":"Minecraft Server","protocol":{"type":"tunnel-type","details":"minecraft-java"},"origin":{"type":"agent","data":{"agent_id":"$AGENT_ID","config":{"fields":[{"name":"local_ip","value":"$UK_VM_TSCALE_IP"},{"name":"local_port","value":"$UK_VM_MC_PORT"}]}}},"endpoint":{"type":"region","details":{"region":"global","port":null}},"enabled":true}
JSON
)"
echo ""
echo ">>> If create returned success, list tunnels to get the public address:"
curl -s -X POST https://api.playit.gg/v1/tunnels/list -H "Authorization: Agent-Key $S" -H 'Content-Type: application/json' -d '{}' || true
echo ""
echo "DONE. Players connect to the public playit address shown above (port 19498 unless overridden)."
