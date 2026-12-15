#!/bin/bash
# Virtual testing script for Bootable Horizon Minecraft Server
# Tests the rootfs without needing a physical USB drive

set -e

ROOTFS="/home/dio/bootable-minecraft-server/iso/rootfs"
QEMU_IMG="/usr/bin/qemu-system-x86_64"

echo "========================================="
echo "Virtual Testing: Bootable Horizon Server"
echo "========================================="
echo ""

# Check if QEMU is available
if ! command -v $QEMU_IMG &> /dev/null; then
    echo "❌ QEMU not found. Installing..."
    # Try to install
    if command -v pacman &> /dev/null; then
        sudo pacman -S --needed qemu-system-x86 2>/dev/null || echo "Could not install qemu"
    fi
fi

# Check tools availability
echo "🔧 Checking available tools..."
java -version 2>&1 | head -1
which qemu-img 2>/dev/null || echo "qemu-img not found"
which xorriso 2>/dev/null || echo "xorriso not found"

echo ""
echo "📋 Testing 1: Root Filesystem Structure"
echo "----------------------------------------"

# Test if rootfs has required directories
REQUIRED_DIRS=("opt/minecraft" "var/lib/minecraft" "etc/minecraft" "usr/local/bin")
for dir in "${REQUIRED_DIRS[@]}"; do
    if [ -d "$ROOTFS/$dir" ]; then
        echo "  ✓ $dir exists"
    else
        echo "  ✗ $dir missing"
    fi
done

echo ""
echo "🋋 Testing 2: Horizon Binaries"
echo "----------------------------------------"

# Check horizon binaries
HORIZON_BINS=("horizon-server" "horizon-ctl" "horizon-prepare")
for bin in "${HORIZON_BINS[@]}"; do
    if [ -f "$ROOTFS/opt/minecraft/$bin" ]; then
        size=$(ls -lh "$ROOTFS/opt/minecraft/$bin" | awk '{print $5}')
        echo "  ✓ $bin ($size)"
    else
        echo "  ✗ $bin missing"
    fi
done

echo ""
echo "📁 Testing 3: Minecraft JAR Files"
echo "----------------------------------------"

# Check JAR files
JAR_FILES=("server-game.jar" "client.jar" "server.jar")
for jar in "${JAR_FILES[@]}"; do
    if [ -f "$ROOTFS/opt/minecraft/jars/$jar" ]; then
        size=$(ls -lh "$ROOTFS/opt/minecraft/jars/$jar" | awk '{print $5}')
        echo "  ✓ $jar ($size)"
    else
        echo "  ✗ $jar missing (placeholder)"
    fi
done

echo ""
echo "⚙️ Testing 4: Configuration Files"
echo "----------------------------------------"

# Check config files
if [ -f "$ROOTFS/etc/minecraft/server.toml" ]; then
    echo "  ✓ server.toml present"
    grep "online_mode" "$ROOTFS/etc/minecraft/server.toml" && echo "    online_mode setting: $(grep "online_mode" "$ROOTFS/etc/minecraft/server.toml")"
else
    echo "  ✗ server.toml missing"
fi

if [ -f "$ROOTFS/var/lib/minecraft/eula.txt" ]; then
    echo "  ✓ eula.txt present"
    cat "$ROOTFS/var/lib/minecraft/eula.txt"
else
    echo "  ✗ eula.txt missing"
fi

if [ -f "$ROOTFS/usr/local/bin/start-server.sh" ]; then
    echo "  ✓ start-server.sh present"
else
    echo "  ✗ start-server.sh missing"
fi

echo ""
echo "🧪 Testing 5: Server Initialization Test"
echo "----------------------------------------"

# Test if horizon-server init command works (dry run)
if [ -f "$ROOTFS/opt/minecraft/horizon-server" ]; then
    echo "  Attempting horizon-server init --help..."
    $ROOTFS/opt/minecraft/horizon-server init --help 2>&1 | head -5 || echo "  (Init help check completed)"
fi

echo ""
echo "🌐 Testing 6: Network Configuration"
echo "----------------------------------------"

# Check server config network settings
if [ -f "$ROOTFS/etc/minecraft/server.toml" ]; then
    host_value=$(grep "host" "$ROOTFS/etc/minecraft/server.toml" | cut -d'=' -f2 | tr -d ' ')
    online_value=$(grep "online_mode" "$ROOTFS/etc/minecraft/server.toml" | cut -d'=' -f2 | tr -d ' ')
    port_value=$(grep "port" "$ROOTFS/etc/minecraft/server.toml" | cut -d'=' -f2 | tr -d ' ')
    
    echo "  host: $host_value"
    echo "  online_mode: $online_value"
    echo "  port: $port_value"
    
    if [ "$online_value" = " false" ] || [ "$online_value" = "false" ]; then
        echo "  ✅ Cracked/tlauncher players ENABLED"
    else
        echo "  ⚠️ Cracked players DISABLED (set online_mode=true)"
    fi
fi

echo ""
echo "💾 Testing 7: Persistence Image"
echo "----------------------------------------"

if [ -f "/home/dio/bootable-minecraft-server/persistence.img" ]; then
    echo "  ✓ persistence.img exists (4GB)"
    echo "  Size: $(ls -lh /home/dio/bootable-minecraft-server/persistence.img | awk '{print $5}')"
else
    echo "  ✗ persistence.img not found"
    echo "  Run: dd if=/dev/zero of=persistence.img bs=1M count=4096 mkfs.ext4 -F persistence.img"
fi

echo ""
echo "========================================="
echo "Testing Complete"
echo "========================================="
echo ""
echo "💡 Next Steps for Virtual Testing:"
echo "  1. Run: qemu-system-x86_64 -m 2G -cdrom alpine.iso -boot d"
echo "  2. Or extract rootfs and test commands manually"
echo "  3. Use start-server.sh to initialize and start server"
echo ""
