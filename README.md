# homelab

![CI](https://github.com/Alextout/homelab/actions/workflows/ci.yml/badge.svg)

An on-demand home server built from a refurbished 2013 office PC: NAS, Minecraft and Valheim servers and a hosting
target for my own apps, fully defined as code and controlled over SSH from my desktop.

The server is **not** running 24/7. It wakes up via Wake-on-LAN when I need it and powers itself off when nobody
has used it for 30 minutes. During play phases with friends (1–2 × a year, about two weeks) it stays on.
Background, usage model and costs: [docs/00-concept.md](docs/00-concept.md).

## Highlights

- **Infrastructure as code:** the host is configured by Ansible (`make provision`), every service is a Docker Compose stack. A reinstall takes one command plus a restore.
- **Energy-aware:** Wake-on-LAN + a custom idle detector (systemd timer, conntrack-based) that understands Docker's NAT ([ADR 0003](docs/adr/0003-on-demand-power.md)).
- **Lightweight:** headless Debian 13, no panels, one game server at a time, memory limits per stack, log rotation.
- **Safe by default:** key-only SSH, firewall, no admin service on the internet, whitelist. Friends reach the game ports through a tunnel that the homelab opens from inside (playit.gg now, [ADR 0010](docs/adr/0010-playit-for-now.md)), so the home router stays closed and the home IP private. An own gateway with WireGuard + nftables on a VPS is prepared as code ([ADR 0009](docs/adr/0009-oracle-gateway.md)).
- **Backups that count:** encrypted, versioned restic snapshots, catch-up after boot, a copy on a second device, documented and tested restores ([ADR 0007](docs/adr/0007-backups-restic.md)).
- **Maintained like a real project:** CI (shellcheck, yamllint, compose validation, ansible-lint `production`), pinned images with Dependabot updates, decisions recorded as [ADRs](docs/adr/).

## Architecture

```mermaid
flowchart LR
  desktop["Ubuntu desktop<br/>control node<br/>make · Ansible · SSH"]
  friends["Friends"]
  relay["playit.gg relay<br/>later: own VPS · WireGuard"]

  subgraph server["HP ProDesk 600 G1 SFF · Debian 13"]
    direction TB
    subgraph docker["Docker Compose stacks"]
      nas["nas<br/>Samba"]
      mc["minecraft<br/>Fabric + backups"]
      vh["valheim"]
      chat["chatapp<br/>Go backend"]
      mon["monitoring<br/>Beszel"]
    end
    idle["idle-check + backup timers<br/>auto power-off · restic"]
    hdd[("HDD<br/>OS · worlds · share · backups")]
  end

  desktop -- "Wake-on-LAN" --> server
  desktop -- "SSH · rsync · Ansible" --> server
  friends -- "game ports only" --> relay
  server -- "tunnel, opened from home" --> relay
```

## Hardware

| | |
|---|---|
| Base | HP ProDesk 600 G1 SFF (2013), received as a used school PC |
| CPU | Intel Core i7-4770 (4C/8T), upgraded from a 4th-gen Core i3 |
| RAM | 16 GB DDR3 (Kingston HyperX Fury 2 × 8 GB) |
| Storage | 500 GB HDD for now; SATA SSD for system and worlds planned |
| Network | Intel I217-LM 1 GbE, wired |

Refurbishment (BIOS update, CPU swap, thermal paste, BIOS settings for WoL) is documented in
[docs/01-hardware.md](docs/01-hardware.md).

## Services

| Stack | What | Port | Memory limit |
|---|---|---|---|
| [`nas`](stacks/nas/compose.yaml) | SMB share for the home network | 445/tcp | 256 MB |
| [`minecraft`](stacks/minecraft/compose.yaml) | Fabric with vanilla gameplay (Lithium, Chunky, spark), whitelist, pause when empty, restic world backups | 25565/tcp | 8 GB |
| [`valheim`](stacks/valheim/compose.yaml) | Valheim dedicated server (alternates with Minecraft) | 2456-2457/udp | 8 GB |
| [`chatapp`](stacks/chatapp/compose.yaml) | Backend of my chat app, image built by GitHub Actions | 8080/tcp | 256 MB |
| [`monitoring`](stacks/monitoring/compose.yaml) | Beszel: host and container metrics | 8090/tcp | 384 MB |
| [`playit`](stacks/playit/compose.yaml) | Tunnel for friends, no open router port, home IP private | – | 128 MB |

## Quick start

```bash
make provision                 # once: configure the freshly installed server
make up STACK=playit           # tunnel for friends (later: make gateway for an own VPS)
make wake                      # boot it via Wake-on-LAN
make play GAME=minecraft       # sync config, start one game server (stops the other)
make phase-start               # play phase: stays on until make phase-end
make status                    # containers + idle verdict
make                           # all commands
```

Full setup: [concept](docs/00-concept.md) → [hardware](docs/01-hardware.md) → [install & provisioning](docs/02-install.md) →
[operations](docs/03-operations.md) → [remote access](docs/04-remote-access.md) → [performance](docs/05-performance.md).

## Repository layout

```
ansible/          host configuration (homelab: base, docker, storage, backup, power; VPS: gateway, wireguard)
stacks/<name>/    one Docker Compose project per service + .env.example
scripts/          wake.sh (Wake-on-LAN), lint.sh (CI checks)
docs/             setup guides, ADRs, examples
Makefile          the control panel, runs on the desktop
CLAUDE.md         context for Claude Code (AI assistant used during setup)
```

Secrets live only in git-ignored `.env` files on the desktop and are synced to the server by `make deploy`.

## Measurements

| Metric | Value |
|---|---|
| Power off / idle / gaming | _todo_ |
| CPU temperature idle / 10 min full load | 33 °C / 86 °C (peak 88 °C), no throttling (stress-ng, 8 threads, stock HP cooler) |
| Wake → SSH ready | 53 s (HDD) |
| World pre-generation (Chunky, radius 3000) | ~11 chunks/s, limited by the HDD; MSPT meanwhile ≤ 1.5 ms (P99 ≤ 18 ms) |
| Ping in the LAN / through playit | 3–4 ms / ~20 ms (`/spark ping`: min 13, median 20, max 20) |
| Minecraft MSPT, 6 players, elytra load test | _todo_ |
| Electricity per play phase | _todo_ (estimate: 4–6 €) |

## Roadmap

**Phase 0 · Hardware**
- [x] Parts: i7-4770 (20 € incl. spare cooler), 16 GB DDR3 kit, thermal paste, isopropanol, LAN cable
- [x] BIOS update 02.57 → 02.78 with the old i3, new CMOS battery (CR2025)
- [x] i7-4770 with fresh thermal paste, 2 × 8 GB RAM in DIMM1 + DIMM3 (dual channel, 1600 MHz)
- [x] Stress test and temperatures: 10 min on all 8 threads, 86 °C, no throttling
- [ ] BIOS server settings ([docs/01](docs/01-hardware.md), step 6)
- [ ] SSD (later)

**Phase 1 · Base system**
- [x] Debian 13.7 netinst on the HDD (idle RAM after install: ~425 MB)
- [x] SSH key login, fixed IP (DHCP reservation)
- [x] `make provision` (ufw, unattended-upgrades, Docker)
- [x] Wake-on-LAN tested (53 s until SSH is ready)
- [ ] Idle shutdown tested: powers off by itself after 30 minutes without connections
- [ ] Power draw measured off, idle and under load

**Phase 2 · Minecraft**
- [ ] Fabric server with whitelist, version pinned, world pre-generated with Chunky
- [x] playit.gg tunnel for friends, tested from outside, ping measured
- [ ] Load test with all 6 players

**Phase 3 · Backups & monitoring**
- [ ] restic backups running, restore tested
- [ ] spark + Beszel, screenshots here

**Phase 4 · Valheim & NAS**
- [ ] Valheim stack (January 2027), `make play` switching
- [ ] Samba share, second copy of the share (external disk); HDD spindown once the SSD is the system disk

**Phase 5 · Learning extensions**
- [ ] Own VPS gateway with WireGuard + nftables (roles ready, `make gateway`), own domain with SRV record, VPS created as code
- [ ] Chat app deployed from GHCR
- [ ] Encrypted off-site copy of the worlds
- [ ] TCO analysis: own server vs. rented game servers

## License

[MIT](LICENSE)
