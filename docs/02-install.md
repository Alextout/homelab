# 02 · Install Debian and provision the server

Goal: a minimal, headless Debian 13 that is configured entirely by Ansible from the desktop.
Reinstalling later = repeat this page, run `make provision`, restore `/srv/appdata`.

Who does what: steps 1–3 by hand at the server (install, router, SSH key), steps 5–7 from the desktop,
where Claude Code can run Ansible and Docker for you (CLAUDE.md).
Prerequisite: the hardware steps in [01-hardware.md](01-hardware.md) are done (BIOS update, new CMOS battery).

## 1 · Install Debian 13 (trixie)

1. Download the **netinst** ISO (amd64) from debian.org and write it to a USB stick from the Ubuntu desktop:
   ```bash
   lsblk                                   # find the stick, e.g. /dev/sdX. Double-check!
   sudo dd if=debian-13.*-amd64-netinst.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```
2. Boot the ProDesk from the stick (**F9** = boot menu on HP ●●○).
3. In the installer:
   - Hostname `homelab`, domain empty.
   - **Leave the root password empty.** Root login is then disabled and your user gets `sudo`.
   - User: `alex` (or whatever you use everywhere else).
   - Partitioning: *Guided – use entire disk*, *All files in one partition*. For now that is the 500 GB HDD,
     which also erases the old school Ubuntu. Once an SSD is installed, pick the SSD here and keep the HDD for step 4.
   - Software selection: untick everything except **SSH server** and **standard system utilities**. No desktop.
4. Remove the stick, reboot, log in once at the console, note the IP and MAC address and check the HDD:
   ```bash
   ip -brief address
   ip -brief link
   sudo apt install smartmontools
   sudo smartctl -H -A /dev/sda   # PASSED? Reallocated_Sector_Ct, Current_Pending_Sector, Offline_Uncorrectable = 0?
   ```
   If one of those values is not 0: stop here and get an SSD before putting anything on the server.

## 2 · Router

- Give the server a **fixed IP** (DHCP reservation; Fritz!Box: *Home Network → Network → device → Always assign this
  network device the same IPv4 address* ●●○).
- Do **not** forward any ports yet. Remote access is a separate decision ([04-remote-access.md](04-remote-access.md)).

## 3 · SSH key from the desktop

```bash
ssh-keygen -t ed25519 -C "alex@desktop"        # only if you have no key yet
ssh-copy-id alex@192.168.178.50

cat >> ~/.ssh/config <<'EOF'
Host homelab
    HostName 192.168.178.50
    User alex
EOF

ssh homelab      # must work without a password before you continue
```

## 4 · Data disk (only with a second disk)

**Skip this step while the HDD is the only disk.** `/srv/storage` is then a normal folder on the system disk and
`homelab_data_disk_uuid` stays empty. Because worlds and backups then share one disk, run `make fetch-backups`
regularly (03-operations.md).

With an SSD as system disk the HDD becomes the data disk. **This erases the HDD.**

```bash
ssh homelab
lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINT      # identify the 500 GB HDD, e.g. /dev/sdb
sudo smartctl -H /dev/sdb
sudo wipefs -a /dev/sdb
sudo parted /dev/sdb --script mklabel gpt mkpart data ext4 0% 100%
sudo mkfs.ext4 -L data /dev/sdb1
sudo blkid /dev/sdb1                             # copy the UUID
```

Put the UUID into `ansible/group_vars/all.yml` → `homelab_data_disk_uuid`.
No second disk? Leave it empty, `/srv/storage` is then a normal folder on the system disk.

Optional spindown: `ls -l /dev/disk/by-id/ | grep sdb` and put the `ata-…` name (the whole disk, not `-part1`)
into `homelab_data_disk_by_id`. Some Seagate drives ignore the hdparm timeout ●○○; test with
`sudo hdparm -C /dev/sdb` after 30 idle minutes.

## 5 · Provision with Ansible (on the desktop)

```bash
sudo apt install ansible rsync wakeonlan        # Ubuntu's ansible package includes the needed collections
cd homelab
cp ansible/inventory.example.ini ansible/inventory.ini     # set IP and user
cp .homelab.env.example .homelab.env                       # set the MAC address
$EDITOR ansible/group_vars/all.yml                         # LAN subnet, data disk UUID

make provision     # asks for your sudo password on the server
```

If Ansible complains about a missing collection: `ansible-galaxy collection install -r ansible/requirements.yml`.

`make provision` is idempotent: run it again after every change in `ansible/`, it only changes what differs.

What it does (see `ansible/roles/`):

| Role | Result |
|---|---|
| `base` | Updates, base tools, timezone, automatic security updates, journald size cap, key-only SSH, ufw (SSH from LAN only) |
| `docker` | Docker Engine + Compose plugin from Docker's repo, log rotation, your user in group `docker` |
| `storage` | Mounts the HDD at `/srv/storage`, creates `/opt/homelab`, `/srv/appdata`, `nas/`, `backups/`, SMART monitoring, optional HDD spindown |
| `backup` | restic, a generated repository password in `/etc/homelab/`, daily backup timer that catches up at boot |
| `power` | Wake-on-LAN at every boot, idle shutdown timer, play-phase flag, passwordless `poweroff`/`backup` for the Makefile |

After the first run copy the backup password into your password manager:
`ssh homelab 'sudo cat /etc/homelab/restic-password'`.

## 6 · Test the power cycle

```bash
make status        # containers + idle verdict
make shutdown
make wake          # should print "homelab is up after NNs"
```

`make wake` fails? Check the BIOS settings in [01-hardware.md](01-hardware.md#6--bios-settings-for-a-server) and
`ssh homelab 'sudo ethtool eno1 | grep Wake-on'` (should show `Wake-on: g`; interface name may differ).

## 7 · First stacks

```bash
cp stacks/nas/.env.example stacks/nas/.env               && $EDITOR stacks/nas/.env
cp stacks/minecraft/.env.example stacks/minecraft/.env   && $EDITOR stacks/minecraft/.env
make up STACK=nas
make play GAME=minecraft
make logs STACK=minecraft     # wait for "Done (..s)! For help, type "help""
```

Continue with [03-operations.md](03-operations.md).
