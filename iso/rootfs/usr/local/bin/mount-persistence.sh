#!/bin/bash
MOUNT_POINT="/mnt/persistence"
VAR_LIB="/var/lib/minecraft"

for part in /dev/mmcblk0p2 /dev/sda2; do
    if [ -b "$part" ]; then
        mkdir -p "$MOUNT_POINT"
        mount "$part" "$MOUNT_POINT" 2>/dev/null && {
            echo "Mounted persistence from $part"
            mount --bind "$MOUNT_POINT$VAR_LIB" "$VAR_LIB" 2>/dev/null || true
            exit 0
        }
    fi
done
echo "No persistence partition found"
