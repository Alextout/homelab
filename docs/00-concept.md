# 00 · Concept

> Unmarked statements are checked against a source. ●●○ = derived · ●○○ = unverified, check it.

## Goal

A retired HP ProDesk becomes an economical home server for Minecraft, Valheim, a small NAS and my own apps.
At the same time it is a learning project for my studies, documented as a Git repository.

## Usage model

| Mode | When | Behaviour |
|---|---|---|
| **On demand** | NAS, chat app, short sessions | `make wake`, powers itself off after 30 idle minutes |
| **Play phase** | 1–2 × per year, ~2 weeks, ≤ 6 players, all in Berlin | `make phase-start`: stays on, Minecraft pauses itself when empty; `make phase-end` afterwards |

Only one game server runs at a time (`make play GAME=minecraft|valheim`), which leaves plenty of the 16 GB free.

## Learning goals

Linux administration, Docker, networking and routing (NAT, tunnels, later WireGuard), backups and restore,
monitoring, infrastructure as code (Ansible, CI), and a cost/TCO comparison.

## Why not just a hosted server?

- Vanilla Minecraft with friends is also possible for free on the Hypixel SMP with VIP+ ●○○, but without plugins,
  without Valheim and on servers that are mostly not in Europe, so with noticeably higher ping ●○○.
- A rented game server costs a monthly fee (open item: compare current offers for 6 players).
- Own server: plugins and mods, Valheim, the NAS, low ping in Berlin and full control over the data.

## Costs

Electricity at **37.0 ct/kWh** ([BDEW average household price](https://www.bdew.de/service/daten-und-grafiken/bdew-strompreisanalyse/), 2026 so far, as of August 2026).
Power draw values are **estimates** ●○○ until measured with a plug-in meter (docs/01-hardware.md).

| Scenario | Runtime | Energy | Cost |
|---|---|---|---|
| Play phase, 2 weeks continuous, Ø 30 W | 336 h | ≈ 10 kWh | ≈ 3.70 € |
| Play phase, 2 weeks continuous, high load, Ø 50 W | 336 h | ≈ 17 kWh | ≈ 6.20 € |
| On demand, 2 h/day at Ø 35 W, otherwise off with WoL armed (≈ 1 W) | 730 h + 8030 h | ≈ 34 kWh | ≈ 12.40 €/year |
| Running all year, idle 20 W | 8760 h | ≈ 175 kWh | ≈ 65 €/year |

One-off: i7-4770 incl. spare cooler 20 €, CMOS battery ≈ 2 €, thermal paste and isopropanol a few euros,
16 GB DDR3 kit. Optional: SSD, larger HDD,
domain (a few euros per year), VPS (a few euros per month).

**Next step for the TCO analysis:** measure real power draw, then compare hardware + electricity + time against
rented game servers.
