#!/bin/bash
# Install build dependencies
# Run on CachyOS/Arch-based system

# Use --needed to avoid reinstalling existing packages
# Use -S (not -Sy) to avoid partial upgrade issues
sudo pacman -S --needed \
    debootstrap \
    grub \
    libisoburn \
    squashfs-tools \
    fakeroot \
    rsync \
    qemu-system-x86 \
    mtools \
    debian-archive-keyring

# Clear package cache (optional - saves space)
# sudo pacman -Scc
