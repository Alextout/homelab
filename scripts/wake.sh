#!/usr/bin/env bash
# Wake the homelab with a Wake-on-LAN magic packet and wait until SSH answers.
# Usage: scripts/wake.sh [ssh-host]   (reads HOMELAB_MAC from .homelab.env)
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -f "$repo_root/.homelab.env" ]]; then
  # shellcheck source=/dev/null
  source "$repo_root/.homelab.env"
fi

host="${1:-${HOMELAB_HOST:-homelab}}"
mac="${HOMELAB_MAC:?Set HOMELAB_MAC in .homelab.env (see .homelab.env.example)}"
broadcast="${HOMELAB_BROADCAST:-255.255.255.255}"
timeout="${HOMELAB_WAKE_TIMEOUT:-180}"

ssh_ready() {
  ssh -o ConnectTimeout=3 -o BatchMode=yes "$host" true 2>/dev/null
}

if ssh_ready; then
  echo "$host is already up."
  exit 0
fi

send_magic_packet() {
  if command -v wakeonlan >/dev/null 2>&1; then
    wakeonlan -i "$broadcast" "$mac" >/dev/null
  else
    # Magic packet = 6x 0xFF followed by the MAC address 16 times, sent as UDP broadcast.
    python3 - "$mac" "$broadcast" <<'PY'
import socket, sys
mac = bytes.fromhex(sys.argv[1].replace(":", "").replace("-", ""))
packet = b"\xff" * 6 + mac * 16
with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
    s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
    s.sendto(packet, (sys.argv[2], 9))
PY
  fi
}

echo "Sending magic packet to $mac ..."
send_magic_packet
start=$SECONDS
last_sent=$SECONDS

until ssh_ready; do
  if (( SECONDS - start > timeout )); then
    echo "$host did not come up within ${timeout}s. Check BIOS Wake-on-LAN settings (docs/01-hardware.md)." >&2
    exit 1
  fi
  # Resend every 30 s, a single UDP packet can get lost.
  if (( SECONDS - last_sent >= 30 )); then
    send_magic_packet
    last_sent=$SECONDS
  fi
  sleep 2
done

echo "$host is up after $(( SECONDS - start ))s."
