# 04 · Remote access

> ●●○ = derived · ●○○ = unverified, check it.

Rule: **admin and file services never face the internet.** SSH (22), SMB (445), the chat app (8080) and dashboards
(8090) stay LAN-only. Only game ports may be reachable from outside.

| Game | Ports |
|---|---|
| Minecraft Java | 25565/tcp |
| Valheim | 2456-2457/udp, plus 2458/udp only with crossplay (`VALHEIM_CROSSPLAY=true`) |
| Minecraft Bedrock via Geyser (optional) | 19132/udp |

## The options

| # | Option | Home IP visible | Works with DS-Lite | Cost |
|---|---|---|---|---|
| 1 | **playit.gg tunnel** (in use, [ADR 0010](adr/0010-playit-for-now.md)) | no | yes | free (own domain only with Premium) |
| 2 | Own VPS + WireGuard (prepared, [ADR 0009](adr/0009-oracle-gateway.md)) | no | yes | free with Oracle Always Free (needs a credit card) or Azure for Students |
| 3 | Port forwarding + DynDNS | yes | no | free |

Tailscale is **not** an option for the friends (everyone would need the app), but it is handy for yourself, see below.

## 1 · playit.gg (in use)

```
Friend ──▶ playit relay (address like xyz.joinmc.link) ◀── tunnel, opened from home ── playit agent ──▶ 127.0.0.1:25565 ──▶ mc
```

The agent connects out to playit, so no port is open on the router and DS-Lite does not matter. Friends only see
the playit address, never the home IP.

1. Create an account on <https://playit.gg>, then *Add agent → Docker* and copy the **secret key** from the shown
   `docker run` command (only the key, not the whole command). Treat it like a password.
2. On the desktop:
   ```bash
   cp stacks/playit/.env.example stacks/playit/.env
   nano stacks/playit/.env          # PLAYIT_SECRET_KEY=<key>
   make up STACK=playit
   make logs STACK=playit           # the agent connects, the dashboard shows it online
   ```
3. Dashboard → *Tunnels → Add tunnel*: type **Minecraft Java**, local address `127.0.0.1`, local port `25565` ●●○.
   For Valheim later: UDP, `127.0.0.1:2456` (and 2457). Friends connect to the address playit shows.
4. Test from outside (phone hotspot) and note the ping. The free plan routes through playit's global anycast
   network, so the ping depends on which relay is used; compare it with the LAN and other servers ●●○.
5. Some providers block the free playit addresses ●○○.

The agent restarts with Docker after every boot (`restart: unless-stopped`), so the tunnel is back as soon as the
server is. Incoming players still count for the idle check (they arrive at port 25565 on the host) ●●○.

## 2 · Own VPS + WireGuard (prepared)

On hold ([ADR 0010](adr/0010-playit-for-now.md)): Oracle's sign-up needs a credit card or a debit card that works
like one (Visa Debit, Debit Mastercard); PIN-only cards such as V PAY or girocard are not accepted. The roles work
with any Ubuntu/Debian VPS, e.g. **Azure for Students** (no card): there the user is the one chosen at creation,
e.g. `ansible_user=azureuser`, and the ports are opened in the VM's network security group instead of a security list.

```
Friend ──25565/tcp──▶ VPS, public IP ──WireGuard tunnel──▶ homelab 10.8.0.2:25565 ──▶ Docker: mc
                      nftables: forward game ports only     ▲ opened from home, keepalive every 25 s
```

- The homelab dials out to the VPS. No port is opened on the router and DS-Lite does not matter ●●○.
- The VPS forwards only `homelab_gateway_tcp_ports` / `homelab_gateway_udp_ports` from `ansible/group_vars/all.yml`
  and drops everything else.
- On the homelab, traffic from the tunnel may only reach those ports (`DOCKER-USER` rules in the WireGuard config).
- All players appear as `10.8.0.1`. The whitelist works by name, IP bans do not.
- When the homelab is off, friends get "connection refused" or a timeout.

### A · Create the VPS (once, here: Oracle Cloud console)

Menu names may differ slightly ●●○.

1. Sign up at <https://www.oracle.com/cloud/free/>. Choose **Germany Central (Frankfurt)** as home region: Always
   Free VMs can only be created in the home region, and it cannot be changed later ●●○. A credit card is needed for
   verification; Always Free resources are not charged ●●○.
2. *Compute → Instances → Create instance*:
   - Image: **Canonical Ubuntu**, the newest LTS offered.
   - Shape: **VM.Standard.E2.1.Micro** (marked *Always Free-eligible*). 1 GB RAM is plenty for a tunnel ●●○.
   - Networking: create a new virtual cloud network with a public subnet, *assign a public IPv4 address*.
   - SSH keys: paste your desktop's public key (`cat ~/.ssh/id_ed25519.pub`).
3. Cloud firewall: *Networking → Virtual cloud networks → your network → Security Lists → Default Security List →
   Add Ingress Rules*. SSH (22/tcp) is already allowed.

   | Source CIDR | IP protocol | Destination port |
   |---|---|---|
   | `0.0.0.0/0` | UDP | `51820` (WireGuard) |
   | `0.0.0.0/0` | TCP | `25565` (Minecraft) |

   Valheim later: UDP `2456-2457`, and add the ports to `homelab_gateway_udp_ports`.
4. Note the public IP on the instance page and log in once from the desktop, so SSH knows the host key:
   `ssh ubuntu@<public-ip>`, answer `yes`, then `exit`.

### B · Configure it with Ansible

```bash
nano ansible/inventory.ini       # add the [gateway] block from inventory.example.ini with the public IP
make wake
make gateway                     # VPS: updates, key-only SSH, nftables; WireGuard on both ends
make tunnel                      # "latest handshake: … seconds ago" = tunnel is up
```

### C · Test from outside

Use the phone's mobile hotspot, not the home Wi-Fi. In Minecraft add the server with the VPS's public IP and join.
Compare the ping in the tab list with the LAN ping and note both in the README.

### Operating notes

- Oracle may stop Always Free VMs that were idle for 7 days ●●○. Start it again in the console before a play phase,
  or recreate it and run `make gateway` again. A recreated VM gets a new public IP: update `inventory.ini` and tell
  the friends (with a domain later only the DNS record changes).
- Diagnostics on the VPS: `ssh ubuntu@<ip> 'sudo nft list ruleset'`, `sudo wg show`.
- Later: a domain (free, e.g. deSEC `dedyn.io`) with an A record to the VPS, and an SRV record
  (`_minecraft._tcp`) if the server should be reachable under a name without its own A record or on another port.
  The PROXY protocol would let the server see real player IPs (needs an extra mod on Fabric ●○○).

## 3 · Port forwarding + DynDNS

Only with a real public IPv4 address. Many German cable and fibre connections use **DS-Lite**: the IPv4 address is
shared with other customers and incoming IPv4 connections are impossible. Fritz!Box → *Internet → Online Monitor*:
if it says "DS-Lite", or the IPv4 address shown there differs from <https://ifconfig.me>, this option is out.

Fritz!Box: *Internet → Permit Access → Port Sharing*, device `homelab`, open only the game ports of the running game.
Give friends a DynDNS name (MyFRITZ or DuckDNS) instead of the changing IP. Keep the whitelist on, bots scan for open
Minecraft servers.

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
