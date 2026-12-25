#!/bin/bash
set -euo pipefail
TOML="$HOME/.config/playit_gg/playit.toml"

# extract secret key
KEY=$(python3 - <<'PYSTR'
import re,pathlib,os
p=pathlib.Path(os.environ["TOML"])
m=re.search(r'secret_key\s*=\s*"([0-9a-fA-F]+)"',p.read_text())
print(m.group(1))
PYSTR
)
AGENT="9bb9537f-456e-4979-b63a-0569e0beda39"

echo "=== setting routing IPv4-only via API ==="
SET_RES=$(curl -sS --max-time 12 "https://api.playit.gg/agents/routing/set" \
  -H "Authorization: Agent-Key $KEY" -H "Content-Type: application/json" \
  -d "{\"agent_id\":\"$AGENT\",\"routing\":{\"type\":\"Automatic\",\"details\":null},\"disable_ip6\":true}" 2>/dev/null || true)
echo "$SET_RES"

echo "=== read back routing ==="
python3 - <<'PYSTR' 2>/dev/null || { echo "read-back failed"; exit 1; }
import re,json,urllib.request,pathlib,os
key=re.search(r'secret_key\s*=\s*"([0-9a-fA-F]+)"',pathlib.Path(os.environ["TOML"]).read_text()).group(1)
body=json.dumps({"agent_id":"9bb9537f-456e-4979-b63a-0569e0beda39"})
req=urllib.request.Request("https://api.playit.gg/agents/routing/get",body.encode(),headers={"Authorization":f"Agent-Key {key}","Content-Type":"application/json"},method="POST")
with urllib.request.urlopen(req,timeout=12) as resp:
    data=json.load(resp).get("data",{})
    print(json.dumps(data,indent=2))
    if not data.get("disable_ip6"):
        print("ERROR: disable_ip6 not true after set")
        raise SystemExit(1)
PYSTR

echo
echo "=== restarting playit ==="
systemctl --user restart playit || true
echo "=== waiting 20s for agent to settle ==="
sleep 20
echo "=== agent log tail ==="
tail -8 ~/.config/playit_gg/playit.log

echo "=== check agent control (SessionNotSetup presence) ==="
if grep -q "SessionNotSetup" ~/.config/playit_gg/playit.log; then
    echo "WARNING: SessionNotSetup still present; agent may not be using v4 control yet"
else
    echo "OK: no SessionNotSetup in recent log"
fi

echo "=== check agent is using v4 control (New TCP Client connect_addr is IPv4 147.185.221.26) ==="
if grep -qE "connect_addr: 147.185.221.26" ~/.config/playit_gg/playit.log; then
    echo "OK: agent using v4 control (New TCP Client connect_addr 147.185.221.26)"
else
    echo "WARNING: no New TCP Client to 147.185.221.26 in recent log"
fi

echo "=== check if agent still using IPv6 for tunnel relays (claim_instructions address IPv6 [2602:fbaf:810::2]) ==="
if grep -qE 'address: \[2602:fbaf:810::2\]' ~/.config/playit_gg/playit.log; then
    echo "WARNING: agent still receiving IPv6 tunnel relay addresses; IPv6 disabling not effective for relays"
else
    echo "OK: no IPv6 tunnel relay addresses in recent log"
fi

echo "=== v4 edge TCP test (retry loop) ==="
python3 - <<'PYSTR' 2>/dev/null
import socket,time,struct,json,sys
def varint(n):
    n&=0xffffffff;out=b''
    while True:
        b=n&0x7f;n>>=7
        out+=bytes([b|0x80]) if n else bytes([b])
        if not n: return out
def packet(pid,payload):
    return varint(len(varint(pid)+payload))+varint(pid)+payload
def test(host,port,name):
    t0=time.time()
    s=None
    try:
        s=socket.create_connection((host,port),timeout=6); s.settimeout(6)
        hb=name.encode()
        s.sendall(packet(0, varint(777)+varint(len(hb))+hb+struct.pack('>H',25565)+varint(1)))
        s.sendall(packet(0,b''))
        raw=s.recv(4096); s.close(); s=None
        ms=1000*(time.time()-t0)
        print(f"{host}:{port} open {ms:.1f} ms, len={len(raw)}", end="")
        if raw:
            i=raw.find(b'{')
            if i!=-1:
                try:
                    print(f" ver={json.loads(raw[i:].decode('utf-8','ignore')).get('version')}")
                except Exception as e:
                    print(f" json_failed raw[:80]={raw[:80]}")
            else:
                print(f" no_json raw[:80]={raw[:80]}")
        else:
            print(" no_data")
        return True
    except Exception as e:
        if s is not None:
            try: s.close()
            except: pass
        print(f"{host}:{port} fail {(time.time()-t0):.1f}s {e}")
        return False
print("=== test v4 edge (retry loop) ===")
ok=False
for name in ["v4test1","v4test2","v4test3","v4test4","v4test5"]:
    if test("147.185.221.26",19498,name):
        ok=True
        break
    time.sleep(1.5)
if not ok:
    print("v4 edge unreachable")
    sys.exit(1)
PYSTR
