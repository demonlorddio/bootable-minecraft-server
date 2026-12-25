#!/bin/bash
# Create a bootable Debian live ISO for Horizon Minecraft Server
# Run with sudo

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

DEBIAN_ROOTFS="$PROJECT_ROOT/iso/rootfs-debian"
ISO_WORK="$PROJECT_ROOT/iso/work"
ISO_OUTPUT="$PROJECT_ROOT/bootable-minecraft-server.iso"
PERSISTENCE_IMG="$PROJECT_ROOT/persistence.img"

echo "========================================="
echo "Creating Bootable ISO"
echo "========================================="

# Check if rootfs exists
if [ ! -d "$DEBIAN_ROOTFS" ]; then
    echo ""
    echo "❌ Debian rootfs not found at: $DEBIAN_ROOTFS"
    echo "   Run ./build-debian-base.sh first"
    exit 1
fi

# Create working directory
rm -rf "$ISO_WORK"
mkdir -p "$ISO_WORK/live"

# Step 1: Create squashfs
echo "[1/4] Creating squashfs image..."
mksquashfs "$DEBIAN_ROOTFS" "$ISO_WORK/live/filesystem.squashfs" \
    -comp xz \
    -Xbcj x86 \
    -noappend \
    -no-exports \
    -no-xattrs

echo "  Squashfs created: $(du -h $ISO_WORK/live/filesystem.squashfs | cut -f1)"

# Step 2: Copy kernel and initrd
echo "[2/4] Setting up kernel and initrd..."
if [ -f "$DEBIAN_ROOTFS/live/vmlinuz" ]; then
    cp "$DEBIAN_ROOTFS/live/vmlinuz" "$ISO_WORK/live/"
    echo "  Copied vmlinuz"
fi

if [ -f "$DEBIAN_ROOTFS/live/initrd.img" ]; then
    cp "$DEBIAN_ROOTFS/live/initrd.img" "$ISO_WORK/live/"
    echo "  Copied initrd.img"
fi

# Step 3: Get Debian version for GRUB
DEBIAN_VERSION=$(grep '^ID=' "$DEBIAN_ROOTFS/etc/os-release" 2>/dev/null | cut -d= -f2 | tr -d '"')
if [ -z "$DEBIAN_VERSION" ]; then
    DEBIAN_VERSION="bookworm"
fi

# Step 4: Create ISO with GRUB
echo "[3/4] Creating GRUB configuration..."
mkdir -p "$ISO_WORK/boot/grub"

# Note: Removed 'quiet' parameter to show console output for debugging
cat > "$ISO_WORK/boot/grub/grub.cfg" << 'GRUB_CONFIG'
set timeout=10
set default=0

menuentry "Boot Horizon Minecraft Server" {
    linux /live/vmlinuz boot=live components noautologin loglevel=3 console=ttyS0 systemd.show_status=1 systemd.journald.forward_to_console=1
    initrd /live/initrd.img
}

menuentry "Boot Horizon Minecraft Server (Safe Mode)" {
    linux /live/vmlinuz boot=live mem=2G components noautologin loglevel=3 console=ttyS0 systemd.show_status=1 systemd.journald.forward_to_console=1
    initrd /live/initrd.img
}

menuentry "Boot Horizon Minecraft Server (Debug)" {
    linux /live/vmlinuz boot=live debug components noautologin loglevel=3 console=ttyS0 systemd.show_status=1 systemd.journald.forward_to_console=1
    initrd /live/initrd.img
}
GRUB_CONFIG

echo "[4/4] Creating ISO..."
# Use grub-mkrescue for proper hybrid ISO (BIOS + EFI)
grub-mkrescue \
    -o "$ISO_OUTPUT" \
    -R -J \
    "$ISO_WORK"

echo ""
echo "=== ISO Creation Complete ==="
echo "Output: $ISO_OUTPUT"
echo ""

# Verify
if [ -f "$ISO_OUTPUT" ]; then
    SIZE=$(ls -lh "$ISO_OUTPUT" | awk '{print $5}')
    echo "ISO size: $SIZE"
fi

if [ -f "$PERSISTENCE_IMG" ]; then
    PERS_SIZE=$(ls -lh "$PERSISTENCE_IMG" | awk '{print $5}')
    echo "Persistence image: $PERSISTENCE_IMG ($PERS_SIZE)"
fi
