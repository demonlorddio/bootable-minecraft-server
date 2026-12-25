#!/bin/bash
# Set up the playit.gg agent on the host for the Minecraft server.
# The agent forwards a public playit.gg address to 127.0.0.1:25565,
# where the QEMU VM publishes the Horizon server.
set -euo pipefail

API="https://api.playit.gg"
PLAYIT_VERSION="v2.1.1"
PLAYIT_URL="https://github.com/playit-cloud/playit-agent/releases/download/${PLAYIT_VERSION}/playit-linux-amd64"
BIN="${PLAYIT_BIN:-$HOME/.local/bin/playit}"
CONFIG_DIR="${PLAYIT_CONFIG_DIR:-$HOME/.config/playit_gg}"
SECRET_TOML="$CONFIG_DIR/playit.toml"
SOCKET="$CONFIG_DIR/playitd.sock"
LOG="$CONFIG_DIR/playit.log"
CLAIM_URL_FILE="$CONFIG_DIR/claim_url"
SERVICE_DIR="$HOME/.config/systemd/user"

mkdir -p "$CONFIG_DIR" "$(dirname "$BIN")" "$SERVICE_DIR"
chmod 700 "$CONFIG_DIR"

# 1. Install the agent binary.
if [ ! -x "$BIN" ]; then
    echo "Downloading playit agent ${PLAYIT_VERSION}..."
    curl -fL --retry 3 "$PLAYIT_URL" -o "$BIN.tmp"
    chmod +x "$BIN.tmp"
    mv "$BIN.tmp" "$BIN"
fi

# 2. Claim a new agent if there is no secret yet.
if [ ! -f "$SECRET_TOML" ]; then
    code="$(openssl rand -hex 5)"
    claim_url="https://playit.gg/claim/${code}"
    echo "$claim_url" > "$CLAIM_URL_FILE"
    echo "Open this link to link the agent to your playit.gg account:"
    echo "$claim_url"
    echo "Waiting for approval..."

    while :; do
        response="$(curl -sS -m 20 -X POST "$API/claim/setup" \
            -H 'Content-Type: application/json' \
            -d "{\"code\":\"${code}\",\"agent_type\":\"self-managed\",\"version\":\"bootable-minecraft-server\"}" || true)"
        status="$(jq -r '.status // empty' <<<"$response" 2>/dev/null || true)"
        data="$(jq -r '.data // empty' <<<"$response" 2>/dev/null || true)"
        if [ -n "$data" ]; then
            echo "Claim state: $data"
        fi
        if [ "$data" = "UserAccepted" ]; then
            break
        fi
        if [ "$data" = "UserRejected" ] || [ "$data" = "CodeExpired" ] || [ "$status" = "fail" ]; then
            echo "Claim failed: $response"
            exit 1
        fi
        sleep 2
    done

    for i in $(seq 1 30); do
        response="$(curl -sS -m 30 -X POST "$API/claim/exchange" \
            -H 'Content-Type: application/json' \
            -d "{\"code\":\"${code}\"}" || true)"
        status="$(jq -r '.status // empty' <<<"$response" 2>/dev/null || true)"
        data="$(jq -r '.data // empty' <<<"$response" 2>/dev/null || true)"
        secret="$(jq -r '.data.secret_key // .secret_key // empty' <<<"$response" 2>/dev/null || true)"
        if [ "$status" = "success" ] && [ -n "$secret" ]; then
            break
        fi
        if [ -z "$response" ] || [ "$data" = "NotAccepted" ] || [ "$data" = "WaitingForUser" ]; then
            sleep 2
            continue
        fi
        echo "Key exchange failed: $response"
        exit 1
    done
    if [ -z "${secret:-}" ]; then
        echo "Key exchange did not finish. Run the script again to claim a new code."
        exit 1
    fi

    umask 077
    printf 'secret_key = "%s"\n' "$secret" > "$SECRET_TOML"
    chmod 600 "$SECRET_TOML"
    rm -f "$CLAIM_URL_FILE"
    echo "Saved the agent secret to $SECRET_TOML"
fi

secret="$(sed -n 's/^secret_key = "\(.*\)"$/\1/p' "$SECRET_TOML" | head -1)"
if [ -z "$secret" ]; then
    echo "No secret_key found in $SECRET_TOML"
    exit 1
fi

# 3. Run the agent as a user systemd service.
cat > "$SERVICE_DIR/playit.service" << EOF
[Unit]
Description=playit.gg tunnel agent for the Minecraft server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${BIN} --socket-path ${SOCKET} --secret-path ${SECRET_TOML} --log-path ${LOG}
Restart=always
RestartSec=5

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable playit.service >/dev/null
systemctl --user restart playit.service
echo "playit service started."

# 4. Wait for the agent to connect to playit.gg.
agent_id=""
for i in $(seq 1 30); do
    response="$(curl -sS -m 20 -X POST "$API/v1/agents/rundata" \
        -H "Authorization: Agent-Key ${secret}" \
        -H 'Content-Type: application/json' -d '{}' || true)"
    if [ "$(jq -r '.status // empty' <<<"$response" 2>/dev/null)" = "success" ]; then
        agent_id="$(jq -r '.data.agent_id // empty' <<<"$response")"
        break
    fi
    sleep 2
done
if [ -z "$agent_id" ]; then
    echo "The agent did not connect. Check $LOG"
    exit 1
fi
echo "Agent connected: $agent_id"

# Helper: call the playit API and retry on network errors.
playit_api() {
    local path="$1" data="$2" attempt out
    for attempt in $(seq 1 6); do
        out="$(curl -sS -m 30 -X POST "${API}${path}" \
            -H "Authorization: Agent-Key ${secret}" \
            -H 'Content-Type: application/json' -d "$data" 2>/dev/null || true)"
        if [ -n "$out" ]; then
            printf '%s' "$out"
            return 0
        fi
        sleep 3
    done
    return 1
}

# 5. Add a Minecraft Java tunnel to 127.0.0.1:25565 if one is not there yet.
response="$(playit_api /v1/tunnels/list '{}' || true)"
has_tunnel="$(jq -r '[.data.tunnels[]? | select(.name == "Minecraft Server")] | length' <<<"$response" 2>/dev/null || echo 0)"
if [ "${has_tunnel:-0}" = "0" ]; then
    response="$(playit_api /v1/tunnels/create "{\"name\":\"Minecraft Server\",\"protocol\":{\"type\":\"tunnel-type\",\"details\":\"minecraft-java\"},\"origin\":{\"type\":\"agent\",\"data\":{\"agent_id\":\"${agent_id}\",\"config\":{\"fields\":[{\"name\":\"local_ip\",\"value\":\"127.0.0.1\"},{\"name\":\"local_port\",\"value\":\"25565\"}]}}},\"endpoint\":{\"type\":\"region\",\"details\":{\"region\":\"global\",\"port\":null}},\"enabled\":true}" || true)"
    if [ "$(jq -r '.data // empty' <<<"$response" 2>/dev/null)" = "RequiresVerifiedAccount" ]; then
        echo "The playit.gg account email is not verified."
        echo "Verify your email on https://playit.gg/account, then run this script again."
        exit 0
    fi
    if [ "$(jq -r '.data // empty' <<<"$response" 2>/dev/null)" = "RequiresPlayitPremium" ]; then
        echo "Free accounts cannot make raw TCP tunnels through the API."
        echo "Add a Minecraft Java tunnel on the website instead:"
        echo "https://playit.gg/account/setup/new-tunnel"
        echo "Use local address 127.0.0.1 and port 25565."
        exit 0
    fi
    echo "Create tunnel: $response"
fi

# 6. Wait for the public address.
address=""
for i in $(seq 1 20); do
    response="$(playit_api /v1/tunnels/list '{}' || true)"
    address="$(jq -r '[.data.tunnels[]? | select(.name == "Minecraft Server") | (.connect_addresses[]? | .value.address // empty)] | first // empty' <<<"$response" 2>/dev/null || true)"
    if [ -n "$address" ]; then
        break
    fi
    sleep 2
done

if [ -z "$address" ]; then
    echo "Tunnel created, but no public address yet. Check https://playit.gg/account/tunnels"
    exit 0
fi
echo "Public Minecraft address: $address"
