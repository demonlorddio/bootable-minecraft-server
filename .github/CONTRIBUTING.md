# Contributing to Bootable Horizon Minecraft Server

Thank you for your interest in contributing!

## Development Setup

```bash
# Clone and install dependencies
git clone https://github.com/your-username/bootable-minecraft-server.git
cd bootable-minecraft-server
sudo pacman -S --needed debootstrap grub libisoburn squashfs-tools fakeroot rsync qemu-system-x86 mtools

# Build and test
sudo ./scripts/build-debian-base.sh
sudo ./scripts/create-bootable-iso.sh
./scripts/test-vm.sh
```

## Making Changes

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Make your changes
4. Run `bash -n scripts/*.sh` to verify syntax
5. Commit: `git commit -m "Add my feature"`
6. Push: `git push origin feature/my-feature`
7. Submit pull request

## Code Style

- Bash scripts: Use `set -e` for error handling
- Functions: Use lowercase with hyphens
- Comments: Explain "why", not "what"

## Files to Include/Exclude

Include:
- `scripts/*.sh` - Build and test scripts
- `build-assets/` - Binaries, JARs, resources
- `REBUILD_GUIDE.md` - Documentation
- `.github/workflows/` - CI configuration

Exclude (in .gitignore):
- `*.iso`, `*.img` - Large build artifacts
- `iso/rootfs-debian/` - Created by build
- `.horizon/` - Local data
