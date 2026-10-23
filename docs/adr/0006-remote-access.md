# 0006 · No admin services on the internet

**Status:** accepted · 2026-10 · the order of the options for friends is superseded by [0009](0009-oracle-gateway.md)

## Context
Friends should be able to join game servers. The connection may be DS-Lite (no incoming IPv4).
Ports published by Docker bypass `ufw`, because Docker writes its own iptables rules.

## Decision
- The router is the perimeter. Only game ports may ever be forwarded, never 22, 445 or 8090.
- `ufw` on the host denies incoming traffic except SSH from the LAN. It protects host services, not containers.
- Friends reach game servers via a playit.gg tunnel first (no open router port, works with DS-Lite), port forwarding
  with DynDNS as fallback, later an own VPS with WireGuard (04-remote-access.md). Tailscale is only for my own access.
- Every stack that is LAN-only is still reachable from the LAN; it must never be forwarded on the router.

## Consequences
- Exposure is controlled in one place (router), which is easy to audit.
- Remembering the ufw/Docker interaction is required: a new stack is LAN-visible as soon as it publishes a port.
- If a service ever has to be public (e.g. the chat app), it gets a reverse proxy with HTTPS first (roadmap).
