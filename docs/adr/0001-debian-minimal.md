# 0001 · Debian 13 minimal, headless

**Status:** accepted · 2026-10

## Context
The PC came with Ubuntu 22.04 (desktop) preinstalled by the school. The server has no monitor in normal operation,
the RAM belongs to the game servers, and it should need as little maintenance as possible.
Options considered: Debian 13, Ubuntu Server LTS (the old plan), Alpine Linux.

| | Debian 13 netinst | Ubuntu Server LTS | Alpine |
|---|---|---|---|
| RAM idle incl. Docker | ≈ 250–350 MB ●●○ | a bit more (snapd and co.) ●●○ | ≈ 50 MB without Docker ●●○ |
| Init system | systemd | systemd | OpenRC: the systemd units of this repo would need rewriting |
| Release model | stable, slow, few surprises | LTS, 5 years | new release every 6 months, ~2 years support ●●○ |
| Documentation | huge | huge | smaller |

## Decision
Fresh install of **Debian 13 "trixie"** from the netinst image with only *SSH server* and *standard system
utilities*. No desktop, no extra services.

## Consequences
- The ~150 MB a smaller distribution would save are below 1 % of the 16 GB RAM; what matters is not running
  unneeded services.
- Same tooling as the Ubuntu desktop (apt, systemd), so knowledge transfers both ways.
- Docker comes from Docker's own repository, so the container stack stays current despite Debian's older packages.
- The Ansible roles still accept Ubuntu, so a switch would not require a rewrite.
