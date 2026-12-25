#!/bin/bash
# Test the bootable ISO in QEMU
# No sudo required

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

ISO="$PROJECT_ROOT/bootable-minecraft-server.iso"
PERSISTENCE="$PROJECT_ROOT/persistence.img"

echo "========================================="
echo "QEMU Testing: Bootable Horizon Server"
echo "========================================="

# Check if ISO exists
if [ ! -f "$ISO" ]; then
    echo ""
    echo "❌ ISO not found: $ISO"
    echo "   Run create-bootable-iso.sh first (requires sudo)"
    echo ""
    echo "💡 Quick test without ISO:"
    echo "   cd $PROJECT_ROOT/iso/rootfs && ./horizon-server run --dir /tmp/mc-test"
    exit 1
fi

# Check QEMU
if ! command -v qemu-system-x86_64 &> /dev/null; then
    echo "❌ qemu-system-x86_64 not found"
    echo "   Install: sudo pacman -S qemu-system-x86"
    exit 1
fi

echo ""
echo "📦 Running QEMU test..."
echo "   ISO: $ISO"
echo "   Persistence: ${PERSISTENCE:-"None"}"
echo ""

# QEMU options
QEMU_OPTS="
    -m 2G
    -smp 2
"

# Enable KVM if available (check both CPU flags and /dev/kvm)
KVM_AVAILABLE=false
if [ -e /dev/kvm ]; then
    if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
        KVM_AVAILABLE=true
    fi
fi

if [ "$KVM_AVAILABLE" = true ]; then
    QEMU_OPTS="-enable-kvm -cpu host $QEMU_OPTS"
    echo "   KVM: enabled"
else
    echo "   KVM: not available (software emulation)"
fi

# Add port forwarding for Minecraft server (25565 only)
# Panel is on 127.0.0.1:8130 internally, so we don't forward it
QEMU_OPTS="$QEMU_OPTS -netdev user,id=net0,hostfwd=tcp:127.0.0.1:25565-:25565"
QEMU_OPTS="$QEMU_OPTS -device virtio-net-pci,netdev=net0"

# Add persistence if available
if [ -f "$PERSISTENCE" ]; then
    QEMU_OPTS="$QEMU_OPTS -drive file=$PERSISTENCE,format=raw,media=disk,if=virtio"
fi

# Serial output goes to a file. Do not use "mon:stdio": QEMU reads stdin
# and stops with SIGTTIN when the script runs in the background.
LOG_FILE="/tmp/horizon-server-test.log"
SERIAL_FILE="/tmp/horizon-serial-test.log"
: > "$LOG_FILE"
: > "$SERIAL_FILE"

# Save the old persistence log so a stale log cannot pass the check
OLD_LOG=""
if [ -f "$PERSISTENCE" ] && command -v debugfs &>/dev/null; then
    OLD_LOG=$(mktemp)
    debugfs -R "cat /logs/latest.log" "$PERSISTENCE" > "$OLD_LOG" 2>/dev/null || true
fi

# Run QEMU in background, wait for the server, then stop it
echo "   Starting QEMU..."
echo ""
qemu-system-x86_64 \
    $QEMU_OPTS \
    -serial file:"$SERIAL_FILE" \
    -cdrom "$ISO" \
    -boot d \
    -display none \
    -vga none </dev/null &
QEMU_PID=$!

DEADLINE=$((SECONDS + 180))
while kill -0 "$QEMU_PID" 2>/dev/null; do
    if grep -q "Done (" "$SERIAL_FILE" 2>/dev/null; then
        sleep 5
        break
    fi
    if [ "$SECONDS" -ge "$DEADLINE" ]; then
        echo "   Timeout: server did not finish starting in 180s"
        break
    fi
    sleep 2
done

if kill -0 "$QEMU_PID" 2>/dev/null; then
    kill -TERM "$QEMU_PID" 2>/dev/null || true
fi
wait "$QEMU_PID" 2>/dev/null || true
cp "$SERIAL_FILE" "$LOG_FILE"
echo "--- Last lines of serial log ---"
tail -n 40 "$LOG_FILE"
echo "--- End of serial log ---"

echo ""
echo "========================================="
echo "Verifying server status..."
echo "========================================="

# Check if server started successfully by looking for the success message
if grep -Eq "Starting Minecraft server on .*:25565|listening on .*:25565" "$LOG_FILE" 2>/dev/null; then
    echo "✅ Server listening on :25565"
    SERVER_OK=true
elif grep -q "Done (" "$LOG_FILE" 2>/dev/null; then
    echo "✅ Server initialization successful"
    SERVER_OK=true
else
    echo "❌ Server did not start properly"
    echo "   Check the log above for errors"
    SERVER_OK=false
fi

# Verify server log in persistence image (read with debugfs, no sudo, no mount)
# MC_DATA is mounted at /var/lib/minecraft, so the log is at /logs/latest.log.
if [ -f "$PERSISTENCE" ] && command -v debugfs &>/dev/null; then
    echo ""
    echo "Checking server log in persistence image..."
    LATEST_LOG_TMP=$(mktemp)
    if debugfs -R "cat /logs/latest.log" "$PERSISTENCE" > "$LATEST_LOG_TMP" 2>/dev/null \
        && grep -q "Done (" "$LATEST_LOG_TMP"; then
        if [ -n "$OLD_LOG" ] && cmp -s "$OLD_LOG" "$LATEST_LOG_TMP"; then
            echo "   latest.log shows Done (...) but did not change in this run (stale)"
        else
            echo "✅ Server log shows: Done (...)"
            grep "Done (" "$LATEST_LOG_TMP" | tail -1
        fi
    else
        echo "   latest.log not found or does not show completion"
    fi
    rm -f "$LATEST_LOG_TMP"
fi
[ -n "$OLD_LOG" ] && rm -f "$OLD_LOG"

# Note: do not check port 25565 on the host here.
# QEMU's hostfwd opens host port 25565 even when the guest server is down,
# and the port closes when QEMU exits. The serial log is the real proof.

echo ""
echo "========================================="
echo "Testing complete"
echo "========================================="
if [ "$SERVER_OK" = true ]; then
    echo "Result: PASSED"
    exit 0
else
    echo "Result: FAILED"
    exit 1
fi
