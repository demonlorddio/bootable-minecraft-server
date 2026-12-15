#!/bin/bash
# Start the Horizon Minecraft server in a QEMU/KVM virtual machine.
# Uses the bootable ISO and the persistent MC_DATA disk.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

ISO="$PROJECT_ROOT/bootable-minecraft-server.iso"
PERSISTENCE="$PROJECT_ROOT/persistence.img"
RUN_DIR="$PROJECT_ROOT/vm"
PIDFILE="$RUN_DIR/qemu.pid"
SERIAL="$RUN_DIR/serial.log"

mkdir -p "$RUN_DIR"

if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    echo "VM is already running (PID $(cat "$PIDFILE"))."
    exit 0
fi

if [ ! -f "$ISO" ]; then
    echo "ISO not found: $ISO"
    exit 1
fi
if [ ! -f "$PERSISTENCE" ]; then
    echo "Persistence disk not found: $PERSISTENCE"
    exit 1
fi
if [ ! -e /dev/kvm ] || [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
    echo "KVM is not available. The VM will not start."
    exit 1
fi

: > "$SERIAL"

qemu-system-x86_64 \
    -enable-kvm -cpu host -m 2G -smp 2 \
    -netdev user,id=net0,hostfwd=tcp:0.0.0.0:25565-:25565 \
    -device virtio-net-pci,netdev=net0 \
    -drive file="$PERSISTENCE",format=raw,media=disk,if=virtio \
    -serial file:"$SERIAL" \
    -cdrom "$ISO" \
    -boot d \
    -display none \
    -vga none \
    -daemonize -pidfile "$PIDFILE"

echo "VM started (PID $(cat "$PIDFILE"))."
echo "Waiting for the Minecraft server..."

for i in $(seq 1 90); do
    if grep -q "Done (" "$SERIAL" 2>/dev/null; then
        grep "Done (" "$SERIAL" | tail -1 | sed 's/^.*horizon-server\[[0-9]*\]: //'
        echo "Server is ready on port 25565."
        LAN_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
        [ -n "$LAN_IP" ] && echo "LAN players can join: $LAN_IP:25565"
        exit 0
    fi
    if ! kill -0 "$(cat "$PIDFILE" 2>/dev/null)" 2>/dev/null; then
        echo "QEMU exited before the server was ready. Last log lines:"
        tail -20 "$SERIAL"
        exit 1
    fi
    sleep 2
done

echo "Server did not report ready in 180 seconds. See $SERIAL"
exit 1
