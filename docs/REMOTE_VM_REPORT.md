# Remote VM Report: Horizon Server and Public Access

Date: 25 December 2026

## Goal

Run the Horizon Minecraft server on a rented cloud VM and let friends join from the Internet.

- VM: `mcserver` on Zarbunex Cloud, plan `zbx-3` (Ubuntu, x86-64).
- The VM has no public IP and no port forwarding. It sits behind NAT on `10.10.10.122/24`. Its outbound address is `206.246.93.28`.
- Horizon listens on TCP port `25565`. Config file: `/var/lib/minecraft/server.toml`.
- `online_mode = false` and `whitelist = false`, so cracked clients can join.
- `pause-when-empty-seconds = 0`, so the server stays up when the last player leaves.

Admin access: `ssh -i ~/.ssh/id_ed25519 root@100.124.158.121` (over Tailscale).

## What we tried

| Method | Result | Notes |
|--------|--------|-------|
| Port forwarding / public IP | Not possible | The Zarbunex console has no public IP, no port forwarding and no tunnel option. |
| playit.gg agent | Does not work from the VM | The agent connects to playit with UDP on port `5525`. The VM sends packets to `209.25.141.1:5525` and `209.25.141.2:5525`, but no reply comes back. Agent version 2.1.1 (latest) fails with a timeout. UDP DNS to `8.8.8.8` and HTTPS to `playit.gg:443` work, so the VM network is not the whole problem. The agent has no TCP mode. |
| ngrok TCP tunnel | Blocked by card check | ngrok 3.39.17 is installed on the VM and the authtoken is saved. Starting a TCP tunnel fails with `ERR_NGROK_8013`: free accounts must add a credit or debit card before they can use TCP endpoints. |
| Tailscale share | Works | Friends install Tailscale and join `100.124.158.121:25565`. The VM link sometimes stops passing traffic until `tailscaled` restarts, so a watchdog now does that. |
| Pinggy free TCP tunnel | Works | No account and no card. One SSH command opens a public TCP address to `127.0.0.1:25565`. Tested with a Minecraft status request and a real player join. |

## How the public tunnel works now

Pinggy free gives a public address that lasts 60 minutes. When the session ends, the address changes.

A systemd service on the VM keeps the tunnel up and reconnects on its own:

- `/usr/local/sbin/mc-tunnel-pinggy.sh` - runs `ssh -p 443 -R0:127.0.0.1:25565 tcp@free.pinggy.io`, reads the public address from the output, saves it to `/run/mc-tunnel-address`, logs to `/var/log/mc-pinggy.log`, and reconnects after each session.
- `/etc/systemd/system/mc-tunnel.service` - runs the script, enabled at boot.
- Repo copies: `scripts/mc-tunnel-pinggy.sh`, `scripts/mc-tunnel.service`.

Friends add the address from `/run/mc-tunnel-address` (for example `tcp://xxxxx-206-246-93-28.run.pinggy-free.link:43935`) in Minecraft. They do not need Tailscale. The leading `tcp://` is only a label; type the host and port, like `xxxxx-206-246-93-28.run.pinggy-free.link:43935`.

Commands on the VM:

```bash
cat /run/mc-tunnel-address        # current public address
systemctl status mc-tunnel        # service state
tail -n 20 /var/log/mc-pinggy.log # tunnel log
systemctl restart mc-tunnel       # get a new address now
```

Because the free address changes each hour, tell your friends the new one, or use Pinggy Pro (paid) or a VPS for a fixed address.

## Fixed name with a free deSEC domain

Pinggy free gives no fixed address. A free DNS name in front of the tunnel gives a fixed name for friends:

1. Register a free account at `https://desec.io/signup` and choose "Register a new domain under dedyn.io". Pick a name like `myname.dedyn.io`. Confirm the email link.
2. Create an API token in the deSEC account page.
3. On the VM, write `/etc/mc-dns.conf` with `chmod 600`:

```bash
DESEC_TOKEN=your-token
MC_DOMAIN=myname.dedyn.io
```

4. The `mc-dns.timer` service runs `/usr/local/sbin/mc-dns-update.sh` every 5 minutes, and the tunnel script also calls it after each new address. The script sets the SRV record `_minecraft._tcp.<MC_DOMAIN>` to `0 0 <port> <pinggy host>.`

Friends type only `myname.dedyn.io` in Minecraft, with no port. The Minecraft client looks up the SRV record and connects to the current Pinggy host and port. The record has a 60-second TTL.

Repo copies: `scripts/mc-dns-update.sh`, `scripts/mc-dns.service`, `scripts/mc-dns.timer`.

## Tailscale watchdog

The Tailscale link from the VM to the laptop sometimes stalled until `tailscaled` restarted. A watchdog now checks every 30 seconds:

- `/usr/local/sbin/ts-watchdog.sh` - if an online, active peer has a `LastHandshake` older than 120 seconds, it restarts `tailscaled`. It waits 300 seconds between restarts. Log: `/var/log/ts-watchdog.log`.
- `/etc/systemd/system/ts-watchdog.service` and `ts-watchdog.timer` - run the script every 30 seconds. Enabled at boot.
- Repo copies: `scripts/ts-watchdog.sh`, `scripts/ts-watchdog.service`, `scripts/ts-watchdog.timer`.

## Security

With `online_mode = false` and `whitelist = false`, anyone who has the address can join under any name. Turn the whitelist on before sharing the address widely.

## VM renewal

The Zarbunex VM renewal costs 600 ZBX and was due on 30 December 2026. The balance was 50 ZBX at the time of this report. The server stops if the VM is not renewed.
