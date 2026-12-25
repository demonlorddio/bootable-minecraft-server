#!/bin/bash
set -euo pipefail
echo "=== playit service ==="
systemctl --user is-active playit || { echo "playit NOT active"; exit 1; }
echo "=== agent log tail ==="
tail -6 ~/.config/playit_gg/playit.log
echo "=== agent control check (SessionNotSetup) ==="
grep -c "SessionNotSetup" ~/.config/playit_gg/playit.log || true
echo "=== v4 edge TCP test (retry loop) ==="
python3 - <<'PY' 2>/dev/null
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
    print("=== v4 edge unreachable, trying local ===")
    t0=time.time()
    try:
        s=socket.create_connection(("127.0.0.1",25565),timeout=6); s.settimeout(6)
        hb=b"localhost"
        s.sendall(packet(0, varint(777)+varint(len(hb))+hb+struct.pack('>H',25565)+varint(1)))
        s.sendall(packet(0,b''))
        raw=s.recv(4096); s.close()
        print(f"127.0.0.1:25565 open {(time.time()-t0)*1000:.1f} ms len={len(raw)}", end="")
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
    except Exception as e:
        print(f"127.0.0.1:25565 fail {(time.time()-t0):.1f}s {e}")
    sys.exit(1)
PY
