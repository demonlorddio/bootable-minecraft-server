#!/bin/bash
# Sync Horizon binaries to build-assets/binaries/
# Run this after you have Horizon installed locally

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

BUILD_ASSETS="$PROJECT_ROOT/build-assets"
BINARIES_SRC="$BUILD_ASSETS/binaries"

echo "=== Syncing Horizon Binaries ==="

mkdir -p "$BINARIES_SRC"

# Find binaries in common locations
BINARY_PATHS=(
    "$PROJECT_ROOT/iso/rootfs/opt/minecraft"
    "$HOME/.local/share/horizon-launcher/linux-x86_64"
    "/opt/minecraft"
)

BINARIES="horizon-server horizon-prepare horizon-client horizon-ctl"

COPIED=0
for bin in $BINARIES; do
    for src in "${BINARY_PATHS[@]}"; do
        if [ -f "$src/$bin" ]; then
            cp "$src/$bin" "$BINARIES_SRC/"
            chmod +x "$BINARIES_SRC/$bin"
            echo "  ✓ Copied $bin from $src"
            COPIED=$((COPIED+1))
            break
        fi
    done
    if [ ! -f "$BINARIES_SRC/$bin" ]; then
        echo "  ✗ $bin not found in any expected location"
    fi
done

if [ $COPIED -eq 0 ]; then
    echo ""
    echo "ERROR: No binaries found!"
    echo "Please ensure Horizon is installed from the official launcher."
    echo "Binaries expected in one of: ${BINARY_PATHS[*]}"
    exit 1
fi

echo ""
echo "=== Sync Complete ==="
echo "Binaries copied to: $BINARIES_SRC"
ls -la "$BINARIES_SRC"
