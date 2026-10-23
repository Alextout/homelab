# 0003 · On-demand power: Wake-on-LAN, idle shutdown and play phases

**Status:** accepted · 2026-10

## Context
The server is not needed 24/7. Most of the year it is used occasionally (NAS, chat app); 1–2 times per year there is
a play phase of about two weeks in which friends join at any time. Running around the clock costs electricity
(≈ 65 €/year at 20 W idle, docs/00-concept.md) and makes noise.

## Decision
- **On demand (default):** the desktop wakes the server with a magic packet (`make wake`); BIOS and `wol@.service`
  keep Wake-on-LAN armed. `homelab-idle-check.timer` checks every 5 minutes whether anything is in use:
  established TCP connections on watched ports, recent UDP flows on game ports (via conntrack, because Docker DNATs
  published ports into container namespaces where host-level `ss` cannot see them), a running backup, or a flag.
  After 30 idle minutes the server powers off.
- **Play phase:** `make phase-start` sets a persistent flag, the server stays on until `make phase-end`. Minecraft
  stops ticking on its own when nobody is online (`pause-when-empty-seconds`, native since 1.21.2, which replaced the
  image's older autopause).
- Containers use `restart: unless-stopped` and a `stop_grace_period`, so worlds are saved on power-off and the same
  services come back after the next wake.

## Consequences
- Outside play phases the server draws power only while in use (measured values: README).
- Outside play phases friends cannot join spontaneously; someone has to wake the server.
- The UDP check is a heuristic: very quiet clients might be missed. The 30-minute threshold makes this harmless.
- Long jobs without players (e.g. world pre-generation) need `make stay-awake`.
