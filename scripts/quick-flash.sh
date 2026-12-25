#!/bin/bash
# Quick flash script - simpler alternative using dd
# Usage: ./scripts/quick-flash.sh /dev/sdX
#
# WARNING: This will ERASE ALL DATA on the target USB device!

set -euo pipefail

USB_DEVICE="${1:-/dev/sda}"

echo "=== Bootable Minecraft Server USB Flash ==="
echo "Target: $USB_DEVICE"
echo ""

# Verify device exists
if [[ ! -e "$USB_DEVICE" ]]; then
    echo "ERROR: Device not found: $USB_DEVICE"
    lsblk -o NAME,SIZE,MODEL
    exit 1
fi

echo "All data on $USB_DEVICE will be LOST!"
read -p "Type 'YES' to continue: " CONFIRM

if [[ "$CONFIRM" != "YES" ]]; then
    echo "Aborted."
    exit 0
fi

ISO_FILE="$(dirname "$0")/../bootable-minecraft-server.iso"

if [[ ! -f "$ISO_FILE" ]]; then
    echo "ERROR: ISO not found: $ISO_FILE"
    echo "Build it first: ./scripts/build-debian-base.sh"
    exit 1
fi

# Unmount if mounted
for PART in $(lsblk -rno MOUNTPOINT "$USB_DEVICE" 2>/dev/null || true); do
    [[ -n "$PART" ]] && sudo umount "$PART"
done

echo "Writing ISO to USB..."
sudo dd if="$ISO_FILE" of="$USB_DEVICE" bs=4M status=progress conv=fdatasync

echo "Syncing..."
sync

echo ""
echo "=== Flash Complete ==="
echo "Safe to eject: sync && eject $USB_DEVICE"
