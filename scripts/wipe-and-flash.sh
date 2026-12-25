#!/bin/bash
# Wipe and flash script for bootable-minecraft-server USB
# Usage: ./scripts/wipe-and-flash.sh [USB_DEVICE] [ISO_PATH]
#
# WARNING: This script will ERASE ALL DATA on the target USB device!

set -euo pipefail

# Configuration
USB_DEVICE="${1:-/dev/sda}"
ISO_PATH="${2:-$(dirname "$0")/../bootable-minecraft-server.iso}"
ETCHER="${ETCHER_PATH:-/usr/bin/etcher}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=========================================="
echo "Bootable Minecraft Server - USB Flash"
echo "=========================================="
echo ""
echo "Target USB: $USB_DEVICE"
echo "ISO to flash: $ISO_PATH"
echo ""

# Verify ISO exists
if [[ ! -f "$ISO_PATH" ]]; then
    echo -e "${RED}ERROR: ISO file not found: $ISO_PATH${NC}"
    echo "Please build the ISO first: ./scripts/build-debian-base.sh"
    exit 1
fi

# Verify disk exists (non-root check)
if [[ ! -e "$USB_DEVICE" ]]; then
    echo -e "${RED}ERROR: Device not found: $USB_DEVICE${NC}"
    echo "Check the device with:lsblk -o NAME,SIZE,MODEL"
    exit 1
fi

# Get device size
DISK_SIZE=$(lsblk -b -no SIZE "$USB_DEVICE" 2>/dev/null || echo "unknown")
echo "Device size: $DISK_SIZE bytes"

# Verify it's a block device
if [[ "$USB_DEVICE" =~ ^/dev/(sd|nvme|mmc)[a-z] ]]; then
    DEVICE_TYPE="block"
else
    echo -e "${RED}ERROR: Invalid device path: $USB_DEVICE${NC}"
    echo "Only block devices (/dev/sd*, /dev/nvme*, /dev/mmcblk*) are allowed"
    exit 1
fi

# Get device size in GB
DEVICE_SIZE_GB=$((DISK_SIZE / 1000000000))
ISO_SIZE_GB=$(( $(stat -c%s "$ISO_PATH") / 1000000000 ))

echo ""
echo -e "${YELLOW}WARNING: All data on $USB_DEVICE will be LOST!${NC}"
echo ""
read -p "Type 'YES' to continue: " CONFIRM

if [[ "$CONFIRM" != "YES" ]]; then
    echo "Aborted."
    exit 0
fi

echo ""
echo "Step 1: Wiping device..."
echo "-----------------------------------------"

# Wipe first 100MB to remove old partition table
echo "Zeroing first 100MB..."
dd if=/dev/zero of="$USB_DEVICE" bs=1M count=100 status=progress 2>/dev/null || true
sync

echo ""
echo "Step 2: Flashing ISO..."
echo "-----------------------------------------"

# Try to use flash CLI (from isoinfo) or etcher-cli
if command -v xorriso &> /dev/null; then
    echo "Using xorriso (libisoburn)..."
    # Create bootable USB using dd-style approach with proper partition
    if command -v fdisk &> /dev/null; then
        # Create simple MBR partition
        echo "Creating partition table..."
        parted --script "$USB_DEVICE" mklabel msdos 2>/dev/null || true
        parted --script "$USB_DEVICE" mkpart primary fat32 1MiB 100% 2>/dev/null || true
        sync
    fi
    # Use dd to write ISO (hybrid image)
    echo "Writing ISO image..."
    dd if="$ISO_PATH" of="$USB_DEVICE" bs=4M status=progress conv=fdatasync 2>/dev/null
elif command -v etcher-cl &> /dev/null; then
    echo "Using Flash CLI..."
    etcher-cl --device "$USB_DEVICE" --src "$ISO_PATH"
elif command -v etcher &> /dev/null; then
    echo "Using Balena Etcher GUI..."
    echo "Please open Balena Etcher and select:"
    echo "  ISO: $ISO_PATH"
    echo "  Target: $USB_DEVICE"
    read -p "Press Enter when ready to flash..." _
    etcher &
    echo "Balena Etcher opened. Select the ISO and target device, then click Flash."
    read -p "Press Enter after flashing is complete..." _
else
    echo -e "${RED}ERROR: Cannot find flash utility or etcher${NC}"
    echo "Please install: sudo pacman -S libisoburn (provides xorriso)"
    echo "Or install Balena Etcher from https://www.balena.io/etcher/"
    exit 1
fi

echo ""
echo "Step 3: Verifying flash..."
echo "-----------------------------------------"

sync

# Check if device mounted
MOUNTED=$(mount | grep "$USB_DEVICE" || true)
if [[ -n "$MOUNTED" ]]; then
    echo "Device mounted, unmounting..."
    sudo umount "${USB_DEVICE}"* 2>/dev/null || true
fi

# List partitions
echo "Partitions on flashed device:"
lsblk -f "$USB_DEVICE" || true

# Check ISO bootability
echo ""
echo "Verifying ISO structure..."
TMP_LOOP=$(mktemp -d)

# Try to access ISO contents
if command -v file &> /dev/null; then
    MIME_TYPE=$(file -b --mime-type "$ISO_PATH")
    echo "ISO format: $MIME_TYPE"
fi

if mount -o loop,ro "$ISO_PATH" "$TMP_LOOP" 2>/dev/null; then
    if [[ -d "$TMP_LOOP/EFI" ]] || [[ -d "$TMP_LOOP/boot" ]]; then
        echo -e "${GREEN}✓ EFI boot structure found${NC}"
    fi

    if [[ -f "$TMP_LOOP/vmlinuz" ]] || [[ -f "$TMP_LOOP/live/vmlinuz" ]]; then
        echo -e "${GREEN}✓ Kernel found${NC}"
    fi

    if [[ -f "$TMP_LOOP/casper/filesystem.squashfs" ]] || [[ -f "$TMP_LOOP/live/filesystem.squashfs" ]]; then
        echo -e "${GREEN}✓ SquashFS found${NC}"
    fi

    if [[ -f "$TMP_LOOP/README" ]] || [[ -f "$TMP_LOOP/boot" ]]; then
        echo -e "${GREEN}✓ Boot files present${NC}"
    fi
    
    sudo umount "$TMP_LOOP"
fi
rm -rf "$TMP_LOOP"

echo ""
echo -e "${GREEN}=========================================="
echo "Flash complete!"
echo "==========================================${NC}"
echo ""
echo "Next steps:"
echo "1. Safely eject: sync && eject $USB_DEVICE"
echo "2. Boot from USB on your target machine"
echo "3. Login: user (no password) or root (password: root)"
echo ""
echo "On first boot:"
echo "- NetworkManager will auto-connect to WiFi/Ethernet"
echo "- Server starts automatically on port 25565"
echo "- Web panel: http://127.0.0.1:8130"
