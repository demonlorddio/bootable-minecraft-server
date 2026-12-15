#!/bin/bash
# Stop the QEMU/KVM virtual machine that runs the Horizon server.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PIDFILE="$PROJECT_ROOT/vm/qemu.pid"

if [ ! -f "$PIDFILE" ]; then
    echo "No VM pid file found. The VM is not running."
    exit 0
fi

PID=$(cat "$PIDFILE")
if ! kill -0 "$PID" 2>/dev/null; then
    echo "VM is not running (stale pid file)."
    rm -f "$PIDFILE"
    exit 0
fi

kill -TERM "$PID"
for i in $(seq 1 15); do
    if ! kill -0 "$PID" 2>/dev/null; then
        rm -f "$PIDFILE"
        echo "VM stopped."
        exit 0
    fi
    sleep 1
done

echo "VM did not stop in 15 seconds. Sending a force stop."
kill -KILL "$PID" 2>/dev/null || true
rm -f "$PIDFILE"
