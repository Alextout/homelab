# 01 · Hardware: from school PC to server

> **Verification status.** Unmarked statements are checked against a source (vendor docs, spec sheets, the BIOS screen).
> ●●○ = derived (forum reports, analogy, experience) · ●○○ = unverified, check it yourself.

## The machine and the parts

| Part | Status (October 2026) | Notes |
|---|---|---|
| Model | **HP ProDesk 600 G1 SFF** | shown on the POST screen |
| BIOS | L01 v02.57 (2014) → **v02.78** (2020), done 2026-10-22 | see step 1 |
| CMOS battery | was empty (POST error *161 Real-Time Clock Power Loss*) → replaced with a CR2025 | see step 2 |
| Socket / chipset | LGA1150 (Intel 4th gen "Haswell"), Q85 | |
| CPU | Core i3 (stock) → **Core i7-4770**, sSpec SR149, 4C/8T, 84 W | bought used for 20 € incl. a spare AVC cooler |
| CPU cooler | HP 711578-002 with heat pipes | keep it, see step 3 |
| RAM | 4 GB (stock) → **Kingston HyperX Fury HX318C10FBK2/16**, 2 × 8 GB DDR3-1866 CL10, 1.5 V | installed in DIMM1 + DIMM3, runs at 1600 MHz dual channel |
| Storage | Seagate Barracuda 500 GB HDD (ST500DM002, ≈ 2015) | system disk for now; SMART 2026-10-23: PASSED, 40 reallocated sectors, 0 pending, extended self-test without error → SSD soon |
| Optical | HP slim DVD writer | can make room for an SSD caddy later |
| SATA ports | 4 ●●○ | no M.2 slot |
| Network | Intel I217-LM, 1 GbE | supports Wake-on-LAN |
| PSU | HP 240 W (702308-002) | plenty without a GPU ●●○ |

## Order of work

| # | Step | Why this order |
|---|---|---|
| 0 | Checks in F10 setup: BIOS password, version, HDD self-test | The HDD becomes the system disk |
| 1 | **Update the BIOS while the i3 is still installed** | A CPU the old BIOS might not handle could prevent booting to flash it |
| 2 | Replace the CMOS battery | Otherwise every power cut resets the BIOS and boot stops at "F1" |
| 3 | Swap CPU, renew thermal paste | |
| 4 | Install the 2 × 8 GB kit | |
| 5 | Remove dust, close the case | |
| 6 | BIOS settings for a server | Last, because steps 1–2 reset them |
| 7 | Stress test and record temperatures | Proof that the refurbishment worked |

### 0 · Checks in F10 setup

The old school Ubuntu is not needed (no sudo password, it gets wiped anyway). Everything that needs Linux is done
on the desktop; on the ProDesk only the BIOS setup is used:

- Boot, press **ESC** → *F10 Setup*. If it asks for a password, the school set one: HP business boards have a
  password jumper (PSWD) on the board. Power off, unplug, remove the jumper, boot once, power off, put it back ●●○.
- *File → System Information*: model and BIOS version (here: L01 v02.57).
- *Storage → DPS Self-Test* ●○○: the HDD's built-in quick test. It does not replace a full SMART check, which
  follows right after the Debian install (`sudo smartctl -H -A /dev/sda`, see 02-install.md). Non-zero
  reallocated or pending sectors there: do not keep the server on that disk, get an SSD.

### 1 · BIOS update (with the i3)

Target: **BIOS 02.78 Rev. A**, SoftPaq `sp103785.exe` (April 2020, marked *Critical*, latest Intel microcode,
lists the ProDesk 600 G1 SFF). After it, older versions cannot be installed any more.

Download, verify and extract on the desktop (the SoftPaq is a self-extracting archive ●●○):

```bash
sudo apt install p7zip-full
wget https://ftp.ext.hp.com/pub/softpaq/sp103501-104000/sp103785.exe
md5sum sp103785.exe                       # must be cfa6f7d7b36646c73066bfa6bd40aaf1
7z x sp103785.exe -osp103785
ls -R sp103785 | less                     # look for the "DOS Flash" folder
```

**Way A: from the BIOS menu.** Format a USB stick as FAT32 and copy the *contents* of the `DOS Flash` folder
(the files, not the folder) to the root of the stick ●●○. Boot, press **ESC** → *F10 Setup* →
*File → Flash System ROM* → select the stick and follow the instructions.

**Way B: FreeDOS stick.** A 600 G1 SFF owner reports that way A failed for him and he updated
from exactly your version 02.57 this way:

1. Download the FreeDOS *FullUSB* image from freedos.org and write it to a stick:
   `sudo dd if=FD*FullUSB.img of=/dev/sdX bs=4M status=progress oflag=sync` (check `/dev/sdX` with `lsblk`!).
2. Mount the stick and copy the extracted `DOS Flash` folder onto it, renamed to `DOSFLASH` (no space for DOS).
3. Boot from the stick (**F9** = boot menu ●●○), choose the live mode without installing, then:
   `cd \DOSFLASH` → `DOSFLASH.EXE` → confirm with `Y`.
4. Do not switch off while it flashes. Afterwards check the version in F10 → *File → System Information*.

### 2 · CMOS battery

Error 161 means the coin cell on the board is empty: the BIOS forgets all settings when the PC loses power
("Default settings loaded") and waits at **"F1 : Boot"** until someone presses a key. A headless server that
should boot via Wake-on-LAN cannot work like that.

Unplug the PC, press the battery clip, swap in a fresh CR2032 ●●○ (plus side up), then set date and time in F10.

A **CR2025** works too: same diameter (20 mm) and voltage (3 V), only thinner (2.5 instead of 3.2 mm) and with
less capacity (≈ 170 instead of ≈ 235 mAh). Check that it sits firmly under the clip. The battery only powers
the clock while the PC has no mains power ●●○; for Wake-on-LAN the server stays plugged in anyway, so it lasts long.

### 3 · CPU and thermal paste

The i7-4770 replaces a dual-core i3 (54 W class). HP sold the 600 G1 SFF with exactly this CPU and the same
heatsink ●●○, but the SFF case runs warm, so step 7 is not optional.

**Use the HP heatsink**, not the free AVC cooler: the HP one has heat pipes and is made for this case and its
airflow. The AVC cooler is a plain aluminium cooler and probably does not fit the SFF mounting ●○○, keep it as a spare.

1. Unplug the power cable, press the power button once to drain the capacitors, touch bare metal of the case.
2. Unplug the CPU fan, loosen the four heatsink screws a little at a time, crosswise.
3. Clean the heatsink and the i7's lid (old paste residue) with isopropanol and a lint-free cloth.
4. Lift the socket lever, open the load plate, take the i3 out by its edges. **Never touch the socket pins.**
5. Insert the i7: match the gold triangle and the notches, it drops in without force. Close the plate.
6. Pea-sized dot of paste in the middle of the CPU, heatsink straight down, screws crosswise. Fan cable back on.

### 4 · RAM

Remove the installed 4 GB and do not mix it with the kit. Two channels with two slots each: put one Fury module in
each channel, normally the two slots of the same colour; the diagram inside the side panel shows which slots to fill
first ●○○. The Fury heat spreaders are taller than plain modules: check that the drive cage still closes ●○○.

The POST screen should then show **16384 MB**. In Linux:

```bash
sudo dmidecode -t memory | grep -E "Locator:|Size:|Configured Memory Speed:"
```

### 6 · BIOS settings for a server

Menu names are from HP business BIOSes of this generation and may differ slightly ●●○.

| Setting | Where | Value | Why |
|---|---|---|---|
| Date and time | File → Set Time and Date ●●○ | now | after the new battery |
| S5 Maximum Power Savings | Advanced → Power Management Options | **Disable** | Otherwise the network card has no power when off, so no Wake-on-LAN |
| S5 Wake on LAN | Advanced → Device Options | **Enable** | Wake via magic packet from the desktop |
| After Power Loss | Advanced → Power-On Options | Off | On-demand server, stays off after a power cut |
| Boot | Advanced → Boot Options | UEFI, USB boot enabled | For the Debian installer |
| Setup password | Security | Your own | |
| Intel AMT (vPro) | Ctrl+P at boot (MEBx) | Unconfigure, if the school provisioned it ●○○ | Remote management you do not control |

### 7 · Stress test and measurements

After Debian is installed (`stress-ng` and `lm-sensors` come with `make provision`):

```bash
sudo sensors-detect --auto
watch -n 2 sensors                                    # second terminal
stress-ng --cpu 8 --timeout 10m --metrics-brief       # all 8 threads
sudo dmesg | grep -i -E "throttl|thermal"             # any throttling?
```

Haswell throttles at 100 °C. Sustained values above ~90 °C mean: check paste, fan and dust ●●○.
Measure power with a plug-in energy meter. Put the results in the README, they make the project credible.

| Metric | Before (i3, old paste) | After (i7-4770) |
|---|---|---|
| CPU temp idle | | |
| CPU temp after 10 min stress | | |
| Power off (S5, WoL armed) | | |
| Power idle | | |
| Power Minecraft, players online | | |
| Wake → SSH ready (`make wake` prints it) | – | 53 s |

## Later: SSD

For now everything runs on the 500 GB HDD, which works; Minecraft just loads chunks more slowly ●●○, so
pre-generate the world (docs/05-performance.md). With an SSD (2.5" SATA, ≈ 250 GB) the layout of
[ADR 0005](adr/0005-storage-layout.md) applies: system and worlds on the SSD, the HDD becomes the data disk.

- Where: HP lists an internal 2.5" bay for this case; if it is blocked in your unit, a slim caddy (≈ 10 €)
  replaces the DVD drive, check the height (usually 9.5 mm) before ordering ●○○.
- Migration: `make backup` + `make fetch-backups`, install Debian on the SSD, format the HDD as data disk
  (docs/02-install.md, step 4), `make provision`, restore `/srv/appdata`.
- Buying a bigger HDD: look up the model number. The ST3000DM001 has a bad reputation, the ST3000DM007 uses SMR ●○○;
  SMR is acceptable for a NAS/backup disk.
