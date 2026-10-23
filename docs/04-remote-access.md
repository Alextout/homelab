# 04 · Remote access

> ●●○ = derived · ●○○ = unverified, check it.

Rule: **admin and file services never face the internet.** SSH (22), SMB (445), the chat app (8080) and dashboards
(8090) stay LAN-only. Only game ports may be reachable from outside, and only during play phases.

| Game | Ports |
|---|---|
| Minecraft Java | 25565/tcp |
| Valheim | 2456-2457/udp, plus 2458/udp only with crossplay (`VALHEIM_CROSSPLAY=true`) |
| Minecraft Bedrock via Geyser (optional) | 19132/udp |

## Step 1: do you have a public IPv4 address?

Many German cable and fibre connections use **DS-Lite**: the IPv4 address is shared with other customers (CGNAT)
and incoming IPv4 connections are impossible. Fritz!Box → *Internet → Online Monitor*: if it says "DS-Lite",
or the IPv4 address shown there differs from <https://ifconfig.me>, only options 1 and 3 work.

## Step 2: the options, in this order

| # | Option | Home IP visible | Ping in Berlin | Works with DS-Lite | Cost |
|---|---|---|---|---|---|
| 1 | **playit.gg tunnel** (start here) | no | slightly higher, detour via relay ●●○ | yes | free (custom domain extra) |
| 2 | Port forwarding + DynDNS (fallback) | yes | lowest | no | free |
| 3 | Own VPS + WireGuard (learning stage) | no | a few ms more with a VPS in Germany ●●○ | yes | a few €/month |

Tailscale is **not** an option for the friends (everyone would need the app), but it is handy for yourself, see below.

### 1 · playit.gg

The tunnel is opened from the server to the outside, so no port is open on the router.

1. Account on playit.gg → *Add agent → Docker*, copy the secret key.
2. `cp stacks/playit/.env.example stacks/playit/.env`, paste the key, `make up STACK=playit`.
3. In the playit dashboard create a tunnel: *Minecraft Java* → `127.0.0.1:25565`, or UDP → `127.0.0.1:2456`
   for Valheim. Friends connect to the address playit shows.
4. Some providers block the free playit addresses ●○○; a custom domain on playit costs extra.

### 2 · Port forwarding + DynDNS

Fritz!Box: *Internet → Permit Access → Port Sharing*, device `homelab`, open only the game ports of the running game.
Give friends a DynDNS name (MyFRITZ or DuckDNS) instead of the changing IP. Keep the whitelist on, bots scan for open
Minecraft servers.

### 3 · VPS + WireGuard (phase 5)

The actual routing project: a small VPS in Germany gets the public address, the homelab keeps a WireGuard tunnel
open to it, and `nftables` on the VPS forwards only the game ports through the tunnel. At home no port is open.
Extras: a domain with an SRV record (`_minecraft._tcp`), so friends do not need a port number, and the PROXY
protocol so the server sees the real player IPs instead of the VPS address (on Fabric this needs an extra mod ●○○). WireGuard keys go into `.env`/`/etc/homelab`, never into Git.

## For yourself: Tailscale (optional)

Reach SSH, the NAS and dashboards from anywhere without opening anything. Installed on the host, not in Docker:

```bash
ssh homelab
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
sudo ufw allow in on tailscale0 to any port 22 proto tcp
```

## Waking the server from outside

Outside of play phases the server is off. Wake it from home (`make wake`), via Tailscale from another always-on
device in the LAN, or, with port forwarding, some Fritz!Box models can wake a device when it is accessed from the
internet ●○○.
