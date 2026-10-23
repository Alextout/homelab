# 0002 · One Docker Compose project per stack, no web panel

**Status:** accepted · 2026-10

## Context
Services have different lifecycles: the NAS runs whenever the server is on, Minecraft most of the time,
Valheim only from January, future game servers occasionally. Panels like Portainer or Pterodactyl/Pelican
would add a database, a web UI and their own update cycle.

## Decision
Every service lives in `stacks/<name>/` with its own `compose.yaml` and `.env`. Stacks are started and stopped
individually over SSH via the Makefile. Images are pinned to versions; Dependabot proposes updates as pull requests.

**Only one game server runs at a time**: `make play GAME=<name>` stops the other game stacks before starting the
chosen one. With 16 GB both would fit, but play phases are about one game anyway, and one server means more
headroom, less heat and less power.

## Consequences
- Starting Valheim cannot break Minecraft's configuration; a stack can be deleted by deleting one folder.
- The whole configuration is plain text in Git: reviewable, diffable, reproducible.
- No click-ops: changes happen in the repo, then `make up`.
- Every stack sets a `mem_limit`, so one server cannot starve the others.
- No graphical overview of containers; `make status`/`make ps` and Beszel cover that.
