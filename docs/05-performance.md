# 05 · Performance and lag

> ●●○ = derived · ●○○ = unverified, check it.

## The key metric: MSPT

Minecraft runs 20 ticks per second, so one tick may take at most 50 ms. MSPT (milliseconds per tick) shows how much
of that budget the server uses.

| MSPT | Meaning |
|---|---|
| < 30 ms | fine, plenty of headroom |
| 30–50 ms | still smooth, server well utilised |
| > 50 ms | TPS drop below 20, the game lags |

With 6 players on Fabric with Lithium, single-digit to low double-digit MSPT are expected ●○○. Short spikes happen mostly
while new chunks are generated, which is why the world is pre-generated.

## Tools

- **`tick query`** (vanilla): average MSPT and P50/P95/P99 of the last 100 ticks. From the desktop:
  `make mc CMD="tick query"`.
- **spark** (mod from `MC_MODRINTH_PROJECTS`): `/spark tps`, `/spark health`, `/spark ping`, `/spark profiler start` …
  `stop`. In game only: spark answers asynchronously, so over RCON (`make mc`) its output is lost.
- **Beszel** (`monitoring` stack): CPU, RAM, temperatures, disks and per-container usage at `http://homelab:8090`.
- `make status`, `sensors`, `docker stats` for a quick look.

## Is it the server, the connection or the PC?

| Symptom | Cause | Check |
|---|---|---|
| Everyone notices it at the same time (mobs jump, blocks reappear) | server lag | MSPT with `make mc CMD="tick query"` |
| Only one player rubber-bands | that player's connection | ping in the tab list |
| Only one player's picture stutters | low FPS on their PC | not the server |

## Pre-generate the world (Chunky)

Chunky is installed via `MC_MODRINTH_PROJECTS`. Generating 5000 blocks radius takes hours and a few GB ●○○:

```bash
make stay-awake                                   # idle shutdown would stop it otherwise
# in stacks/minecraft/.env: MC_PAUSE_WHEN_EMPTY_SECONDS=0 (no pause while nobody is online ●●○), then:
make restart STACK=minecraft
make mc CMD="chunky radius 5000"
make mc CMD="chunky start"
make mc CMD="chunky progress"
```

Afterwards set the pause back to 300, `make restart STACK=minecraft`, `make allow-sleep`.

## Load test

All players fly with elytras in different directions into unexplored terrain. If MSPT stay below 50 ms,
normal play is safe. Record the result in the README (Measurements).
