# Hosting Plan: Horizon-Only or Multi-Engine?

This document compares two designs for a Minecraft hosting service built on
this project:

1. **Horizon-only**: the service runs only Rust Horizon servers.
2. **Every kind**: the service runs Rust Horizon, Java, and Bedrock servers,
   and it allows cracked (offline) clients.

It then recommends a phased plan based on engine adapters.

Status: design note. No code changes are made by this document.

Decision: start with Option A (Horizon-only). Refine it fully first. After
that, move to Option B (Java, Bedrock, cracked clients) with the phased
engine-adapter plan below.

## 1. What we have today

- A bootable Debian 12 live ISO that runs a Horizon server.
- Horizon is a Minecraft Java Edition 26.3 server rewritten in Rust.
  It is MIT licensed and ships no Minecraft files.
- Horizon already includes a supervisor (restart on crash, backups,
  updates with rollback), a web panel, a local control API (32 endpoints),
  a live event stream, a metrics endpoint, and an MCP server.
- Our VM wrapper runs the ISO in QEMU/KVM with a `persistence.img` disk for
  the world and config.
- Cracked clients work today: `online_mode = false` and `whitelist = false`.
- One real player joined and played. Multi-player load is not tested yet.

## 2. Option A: Horizon-only hosting

The service offers one product: a low-RAM Rust Horizon server.

### Pros

- We already have a working base. Time to first user is short.
- Horizon is native Rust, so RAM per player is lower than a Java server.
  This is a clear selling point.
- One control interface (Horizon's control API) covers status, players,
  bans, whitelist, config, console, backups, and updates.
- MIT license and no Mojang server files: fewer legal problems.
- Cracked clients already work.

### Cons

- Small market. Most Minecraft players, plugins, and mods use Java servers.
- Horizon is new. Some Java plugins and mods do not exist for it.
- No Bedrock clients and no cross-play.
- We depend on one upstream project for everything.

## 3. Option B: Every kind of Minecraft

The service offers Horizon (Rust), Java (Paper, Vanilla, Fabric), and Bedrock
servers, and allows cracked clients on each one.

### Extra work for each type

| Type | How to run it | Main extra work | Cracked clients |
|------|---------------|-----------------|-----------------|
| Horizon (Rust) | Current setup | Almost none | Yes, built in |
| Java (Paper/Vanilla/Fabric) | Java process and a server jar | Java updates, heap tuning, plugins, version updates, MSMP or RCON control | Yes, `online_mode=false` |
| Bedrock | PowerNukkitX, or Java with the Geyser plugin | UDP port 19132, different login, different world format | Yes, but weaker tool support |
| Cross-play | Java server plus Geyser | Version matching breaks often | Mixed |

Each row needs its own engine adapter: install, start, stop, config, status,
backup, and update. Each row also needs its own tests and bug fixing.

### Risks of cracked clients

- Anyone who knows the address can join under any name.
- A player can use the name of an operator and get admin rights.
- Public cracked servers get scanned and attacked fast.
- Offline mode on public Java or Bedrock servers raises legal questions
  under Mojang's terms. Horizon avoids most of this because it ships no
  Mojang code. Check the rules in your country before you sell cracked
  Java or Bedrock hosting.

## 4. Comparison

| Point | Horizon-only | Every kind |
|-------|--------------|------------|
| Time to first version | Short | Long (3–4 products at once) |
| Market size | Small | Large |
| RAM per player | Low | Higher (Java), medium (Bedrock) |
| Control interfaces to maintain | One | One per engine |
| Legal risk | Low | Medium to high (cracked Java/Bedrock) |
| Plugin and mod support | Limited | Java has the most |
| Bedrock and cross-play | No | Yes |
| Number of things that can break | Few | Many |

## 5. Recommendation: phased engine-adapter plan

Do not build all engines at the same time. Design the panel so it talks to an
**engine adapter**, not directly to one server type. Then add engines one by
one, starting with Horizon.

### Engine adapter interface (Rust trait)

The panel and orchestrator call the same small interface for every engine:

- `install(version)`: download and prepare the server files.
- `configure(settings)`: write the engine config from panel settings.
- `start()`: start the server process or VM.
- `stop()`: ask the server to stop cleanly, then force it after a timeout.
- `status()`: state, uptime, players, RAM, CPU, TPS.
- `backup()`: make and restore a backup.
- `update(version)`: move to a new version, with rollback.
- `command(text)`: send a console command.

The first adapter is `HorizonEngine`. It uses Horizon's control API.

### Phases

**Phase 1 - Horizon hosting only**
- Define the `Engine` trait and implement `HorizonEngine`.
- Make Horizon's control API reachable from the host in a safe way.
- Measure real RAM and TPS with 0, 1, and 4 players.
- Offer one product: "Rust Horizon server, low RAM, cracked OK".
- Get 5–10 real users and fix what breaks.

**Phase 2 - Add Java (Paper)**
- Implement `JavaEngine`: download the Paper jar, write `server.properties`,
  run it with a fixed Java heap, and control it with MSMP (Minecraft Server
  Management Protocol, JSON-RPC over WebSocket, in Java 1.21.9+) or RCON.
- Java is the main market: most players, plugins, and mods are here.
- The panel already exists, so this phase is mostly one new adapter.

**Phase 3 - Add Bedrock and cross-play**
- Implement `BedrockEngine` with PowerNukkitX or a similar server.
- Optional: a "Java + Geyser" option for cross-play.
- Expect more bugs and less control. Do this last.

**Phase 4 - Cracked / offline settings for all engines**
- Add a per-server "allow cracked clients" toggle in the panel.
- Show clear warnings in the panel and on signup.
- Turn the whitelist on by default for public servers.
- Add join rate limits and logs for suspicious name changes.
- Never put paid Java accounts and offline-mode players on the same server
  without a clear warning.

**Phase 5 - Follow upstream**
- Track Horizon releases. When Horizon ships MSMP, the controller can use
  it or keep using Horizon's own control API. Both work, and Horizon's own
  API is richer today.
- Do not rewrite Horizon features. Supervisor, backups, updates, and panel
  already exist.

## 6. Short answer

- **Short term:** Horizon-only. It is fast to ship and uses the work we
  already did.
- **Long term:** multi-engine. Java is the main product, and Bedrock is an
  add-on.
- **Cracked clients:** a per-server setting for all engines, not a reason to
  pick one engine. Default the whitelist on, and warn users about the risks.
