# 0008 · Minecraft on Fabric with server-side mods, version pinned

**Status:** accepted · 2026-10

> ●●○ = derived · ●○○ = unverified, check it.

## Context
The friends want the newest Minecraft version with vanilla gameplay. Mods such as Distant Horizons (far view
distance) should be possible later. The first plan was Paper.

| | Vanilla | Paper | Fabric + Lithium |
|---|---|---|---|
| Game mechanics | the reference | changed in places: some duplication glitches and redstone details are fixed by default ●●○ | vanilla, Lithium aims to behave identically ●●○ |
| Performance | baseline | best ●●○ | close enough for ≤ 6 players ●○○ |
| Extensions | datapacks | server plugins | server- and client-side mods |
| New Minecraft releases | day one | often weeks later ●●○ | usually within days ●●○ |
| Distant Horizons server support | no | community plugin, latest build supports up to 26.2 ●●○ | the mod itself supports dedicated servers since 2.3.0 |

## Decision
- `TYPE: FABRIC` in the itzg image. Mods come from Modrinth via `MC_MODRINTH_PROJECTS`: `fabric-api` and `lithium`
  are required, `ferrite-core`, `chunky` and `spark` are optional (`?`), so a mod without a build for a new version
  never blocks the server.
- Only server-side mods, so friends join with an unmodded client. Client mods (Distant Horizons, Sodium, shaders)
  are their own choice.
- Version: on the very first start `MC_VERSION_FROM_MODS=true` picks the newest version all required mods support.
  Afterwards the version is pinned in `.env`. Raising it is a deliberate step: backup, change `MC_VERSION`, restart,
  and tell the friends to update their clients.

## Consequences
- No Paper plugins. Admin features that Paper plugins provide would need Fabric mods instead.
- spark is not bundled as with Paper, it is installed as a mod.
- Switching to Paper later is possible but needs the world's dimension folders moved (Paper stores Nether and End
  as separate worlds) ●●○.
- Fabric is also the base for later server-side additions: Distant Horizons (`distanthorizons?`), Geyser/Floodgate
  for Bedrock, a proxy-protocol mod when the VPS forwards players (04-remote-access.md).
