# Contributing to Bootable Horizon Minecraft Server

Thank you for your interest in contributing!

## Development Setup

```bash
# Clone
git clone https://github.com/demonlorddio/bootable-minecraft-server.git
cd bootable-minecraft-server

# Install dependencies (CachyOS/Arch)
./scripts/install-build-deps.sh

# Build and test
sudo ./scripts/build-debian-base.sh
sudo ./scripts/create-bootable-iso.sh
./scripts/test-vm.sh
```

For Debian/Ubuntu, install the packages listed in `README.md`.

## Making Changes

1. Fork the repository.
2. Create a feature branch: `git checkout -b feature/my-feature`.
3. Make your changes.
4. Run `bash -n scripts/*.sh` to check shell syntax.
5. Test the ISO with `./scripts/test-vm.sh`.
6. Commit, push, and open a pull request.

## Code Style

- Bash scripts: use `set -e` for error handling.
- Comments: explain why, not what.
- Keep big build outputs (`*.iso`, `*.img`, `vm/`, `iso/rootfs-debian/`) out of commits.

## Files to Include/Exclude

Include:

- `scripts/*.sh` - Build, test, and VM scripts
- `build-assets/` - Binaries, JARs, resources
- Documentation (`.md` files) and `.github/`

Exclude (ignored by `.gitignore`):

- `*.iso`, `*.img`, `persistence.img` - build artifacts
- `iso/rootfs-debian/`, `iso/work/` - created by the build
- `vm/` - VM pid and serial log
- `iso/minecraft-rootfs.tar.gz` - legacy large archive
- `.horizon/` - local data
