#!/bin/bash
# Mount persistence overlay for Ventoy USB boot
# Place on USB as a second partition or use persistence.img

PERSISTENCE_IMG="/run/media/persistence.img"
MOUNT_POINT="/mnt/persistence"

# Check if persistence image exists
if [ -f "$PERSISTENCE_IMG" ] || [ -b "/dev/mmcblk0p2" ] || [ -b "/dev/sda2" ]; then
    mkdir -p "$MOUNT_POINT"
    
    if [ -f "$PERSISTENCE_IMG" ]; then
        mount -o loop "$PERSISTENCE_IMG" "$MOUNT_POINT" 2>/dev/null || true
    else
        # Try to mount the partition
        for part in /dev/mmcblk0p2 /dev/sda2; do
            if [ -b "$part" ]; then
                mount "$part" "$MOUNT_POINT" 2>/dev/null && break
            fi
        done
    fi
    
    echo "Persistence mounted at $MOUNT_POINT"
else
    echo "No persistence image found - data will be lost on reboot"
fi
