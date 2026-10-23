# 0004 · Host configuration with Ansible from the desktop

**Status:** accepted · 2026-10

## Context
The host needs a handful of settings beyond the OS install: Docker, SSH hardening, firewall, disk mounts,
Wake-on-LAN, idle shutdown. Done by hand, they are forgotten after a reinstall.

## Decision
The Ubuntu desktop is the Ansible control node. `make provision` applies four roles (`base`, `docker`, `storage`,
`power`) over SSH. Nothing extra runs on the server; Ansible is agentless. Everything that runs *in containers* stays
in Compose (ADR 0002); Ansible only manages the host.

## Consequences
- Reinstalling the server = Debian install + `make provision` + restore `/srv/appdata`.
- Changes are idempotent and reviewable in Git; CI runs `ansible-lint` with the `production` profile.
- Slightly more initial effort than a shell script, in exchange for a skill that transfers directly to real infrastructure.
