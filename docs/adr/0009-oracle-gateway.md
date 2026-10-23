# 0009 · Free Oracle Cloud VPS as gateway, WireGuard + nftables

**Status:** accepted · 2026-10 · supersedes the order of the options in [0006](0006-remote-access.md) · **on hold**, see [0010](0010-playit-for-now.md)

> ●●○ = derived · ●○○ = unverified, check it.

## Context
Friends should join the game servers without learning my home IP. The connection may be DS-Lite (no incoming
IPv4). Budget: zero. Learning goal: routing, NAT and a VPN tunnel I configure myself.

| Option | Home IP hidden | Cost | Learning value |
|---|---|---|---|
| Port forwarding + DynDNS | no | free | low, and impossible with DS-Lite |
| playit.gg | yes | free, own domain only with Premium | low |
| Paid VPS (e.g. Hetzner CX23) | yes | about 6–7 €/month incl. IPv4 ●●○ | high |
| **Oracle Cloud Always Free** | yes | free: 2 AMD micro VMs, 10 TB outbound per month | high |
| Azure for Students | yes | 100 $ credit, then paid | high |

## Decision
- One Oracle **VM.Standard.E2.1.Micro** (1/8 OCPU, 1 GB RAM, 50 Mbit/s) in the home region Frankfurt, Ubuntu.
- `ansible/gateway.yml` configures it: role `base` without ufw, role `gateway` (nftables: DNAT of the game ports into
  the tunnel, masquerade, MSS clamping, everything else dropped), role `wireguard` on both ends. Each host creates
  its own private key; only public keys are exchanged.
- The homelab dials out to the VPS (`PersistentKeepalive`), so no router port is opened and DS-Lite does not matter.
- On the homelab, traffic from the tunnel may only reach the forwarded game ports (`DOCKER-USER` rules), so SMB and
  dashboards stay unreachable even from a compromised VPS.
- playit.gg stays as a fallback (`stacks/playit`).

## Consequences
- Free, but dependent on Oracle's free tier: Oracle cut the Ampere A1 allowance in June 2026 without an
  announcement, and may stop Always Free VMs that are idle for 7 days. Switching to any other Debian/Ubuntu VPS only
  changes `inventory.ini`.
- All players appear to come from `10.8.0.1` (masquerade). The whitelist works by name; IP bans do not. The PROXY
  protocol would fix that later.
- A detour Berlin → Frankfurt → Berlin adds a few milliseconds ●●○.
- The VPS is public: SSH there is key-only without root login, WireGuard does not answer unauthenticated packets ●●○.
- Creating the VM and its cloud firewall (security list) are still manual console steps; doing them as code
  (OCI CLI or Terraform) is on the roadmap.
