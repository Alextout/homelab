# 0010 · playit.gg for friends until a VPS is available

**Status:** accepted · 2026-10 · puts [0009](0009-oracle-gateway.md) on hold

> ●●○ = derived · ●○○ = unverified, check it.

## Context
ADR 0009 chose a free Oracle Cloud VM as gateway. Oracle's sign-up needs a credit card or a debit card that works
like one; PIN-only debit cards, virtual and prepaid cards are not accepted. The only card available is a V PAY
debit card, which has no card number for online payments ●●○. Azure for Students would work without a card, but the
friends should be able to join today.

The home connection is behind carrier-grade NAT: the Fritz!Box gets a WAN address from 100.64.0.0/10 (checked
2026-10-23). Incoming IPv4 connections never reach it, so port forwarding (docs/04, option 3) is impossible. Only a
tunnel that is opened from home works.

## Decision
- Friends join through a free **playit.gg** tunnel (`stacks/playit`, official agent image, pinned). The agent dials
  out, so no router port is opened, CGNAT does not matter and the home IP stays private.
- The gateway roles of ADR 0009 stay in the repository, tested statically, ready for any Ubuntu/Debian VPS
  (Oracle with a suitable card, Azure for Students, or a paid VPS).

## Consequences
- Free and set up in minutes; no own VPS to maintain.
- The address is a random playit address; an own domain needs playit Premium.
- Ping depends on the playit relay (anycast on the free plan) and has to be measured ●●○.
- Dependency on a third party; the routing/WireGuard learning goal moves to phase 5.
