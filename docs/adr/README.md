# Architecture Decision Records

Short records of *why* things are the way they are (format: context → decision → consequences).
New decision = new file with the next number; old records are superseded, not edited.

| # | Decision | Status |
|---|---|---|
| [0001](0001-debian-minimal.md) | Debian 13 minimal, headless | accepted |
| [0002](0002-compose-per-stack.md) | One Docker Compose project per stack, one game server at a time | accepted |
| [0003](0003-on-demand-power.md) | On-demand power: Wake-on-LAN, idle shutdown, play phases | accepted |
| [0004](0004-ansible-provisioning.md) | Host configuration with Ansible from the desktop | accepted |
| [0005](0005-storage-layout.md) | SSD for system and state, HDD for share and backups | accepted, single disk for now |
| [0006](0006-remote-access.md) | No admin services on the internet; playit first | accepted, order of the options superseded by 0009 |
| [0007](0007-backups-restic.md) | Versioned backups with restic | accepted |
| [0008](0008-minecraft-fabric.md) | Minecraft on Fabric with server-side mods, version pinned | accepted |
| [0009](0009-oracle-gateway.md) | Free Oracle Cloud VPS as gateway, WireGuard + nftables | accepted, on hold (0010) |
| [0010](0010-playit-for-now.md) | playit.gg for friends until a VPS is available | accepted |
