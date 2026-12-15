#!/bin/bash
# Build the base Debian rootfs for the Bootable Horizon Minecraft Server
# Run with sudo

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# === Paths ===
BUILD_ASSETS="$PROJECT_ROOT/build-assets"
BINARIES_SRC="$BUILD_ASSETS/binaries"
RESOURCES_SRC="$BUILD_ASSETS/resources"

# Target rootfs
DEBIAN_ROOTFS="$PROJECT_ROOT/iso/rootfs-debian"

# Configuration
DEBIAN_VERSION="bookworm"
ARCH="amd64"
MIRROR="https://deb.debian.org/debian"
MINECRAFT_USER="minecraft"

echo "========================================="
echo "Building Bootable Horizon Minecraft Server"
echo "========================================="
echo "Debian version: $DEBIAN_VERSION"
echo "Architecture: $ARCH"
echo "Rootfs target: $DEBIAN_ROOTFS"
echo ""

# === Step 0: Check prerequisites ===
echo "[0/10] Checking prerequisites..."
if [ ! -f "$BINARIES_SRC/horizon-server" ]; then
    echo "  ERROR: horizon-server binary not found in $BINARIES_SRC"
    echo "  Run: ./scripts/sync-binaries.sh"
    exit 1
fi

if [ ! -d "$RESOURCES_SRC" ] || [ ! -f "$RESOURCES_SRC/horizon-resources.json" ]; then
    echo "  ERROR: Resources not properly prepared in $RESOURCES_SRC"
    echo "  Run: horizon-prepare --prepare ..."
    exit 1
fi
echo "  ✓ Binaries found"
echo "  ✓ Resources found"

# === Step 1: Create fresh rootfs directory and bootstrap ===
echo "[1/10] Bootstrapping Debian $DEBIAN_VERSION..."
rm -rf "$DEBIAN_ROOTFS"
mkdir -p "$DEBIAN_ROOTFS"

# debootstrap of Arch-based hosts fails when pacman-conf reports several
# architectures (for example x86_64, x86_64_v2, x86_64_v3). Give it an explicit
# arch file in a temporary copy.
DEBOOTSTRAP_TMP=""
if command -v pacman-conf >/dev/null 2>&1 && [ ! -f /usr/share/debootstrap/arch ]; then
    DEBOOTSTRAP_TMP="$(mktemp -d)"
    cp -r /usr/share/debootstrap "$DEBOOTSTRAP_TMP/debootstrap"
    echo "amd64" > "$DEBOOTSTRAP_TMP/debootstrap/arch"
    export DEBOOTSTRAP_DIR="$DEBOOTSTRAP_TMP/debootstrap"
fi

debootstrap \
    --arch="$ARCH" \
    --variant=minbase \
    "$DEBIAN_VERSION" \
    "$DEBIAN_ROOTFS" \
    "$MIRROR"
[ -n "$DEBOOTSTRAP_TMP" ] && rm -rf "$DEBOOTSTRAP_TMP"

# === Step 2: Configure apt ===
echo "[2/10] Configuring apt..."
cat > "$DEBIAN_ROOTFS/etc/apt/sources.list" << EOF
deb $MIRROR $DEBIAN_VERSION main contrib non-free non-free-firmware
deb $MIRROR $DEBIAN_VERSION-updates main contrib non-free non-free-firmware
deb https://deb.debian.org/debian-security $DEBIAN_VERSION-security main contrib non-free non-free-firmware
EOF

# === Step 3: Install core packages ===
echo "[3/10] Installing core packages..."
# Unmount chroot mounts even when the script fails
cleanup_mounts() {
    umount "$DEBIAN_ROOTFS/dev/pts" 2>/dev/null || true
    umount "$DEBIAN_ROOTFS/dev" 2>/dev/null || true
    umount "$DEBIAN_ROOTFS/sys" 2>/dev/null || true
    umount "$DEBIAN_ROOTFS/proc" 2>/dev/null || true
    umount "$DEBIAN_ROOTFS/etc/resolv.conf" 2>/dev/null || true
}
trap cleanup_mounts EXIT

# Mount necessary filesystems for chroot
mount -t proc /proc "$DEBIAN_ROOTFS/proc" 2>/dev/null || true
mount -t sysfs /sys "$DEBIAN_ROOTFS/sys" 2>/dev/null || true
mount -t devtmpfs dev /dev "$DEBIAN_ROOTFS/dev" 2>/dev/null || true
mount -t devpts devpts /dev/pts "$DEBIAN_ROOTFS/dev/pts" 2>/dev/null || true
mount --bind /etc/resolv.conf "$DEBIAN_ROOTFS/etc/resolv.conf" 2>/dev/null || true

chroot "$DEBIAN_ROOTFS" /bin/bash << 'CHROOT_EOF'
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
    systemd \
    systemd-sysv \
    hostname \
    iproute2 \
    iputils-ping \
    net-tools \
    locales \
    ca-certificates \
    curl \
    wget \
    git \
    sudo \
    tzdata \
    locales-all \
    linux-image-amd64 \
    initramfs-tools \
    live-boot \
    live-config \
    live-config-systemd \
    live-boot-initramfs-tools \
    network-manager \
    wpasupplicant \
    firmware-iwlwifi \
    firmware-realtek \
    firmware-atheros \
    firmware-brcm80211 \
    firmware-misc-nonfree \
    nftables \
    iptables \
    openssh-server \
    systemd-timesyncd \
    libasound2 \
    libudev1 \
    rsync

# Install playit.gg agent for global access
# Use playit-cloud/playit-agent v2.1.0 (the correct repository)
curl -fL https://github.com/playit-cloud/playit-agent/releases/download/v2.1.0/playit-linux-amd64 -o /usr/local/bin/playit
chmod +x /usr/local/bin/playit

# Configure locale
echo "en_US.UTF-8 UTF-8" > /etc/locale.gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
locale-gen

# Enable services
systemctl enable systemd-timesyncd.service
systemctl enable NetworkManager.service
systemctl enable ssh.service
CHROOT_EOF

# === Step 3b: Build initramfs ===
echo "[3b/10] Building initramfs..."
chroot "$DEBIAN_ROOTFS" update-initramfs -u -k all

# Verify kernel and initrd exist
if ls "$DEBIAN_ROOTFS/boot/vmlinuz-"* 1>/dev/null 2>&1 && ls "$DEBIAN_ROOTFS/boot/initrd.img-"* 1>/dev/null 2>&1; then
    echo "  ✓ Kernel and initrd built successfully"
else
    echo "  ERROR: No kernel or initrd found in chroot"
    ls -la "$DEBIAN_ROOTFS/boot/" 2>/dev/null
    exit 1
fi

# Unmount
umount "$DEBIAN_ROOTFS/dev/pts" 2>/dev/null || true
umount "$DEBIAN_ROOTFS/dev" 2>/dev/null || true
umount "$DEBIAN_ROOTFS/sys" 2>/dev/null || true
umount "$DEBIAN_ROOTFS/proc" 2>/dev/null || true
umount "$DEBIAN_ROOTFS/etc/resolv.conf" 2>/dev/null || true

# === Step 4: Copy Horizon binaries and resources ===
echo "[4/10] Installing Horizon Minecraft server..."
mkdir -p "$DEBIAN_ROOTFS/opt/minecraft"
mkdir -p "$DEBIAN_ROOTFS/var/lib/minecraft"
mkdir -p "$DEBIAN_ROOTFS/var/log/minecraft"

# Copy binaries
if [ -d "$BINARIES_SRC" ]; then
    cp "$BINARIES_SRC/"* "$DEBIAN_ROOTFS/opt/minecraft/"
    chmod +x "$DEBIAN_ROOTFS/opt/minecraft/"*
    echo "  Copied binaries"
fi

# Copy resources (already structured as /opt/minecraft/resources/)
if [ -d "$RESOURCES_SRC" ]; then
    cp -r "$RESOURCES_SRC" "$DEBIAN_ROOTFS/opt/minecraft/resources"
    echo "  Copied resources"
fi

# Copy the valid config and EULA as seeds
if [ -f "$PROJECT_ROOT/iso/rootfs/var/lib/minecraft/server.toml" ]; then
    cp "$PROJECT_ROOT/iso/rootfs/var/lib/minecraft/server.toml" "$DEBIAN_ROOTFS/var/lib/minecraft/"
    echo "eula=true" > "$DEBIAN_ROOTFS/var/lib/minecraft/eula.txt"
    echo "  Copied valid server.toml and eula.txt"
fi

mkdir -p "$DEBIAN_ROOTFS/opt/minecraft/defaults"
cp "$DEBIAN_ROOTFS/var/lib/minecraft/server.toml" "$DEBIAN_ROOTFS/opt/minecraft/defaults/" 2>/dev/null || true

# === Step 5: Create Minecraft user ===
echo "[5/10] Creating minecraft user..."
chroot "$DEBIAN_ROOTFS" /bin/bash << 'CHROOT_EOF'
groupadd -r minecraft || true
useradd -r -g minecraft -d /var/lib/minecraft -s /bin/sh minecraft
CHROOT_EOF

# === Step 6: Set permissions ===
echo "[6/10] Setting permissions..."
# The host has no minecraft user, so use the numeric ids from the chroot
MC_UID=$(chroot "$DEBIAN_ROOTFS" id -u minecraft)
MC_GID=$(chroot "$DEBIAN_ROOTFS" id -g minecraft)
chown -R root:root "$DEBIAN_ROOTFS/opt/minecraft"
chown -R "$MC_UID:$MC_GID" "$DEBIAN_ROOTFS/var/lib/minecraft"
chown -R "$MC_UID:$MC_GID" "$DEBIAN_ROOTFS/var/log/minecraft"

# Set playit.gg ownership  
chown root:root "$DEBIAN_ROOTFS/usr/local/bin/playit" 2>/dev/null || true
chmod +x "$DEBIAN_ROOTFS/usr/local/bin/playit" 2>/dev/null || true

# Create playit systemd service (starts at boot, waits for user interaction)
cat > "$DEBIAN_ROOTFS/etc/systemd/system/playit.service" << 'PLAYIT_EOF'
[Unit]
Description=Playit.gg Tunnel Agent
After=network.target network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/playit
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
PLAYIT_EOF
echo "  Created playit systemd service"

# === Step 7: Create systemd service ===
echo "[7/10] Creating systemd service..."

# Create server unit with proper ordering
cat > "$DEBIAN_ROOTFS/etc/systemd/system/minecraft-server.service" << 'SERVICE_EOF'
[Unit]
Description=Horizon Minecraft Server
Documentation=https://playhorizon.dev
After=network.target network-online.target local-fs.target minecraft-firstboot.service
Wants=network-online.target minecraft-firstboot.service

[Service]
Type=simple
User=minecraft
Group=minecraft
WorkingDirectory=/var/lib/minecraft
ExecStart=/opt/minecraft/horizon-server run --dir /var/lib/minecraft
ExecStop=/opt/minecraft/horizon-server stop --dir /var/lib/minecraft
Restart=on-failure
RestartSec=10

# Security
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/var/lib/minecraft /var/log/minecraft
PrivateTmp=true

# Limits
LimitNOFILE=65536
TimeoutStopSec=180

[Install]
WantedBy=multi-user.target
SERVICE_EOF
echo "  Created server service file"

# Enable the service
chroot "$DEBIAN_ROOTFS" systemctl enable minecraft-server.service 2>/dev/null || true
chroot "$DEBIAN_ROOTFS" systemctl enable playit.service 2>/dev/null || true

# === Step 8: Create persistence fstab ===
echo "[8/10] Configuring persistence..."
cat > "$DEBIAN_ROOTFS/etc/fstab" << 'FSTAB_EOF'
LABEL=MC_DATA /var/lib/minecraft ext4 defaults,nofail,x-systemd.device-timeout=5 0 2
FSTAB_EOF

# === Step 9: Create first-boot seed script (without init call) ===
echo "[9/10] Creating first-boot script..."
mkdir -p "$DEBIAN_ROOTFS/usr/local/bin"

cat > "$DEBIAN_ROOTFS/usr/local/bin/minecraft-firstboot.sh" << 'BOOT_EOF'
#!/bin/bash
set -e

# Seed server.toml if it doesn't exist or is invalid
if [ ! -f /var/lib/minecraft/server.toml ] || ! grep -q "port.*=.*25565" /var/lib/minecraft/server.toml 2>/dev/null; then
    cp /opt/minecraft/defaults/server.toml /var/lib/minecraft/server.toml 2>/dev/null || true
    echo "eula=true" > /var/lib/minecraft/eula.txt
fi

# Ensure EULA is accepted
echo "eula=true" > /var/lib/minecraft/eula.txt

# Fix ownership after mount (in case persistence is used)
chown -R minecraft:minecraft /var/lib/minecraft 2>/dev/null || true

# Set final permissions
chown -R minecraft:minecraft /var/lib/minecraft

# Mark firstboot as complete
touch /var/lib/minecraft/.initialized

echo "First boot setup complete"
BOOT_EOF

chmod +x "$DEBIAN_ROOTFS/usr/local/bin/minecraft-firstboot.sh"

cat > "$DEBIAN_ROOTFS/etc/systemd/system/minecraft-firstboot.service" << 'SERVICE_EOF'
[Unit]
Description=Horizon Minecraft First Boot Setup
ConditionPathExists=!/var/lib/minecraft/.initialized
After=local-fs.target
Before=minecraft-server.service
Wants=minecraft-server.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/minecraft-firstboot.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
SERVICE_EOF

chroot "$DEBIAN_ROOTFS" systemctl enable minecraft-firstboot.service 2>/dev/null || true

# === Step 10: Copy kernel and prepare for ISO ===
echo "[10/10] Preparing for ISO build..."

# Create live directory BEFORE copying kernel
mkdir -p "$DEBIAN_ROOTFS/live"

# Copy kernel and initrd from the installed system
# Use nullglob pattern to find the first match
shopt -s nullglob
KERNEL_FILES=($DEBIAN_ROOTFS/boot/vmlinuz-*)
INITRD_FILES=($DEBIAN_ROOTFS/boot/initrd.img-*)
shopt -u nullglob

if [ ${#KERNEL_FILES[@]} -gt 0 ] && [ ${#INITRD_FILES[@]} -gt 0 ]; then
    cp "${KERNEL_FILES[0]}" "$DEBIAN_ROOTFS/live/vmlinuz"
    cp "${INITRD_FILES[0]}" "$DEBIAN_ROOTFS/live/initrd.img"
    echo "  Copied kernel and initrd from chroot"
else
    echo "  ERROR: No kernel or initrd found in chroot"
    ls -la "$DEBIAN_ROOTFS/boot/" 2>/dev/null
    exit 1
fi

# Create live configuration
cat > "$DEBIAN_ROOTFS/live/config" << 'LIVE_EOF'
boot=live components quiet splash
LIVE_EOF

echo ""
echo "=== Debian base build complete ==="
echo "Rootfs location: $DEBIAN_ROOTFS"
echo ""
echo "Next step: Run ./scripts/create-bootable-iso.sh"
