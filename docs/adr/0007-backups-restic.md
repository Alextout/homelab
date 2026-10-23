# 0007 · Versioned backups with restic

**Status:** accepted · 2026-10

## Context
Game worlds are the only data that cannot be recreated. A copy of a running Minecraft world can be inconsistent
unless saving is paused. The server is often off, so cron jobs at fixed times would be missed.

## Decision
- **Minecraft:** the `mc-backup` companion container uses restic (`BACKUP_METHOD=restic`), pauses saving via RCON
  during the snapshot and writes to its own repository on the HDD. It only backs up while players are online.
- **Everything else:** `homelab-backup.service` (Ansible role `backup`) backs up `/srv/appdata` (without Minecraft
  and re-downloadable game binaries) and the Valheim image backups into `/srv/storage/restic-host`.
  The systemd timer is `Persistent=`, so a missed daily run happens at the next boot.
- Retention for both: 7 daily, 4 weekly. Repository passwords are generated/stored outside Git.
- Configuration is not backed up by restic: it lives in Git.

## Consequences
- Deduplicated, encrypted, versioned snapshots: frequent backups cost little space.
- Both repositories are on the server's disk, which is currently also the system disk. `make fetch-backups`
  streams them as one tar file to the desktop (encrypted, so safe to keep anywhere): the second copy on another
  device. Next steps: second target for the NAS share and an encrypted off-site copy of the worlds (roadmap).
- A backup only counts once a restore was tested (03-operations.md); this is part of every play phase.
- Losing a restic password means losing that repository: both belong in a password manager.
