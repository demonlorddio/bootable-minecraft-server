# Bootable Horizon Minecraft Server

A bootable Debian 12 live ISO that runs the [Horizon](https://github.com/horizon-rust/horizon) Minecraft server on any x86-64 laptop or virtual machine. Horizon is a native Rust rewrite of Minecraft: Java Edition 26.3. It does not need Java.

The server runs on port `25565` and uses a separate ext4 disk labeled `MC_DATA` for the world, config, and logs.
You can boot the ISO from a Ventoy USB drive, or run it as a QEMU/KVM virtual machine on your own laptop.

## Status

- Tested in QEMU/KVM on Debian 12 with a real Minecraft client.
- A player joined, played, and got admin rights. See `CRACKED_PLAYERS.md` for cracked-client notes.
- Ventoy USB boot on real hardware is not tested yet.
- Public access without port forwarding: Tailscale share, or a free Pinggy TCP tunnel service (`docs/REMOTE_VM_REPORT.md`). Host-side playit.gg setup is included too.

## Features

- **Horizon Minecraft Server** - native Rust x86-64 server (no Java runtime) with the Horizon web panel.
- **Cracked/TLauncher support** - `online_mode = false` and `whitelist = false` by default.
- **Public access tunnels** - Tailscale, a free Pinggy TCP tunnel service, a host-side playit.gg setup script, and an ngrok option (ngrok TCP needs a card on free accounts).
- **Web management panel** - `http://127.0.0.1:8130` inside the guest.
- **Persistent storage** - 4 GB ext4 disk labeled `MC_DATA`.
- **Wi-Fi ready** - NetworkManager and firmware packages included.
- **Optional VM mode** - start and stop scripts for QEMU/KVM.

## Quick Start

### 1. Build the ISO (Debian/Ubuntu or Arch)

Debian/Ubuntu dependencies:

```bash
sudo apt-get install -y debootstrap debian-archive-keyring grub-common grub-pc-bin \
  grub-efi-amd64-bin xorriso squashfs-tools mtools rsync fakeroot \
  qemu-system-x86 qemu-utils ca-certificates curl
```

On CachyOS/Arch, use `scripts/install-build-deps.sh`.

Build the root filesystem, the ISO, and a fresh persistence disk:

```bash
sudo ./scripts/build-debian-base.sh
sudo ./scripts/create-bootable-iso.sh

# Fresh 4 GB persistence disk
truncate -s 4G persistence.img
mkfs.ext4 -q -F -L MC_DATA persistence.img
```

Outputs:

- `bootable-minecraft-server.iso` (about 724 MB)
- `persistence.img` (4 GB, label `MC_DATA`)

### 2. Run as a VM on your laptop

Needs `/dev/kvm` and `qemu-system-x86_64`. The VM uses 2 GB RAM, 2 vCPUs, and forwards TCP port 25565 to the host.

```bash
./scripts/run-vm-server.sh    # start and wait for "Done (...)"
./scripts/stop-vm-server.sh   # stop the VM
```

- Log: `vm/serial.log`
- Players on the same LAN join `YOUR_LAN_IP:25565`.
- Players on the host machine join `localhost:25565`.
- The VM keeps running after the script exits. It stops when you stop it or the host powers off.

The world and config live in `persistence.img`. If the VM is killed instead of stopped cleanly, run `e2fsck -f -y persistence.img` before you edit the disk offline.

### 3. Test the ISO

```bash
./scripts/test-vm.sh
```

This boots the ISO in QEMU and checks the serial log for the server ready message.

### 4. Ventoy USB

1. Install Ventoy on the USB drive.
2. Copy `bootable-minecraft-server.iso` to the USB drive.
3. Make an ext4 partition or disk labeled `MC_DATA` for the world and config.
4. Boot the laptop from Ventoy and select the ISO.

See `README_VENTOY.md` and `VENTOY_SETUP.md` for details.

## Scripts

| Script | Description |
|--------|-------------|
| `scripts/build-debian-base.sh` | Builds the Debian 12 root filesystem with Horizon |
| `scripts/create-bootable-iso.sh` | Builds the bootable GRUB ISO from the root filesystem |
| `scripts/test-vm.sh` | Boots the ISO in QEMU and checks that the server starts |
| `scripts/run-vm-server.sh` | Starts the VM server in the background and waits for ready |
| `scripts/stop-vm-server.sh` | Stops the VM server |
| `scripts/install-build-deps.sh` | Installs build dependencies on CachyOS/Arch |
| `scripts/sync-binaries.sh` | Copies Horizon binaries into `build-assets/` |
| `scripts/setup-playit.sh` | Sets up the playit.gg agent on the host for a local QEMU VM |
| `scripts/mc-tunnel-pinggy.sh` | Runs a free Pinggy TCP tunnel to port 25565 and reconnects on drop |
| `scripts/mc-tunnel.service` | systemd service for the Pinggy tunnel |
| `scripts/ts-watchdog.sh`, `scripts/ts-watchdog.*` | Restarts `tailscaled` when the Tailscale link stalls |
| `scripts/mc-dns-update.sh`, `scripts/mc-dns.*` | Point a fixed deSEC name at the current Pinggy tunnel with an SRV record |
| `scripts/quick-flash.sh`, `scripts/wipe-and-flash.sh` | Write the ISO to a USB drive |

## Configuration

The first boot seeds `/var/lib/minecraft/server.toml` from the ISO. After that, edit `/var/lib/minecraft/server.toml` on the `MC_DATA` disk (top level of `persistence.img`), not `server.properties`.

```toml
[server]
port = 25565
bind = ""                      # empty: listen on every address
motd = "A Minecraft Server"
max_players = 20
online_mode = false            # false allows cracked clients
whitelist = false              # false allows any name; true allows only listed players
enforce_whitelist = false
view_distance = 10

[world]
name = "HorizonWorld"
game_mode = "survival"
difficulty = "easy"
```

With `online_mode = false`, player names are not verified. Anyone who knows the address can join under any name, and admin rights attach to the name in `ops.json`.

Default settings in this repo use `online_mode = false` and `whitelist = false` for easy testing with cracked clients. Turn the whitelist on before you share a public address widely. To add a player to the whitelist, use the server console or `horizon-server --dir /var/lib/minecraft whitelist add NAME` inside the guest.

### Web panel

The Horizon panel runs at `http://127.0.0.1:8130` inside the guest. It accepts local connections only. Use `horizon-server panel` inside the guest to print a login link.

### playit.gg public access

Run the playit.gg agent on the host, not in the guest. The agent sends a public playit.gg address to `127.0.0.1:25565`, where the VM publishes the server.

1. Start the VM with `./scripts/run-vm-server.sh`.
2. Run the setup script:

```bash
./scripts/setup-playit.sh
```

3. Open the claim link that the script prints. Sign in to playit.gg and approve the agent.
4. Verify your email on playit.gg if the script asks for it.

The script saves the agent secret to `~/.config/playit_gg/playit.toml`, starts a user service named `playit.service`, and adds a Minecraft Java tunnel to `127.0.0.1:25565`. The guest also includes a playit agent, but it stays idle without a secret.

Some networks block UDP to playit's servers, and then the agent times out. If that happens, use the Pinggy tunnel below.

### Free public TCP tunnel (no account, no card)

For a remote VM with no public IP, a free Pinggy tunnel works over plain TCP on port 443. The helper script keeps it running, reconnects when the 60-minute session ends, and writes the current address to `/run/mc-tunnel-address`:

```bash
ssh -p 443 -R0:127.0.0.1:25565 tcp@free.pinggy.io
```

Install `scripts/mc-tunnel-pinggy.sh` as `/usr/local/sbin/mc-tunnel-pinggy.sh` and `scripts/mc-tunnel.service` in `/etc/systemd/system/`, then `systemctl enable --now mc-tunnel.service`. Friends join with the host and port from `/run/mc-tunnel-address`; the address changes each time the tunnel restarts.

The address changes, but the name can stay the same. Install `scripts/mc-dns-update.sh` as `/usr/local/sbin/mc-dns-update.sh` and `scripts/mc-dns.service` and `scripts/mc-dns.timer` in `/etc/systemd/system/`. Put a deSEC API token and a free `dedyn.io` name in `/etc/mc-dns.conf`:

```bash
DESEC_TOKEN=your-token
MC_DOMAIN=myname.dedyn.io
```

The script sets the SRV record `_minecraft._tcp.<MC_DOMAIN>` to the current Pinggy host and port. It runs after each tunnel start and every 5 minutes. Friends then type only `myname.dedyn.io` in Minecraft. Minecraft clients look up the SRV record and find the new port by themselves.

See `docs/REMOTE_VM_REPORT.md` for the full report: what we tried, why playit and ngrok TCP failed, and the Tailscale link watchdog (`scripts/ts-watchdog.*`).

## Directory Structure

```
├── build-assets/        # Horizon binaries and prepared game resources
├── docs/                # Architecture, cross-play, Geyser notes
├── iso/
│   └── rootfs/          # Source rootfs files used for the build
├── scripts/             # Build, test, and VM scripts
├── .github/             # CI workflow, contributing guide
├── bootable-minecraft-server.iso   # Build output (not tracked)
├── persistence.img                 # World/config disk (not tracked)
└── README.md
```

## Requirements

- **Guest**: x86-64 CPU, 2 GB RAM (tested with 2 GB), BIOS or UEFI
- **Build host**: Debian/Ubuntu or Arch-based Linux, root for the build scripts
- **VM mode**: `/dev/kvm` and QEMU
- **Ventoy**: GPT partition table on the USB drive
- **Game**: Minecraft: Java Edition 26.3 clients (Horizon implements that version natively)

## Documentation

- [REBUILD_GUIDE.md](REBUILD_GUIDE.md) - Build and rebuild steps
- [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) - Dependency details
- [README_VENTOY.md](README_VENTOY.md) - Ventoy setup
- [CRACKED_PLAYERS.md](CRACKED_PLAYERS.md) - Cracked client notes
- [GLOBAL_ACCESS.md](GLOBAL_ACCESS.md) - Public access notes
- [docs/REMOTE_VM_REPORT.md](docs/REMOTE_VM_REPORT.md) - Remote VM report: Horizon on a NAT-only cloud VM, Tailscale, playit, ngrok and Pinggy tunnel results
- [docs/HOSTING_PLAN.md](docs/HOSTING_PLAN.md) - Hosting service design: Horizon-only first, other engines later
- [docs/CROSS_PLAY.md](docs/CROSS_PLAY.md) - Cross-play notes (older notes; Bedrock needs Geyser, add later)

Older root-level planning docs (`BUILD.md`, `REBUILD_GUIDE.md`, `FINAL_*.md`, and similar) are historical. Some of them mention Alpine Linux, Java 25, or Minecraft JAR files. The current base is Debian 12, and Horizon is a native Rust program with no Java.

## GitHub Actions

The workflow in `.github/workflows/build.yml` builds the ISO and a 4 GB persistence image on pushes to `main` (and manual runs). Download both from the workflow run's Artifacts section.

## Contributing

1. Fork the repository and make a branch.
2. Run `bash -n scripts/*.sh` and test in QEMU.
3. Open a pull request. See `.github/CONTRIBUTING.md`.

## Credits

- [Horizon](https://github.com/horizon-rust/horizon) - Minecraft server
- [Debian](https://www.debian.org) - Base operating system
- [Ventoy](https://www.ventoy.net) - Bootable USB tool
- [playit.gg](https://playit.gg) - NAT traversal

## License

MIT - see [LICENSE](LICENSE).
