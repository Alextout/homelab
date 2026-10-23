# 0005 · SSD for system and state, HDD for share and backups

**Status:** accepted · 2026-10 · **for now single disk**: no SSD yet, everything below lives on the HDD; the paths
stay the same, only `homelab_data_disk_uuid` is empty. Until the SSD arrives, `make fetch-backups` keeps a copy of
all backups on the desktop.

## Context
The PC has one 3.5" bay (500 GB HDD from ~2015) and a free 2.5" bay. Minecraft benefits from fast random I/O.
Backups on the same disk as the data they protect are not backups.

## Decision

| Path | Disk | Content |
|---|---|---|
| `/` | SSD | Debian, Docker images |
| `/opt/homelab/stacks` | SSD | Compose files + `.env`, synced from the desktop (`make deploy`), disposable |
| `/srv/appdata/<stack>` | SSD | Container state: worlds, databases |
| `/srv/storage/nas` | HDD | SMB share |
| `/srv/storage/backups/<stack>` | HDD | Game world backups (Minecraft: restic repository) |
| `/srv/storage/restic-host` | HDD | restic repository of the host backup (ADR 0007) |

The HDD is mounted with `nofail`, so the server still boots if it fails.

## Consequences
- Configuration (Git, rsync) and state (`/srv/appdata`) are strictly separated: `rsync --delete` can never touch a world.
- A dead SSD loses no backups, a dead HDD loses no worlds.
- The NAS share itself has no second copy yet: next step is an external USB disk (3-2-1 rule, see roadmap).
- Without an SSD the same layout works on a single disk, only the separation of failure domains is lost.
