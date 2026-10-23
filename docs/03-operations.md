# 03 · Operations

All commands run on the **desktop** inside the repo. `make` alone lists them.

## Daily use

```bash
make wake                         # boot the server, waits until SSH is up
make play GAME=minecraft          # sync config, stop the other game server, start this one
make status                       # uptime, containers, idle verdict
make mc CMD="list"                # Minecraft console (whitelist add <name>, op <name>, spark tps ...)
make logs STACK=minecraft
make shutdown                     # or simply leave: it powers off when idle
```

Non-game stacks (nas, chatapp, monitoring, playit) are started with `make up STACK=<name>`.
Containers use `restart: unless-stopped`: whatever was running at shutdown starts again after `make wake`;
a game server stopped by `make play` stays stopped.

## Two operating modes

**On demand (default).** `homelab-idle-check.timer` runs every 5 minutes and powers the server off after
**30 idle minutes** (not within the first 20 minutes after boot). Busy means: a connection on `22 445 8080 25565`
(TCP), traffic on `2456` (UDP), a running backup, or one of the flags below.

**Play phase.** For the 1–2 weeks a year when friends play at any time:

```bash
make phase-start     # server stays on, also across reboots
                     # Minecraft itself pauses ticking after 5 empty minutes (MC_PAUSE_WHEN_EMPTY_SECONDS)
make phase-end       # back to on-demand
```

Short exceptions: `make stay-awake` (until the next reboot, e.g. world pre-generation) and `make allow-sleep`.
Why it stayed on or went off: `ssh homelab 'journalctl -u homelab-idle-check --since today'`.
Ports and times: `ansible/group_vars/all.yml`, then `make provision`.

A mounted NAS share keeps an SMB connection open, so the server stays on while the share is mounted.

## Before and after a play phase

Before: `make wake`, `make pull STACK=<game>` (newer images, read the changelog), `make backup`,
whitelist complete?, `make play GAME=<game>`, `make up STACK=playit` (tunnel online in the playit dashboard?),
`make phase-start`.
After: `make phase-end`, `make down STACK=playit`, `make fetch-backups`, test a restore (below).
With an own VPS instead of playit (ADR 0009): VPS running?, `make tunnel` (handshake a few seconds old).

## NAS share

- Nautilus (Ubuntu): *Other Locations → Connect to Server* → `smb://homelab/nas`
- Mount on demand via fstab (desktop): `//homelab/nas /mnt/nas cifs credentials=/home/alex/.smb-homelab,uid=1000,noauto,x-systemd.automount,_netdev 0 0`
- Windows: `\\homelab\nas` (the server does not show up under "Network", type the path)
- macOS: Finder → Go → Connect to Server → `smb://homelab/nas`

## Backups

| What | How | Where | Retention |
|---|---|---|---|
| Minecraft world | `mc-backup` (restic), pauses saving via RCON, every 2 h while players are online | `/srv/storage/backups/minecraft` | 7 daily, 4 weekly |
| Valheim world | image backups (zip) + host restic | `/srv/storage/backups/valheim` → `restic-host` | 7 days / 7 daily, 4 weekly |
| Other container state (`/srv/appdata`) | `homelab-backup.timer`, daily, catches up at boot | `/srv/storage/restic-host` | 7 daily, 4 weekly |
| NAS share | **open**: second target, e.g. external disk | | |
| Configuration | this Git repository | GitHub | full history |

**One disk for now:** worlds and backups are on the same HDD, so a dead disk would take both.
`make fetch-backups` copies all (encrypted) backup repositories as a tar file to `~/homelab-backups` on the desktop.
Run it after every play phase and before big updates; delete old tar files now and then.
An encrypted off-site copy (e.g. cloud) is on the roadmap.
**Store both restic passwords in a password manager**: `MC_RESTIC_PASSWORD` from `stacks/minecraft/.env` and
`sudo cat /etc/homelab/restic-password` on the server.

### Restore Minecraft (test this once per phase)

```bash
make down STACK=minecraft
ssh homelab
sudo restic -r /srv/storage/backups/minecraft snapshots          # asks for MC_RESTIC_PASSWORD
sudo restic -r /srv/storage/backups/minecraft restore latest --target /srv/appdata/restore-mc
sudo mv /srv/appdata/minecraft /srv/appdata/minecraft.broken
sudo mv /srv/appdata/restore-mc/data /srv/appdata/minecraft      # snapshot paths start with /data
exit
make play GAME=minecraft
```

Server `.jar` files are excluded from the backup and are downloaded again at startup.

### Restore from the host repository

```bash
sudo restic -r /srv/storage/restic-host --password-file /etc/homelab/restic-password snapshots
sudo restic -r /srv/storage/restic-host --password-file /etc/homelab/restic-password \
  restore latest --target /tmp/restore --include /srv/appdata/chatapp
```

## Updates

- **OS:** security updates install automatically (`unattended-upgrades`), also after boot.
  Full upgrade now and then: `make provision`.
- **Images:** Dependabot opens a pull request when a pinned image has a new version. Read the changelog,
  merge, `git pull`, then `make update STACK=<name>`. Before every play phase at the latest.
- **Minecraft version:** `MC_VERSION` in `stacks/minecraft/.env`, then `make restart STACK=minecraft`.
  Back up first, worlds cannot be downgraded.

## Resource budget (16 GB RAM, one game server at a time)

| Stack | Memory limit | Ports |
|---|---|---|
| minecraft | 8 GB (6 GB heap) + 256 MB backup | 25565/tcp |
| valheim (instead of Minecraft) | 8 GB | 2456-2457/udp |
| nas | 256 MB | 445/tcp |
| chatapp | 256 MB | 8080/tcp |
| monitoring | 256 MB + 128 MB | 8090/tcp |
| playit | 128 MB | outbound only |

Limits are upper bounds, not reservations; the small services use far less ●●○. Only one game server runs at a
time (decision in ADR 0002), so there is several GB of headroom. Running both in parallel would also fit
technically: `make up STACK=valheim` instead of `make play`.

## Adding a new game server

1. `mkdir stacks/<game>` with `compose.yaml` and `.env.example` (copy the Valheim stack as a template).
2. Data under `${APPDATA_ROOT}/<game>`, backups under `${BACKUP_ROOT}/<game>`, set `mem_limit`.
3. Add it to `GAMES` in the Makefile and its port to `homelab_idle_tcp_ports` / `homelab_idle_udp_ports`,
   then `make provision`.
4. `make lint`, commit, `make play GAME=<game>`.
