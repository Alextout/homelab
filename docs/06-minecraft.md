# 06 · Running the Minecraft server

> ●●○ = derived · ●○○ = unverified, check it.

Fabric server with server-side mods only ([ADR 0008](adr/0008-minecraft-fabric.md)). Everything is controlled
from the desktop: settings live in `stacks/minecraft/.env`, the console is reached through `make mc`.
Settings from `.env` are written into `server.properties` on every start, so change them in `.env`, not on the server.

## Everyday

```bash
make wake                          # server on
make play GAME=minecraft           # sync config, start Minecraft (stops Valheim)
make phase-start                   # play phase: stays on until make phase-end
make mc-list                       # who is online, who is whitelisted
make mc CMD="tick query"           # tick times (MSPT); spark works in game: /spark tps
make logs STACK=minecraft          # live log, Ctrl+C to leave
```

Friends join with the playit address and the same Minecraft version as `MC_VERSION`.

## Players

| Task | Command |
|---|---|
| Add to whitelist | `make mc-add NAME=Steve` |
| Remove | `make mc-remove NAME=Steve` **and** delete the name from `MC_WHITELIST` in `.env` |
| Make operator | `make mc CMD="op Steve"` (permanent: add to `MC_OPS`) |
| Kick | `make mc CMD="kick Steve"` |

Names in `MC_WHITELIST` are merged into the whitelist on every start, so a name that is only removed with
`mc-remove` comes back after a restart.

## Settings

Change the value in `stacks/minecraft/.env`, then `make restart STACK=minecraft`.

| Variable | Values |
|---|---|
| `MC_DIFFICULTY` | `peaceful`, `easy`, `normal`, `hard` |
| `MC_MODE` | `survival`, `creative`, `adventure`, `spectator` |
| `MC_PVP` | `true`, `false` |
| `MC_MAX_PLAYERS`, `MC_VIEW_DISTANCE`, `MC_SIMULATION_DISTANCE` | numbers |
| `MC_MOTD` | text in the server list |
| `MC_PAUSE_WHEN_EMPTY_SECONDS` | `300` normally, `0` = never pause (e.g. while pre-generating) |

Game rules are stored in the world and set in the console, e.g. keep inventory on death:
`make mc CMD="gamerule keep_inventory true"`. Since 1.21.11 the rules have new names (`keepInventory` became
`minecraft:keep_inventory`); the `minecraft:` prefix can probably be left out ●●○. Tab completion in the game
shows the exact names.

## New world

Worlds are folders in `/srv/appdata/minecraft`. A new `MC_LEVEL` name creates a new world; nothing is deleted.

1. `make mc-backup`
2. In `.env`: `MC_LEVEL=world-2026-11` (any new name), optionally `MC_SEED=<seed>`
3. `make restart STACK=minecraft`, wait for `Done` in `make logs STACK=minecraft`

Back to the old world: set the old name again and restart. Whitelist and operators are server-wide and stay.
Old worlds are part of every backup; delete one only when you are sure:
`ssh -t homelab 'sudo rm -rf /srv/appdata/minecraft/<old name>'`.

## Mods

Mods come from [Modrinth](https://modrinth.com) through `MC_MODRINTH_PROJECTS` (comma-separated slugs).

1. Find the mod on Modrinth. The slug is the part after `/mod/` in the address.
2. Check two things on the mod page: a **Fabric** build for your **Minecraft version**, and the environment.
   *Server-side* mods need nothing on the players' side. Mods required on **client and server** (new blocks, items,
   mobs) have to be installed by every player in the same version, which turns the server into a modpack.
3. Append the slug to `MC_MODRINTH_PROJECTS`. Write `slug?` to make it optional: without a build for the version the
   server starts without it. Data packs work the same way: `datapack:<slug>`.
4. `make restart STACK=minecraft`, then check the log for `Loading N mods`.

Removing a slug from the list removes the mod at the next start. Mod settings are files in
`/srv/appdata/minecraft/config/` (`ssh homelab`, `nano`, then restart).
At every start the newest build of each mod for the pinned Minecraft version is downloaded ●●○.

Client-side mods (Sodium, Distant Horizons, shaders, minimaps) are each player's own choice: Fabric for the
same Minecraft version, e.g. via the Modrinth App ●●○.

## Minecraft version update

1. `make mc-backup`, wait until the snapshot appears in `make mc-snapshots`
2. Check on Modrinth that `fabric-api` and `lithium` have builds for the new version
3. `MC_VERSION=<new>` in `.env`, `make restart STACK=minecraft`
4. Tell the friends to update. A world cannot go back to an older version.

## Backups

- Automatic every 2 hours while players are online, 7 daily and 4 weekly kept.
- Now: `make mc-backup`. List: `make mc-snapshots`.
- Restore: [03-operations.md, "Restore Minecraft"](03-operations.md#restore-minecraft-test-this-once-per-phase).
  The password is `MC_RESTIC_PASSWORD` (password manager).

## When something does not work

| Symptom | Check |
|---|---|
| "Connection refused" / timeout | `make status`: is `mc` up? Is the playit agent online in the dashboard? |
| "You are not white-listed" | `make mc-add NAME=…`, exact Java profile name |
| "Outdated client/server" | the player's version must equal `MC_VERSION` |
| Lag | `make mc CMD="tick query"`; new terrain is slow on this hardware (≈ 11 chunks/s), pre-generate with Chunky (05-performance.md) |
| Server does not start after a mod change | `make logs STACK=minecraft`, remove the last added slug |
