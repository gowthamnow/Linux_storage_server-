<div align="center">

<!-- Animated Wave Header -->
<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0f172a,50:0e7490,100:22d3ee&height=200&section=header&text=RuggedBoard%20i.MX6UL%20Storage%20Server&fontSize=34&fontColor=ffffff&fontAlignY=38&desc=Custom%20Buildroot%20Linux%20%E2%80%A2%20microSD%20%2B%20USB%20NAS%20%E2%80%A2%208-LED%20Hardware%20Dashboard&descAlignY=60&descSize=16&animation=fadeIn" width="100%" />

<!-- Typing Effect -->
<img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=18&pause=1200&color=22D3EE&center=true&vCenter=true&width=760&lines=Linux+5.15.173+Custom+Kernel+%7C+32.9+MB+RootFS+(8%25+NAND);Auto-Mount+microSD+(J4)+%2B+USB+2.0+(P10)+Over+100Mbps+Ethernet;Built-in+Web+File+Manager+(%3A8080)+%7C+SSH+%2F+SFTP+%2F+Rsync;Full+8-LED+Real-Time+Hardware+Status+Dashboard!" alt="Typing SVG" />

<p>
  <img src="https://img.shields.io/badge/Board-RuggedBoard%20i.MX6ULL-0e7490?style=for-the-badge&logo=nxp&logoColor=white" />
  <img src="https://img.shields.io/badge/Kernel-Linux%205.15.173-111827?style=for-the-badge&logo=linux&logoColor=FCC624" />
  <img src="https://img.shields.io/badge/Build%20System-Buildroot%202024.02-1e3a8a?style=for-the-badge&logo=gnu&logoColor=white" />
  <img src="https://img.shields.io/badge/RootFS-32.9%20MB%20(8%25%20NAND)-15803d?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Status-Booted%20%26%20Verified-16a34a?style=for-the-badge&logo=checkmarx&logoColor=white" />
</p>

<br/>

> **From bare SBC schematics to a fully custom, flashed, booted, and verified embedded Linux storage server — built completely from scratch with Buildroot.**

</div>

---

## ✨ Highlights

* **🪶 Ultra-Compact Custom OS** — **32.9 MB** used on NAND (**8%** of 426.8 MB), **~6× smaller** than stock Yocto (`197 MB`).
* **⚡ Fast & Lean Runtime** — Only **24.1 MB RAM** used at idle (**441 MB available** out of 476.7 MB).
* **💾 Dual Storage Auto-Mount (`eudev`)** — Plug-and-play **microSD (`J4`)** → `/mnt/sd` and **USB 2.0 (`P10`)** → `/mnt/usb` (`ext2/3/4`, `vfat`, `exfat`, `ntfs-3g`).
* **🌐 Built-In Web File Manager (`:8080`)** — Zero-dependency Python 3 server to browse, upload, download, and monitor live SD/USB free space.
* **🔐 Remote Access & Sync** — **OpenSSH 9.9p2** (SSH / SFTP / SCP) + **`rsync` 3.4.1** over **100 Mbps Ethernet (`J2` → `eth1`)**.
* **💡 8-LED Hardware Status Dashboard** — Real-time visual status mapped directly from the schematic to `phycore-green`, `D7`, `D8`, and `D28`–`D32`.
* **🛡️ Hardware-Exact Compatibility** — Compiled with the board's exact `/proc/config.gz` and paired with its factory `oftree` DTB (verified SHA256).

---

## 🏗️ System Architecture

```mermaid
flowchart LR
    PC["💻 Client PC / Browser\n169.254.61.50"] <-->|"100 Mbps Ethernet\nJ2 (eth1)"| RB["🖥️ RuggedBoard i.MX6UL\n169.254.61.10\nLinux 5.15.173 (Buildroot)"]

    subgraph RB_HW["Hardware & Services"]
        direction TB
        WEB["🌐 Web File Manager\nstorage-webui.py (:8080)"]
        SSH["🔐 OpenSSH 9.9p2\nSFTP / SCP / rsync"]
        AUTO["⚙️ eudev + rb-automount.sh\nS60storage"]
        LEDS["💡 8-LED Dashboard\nrb-led-status.sh"]
    end

    RB --> RB_HW
    AUTO <-->|"mmcblk0p*"| SD["💽 microSD Slot (J4)\n/mnt/sd (29.1 GB tested)"]
    AUTO <-->|"sd[a-z]*"| USB["🔌 USB 2.0 Host (P10)\n/mnt/usb"]
    LEDS -->|"Active-LOW GPIOs"| LEDHW["phycore-green + D7/D8 + D28–D32"]
```

---

## 📊 Verified Live Benchmarks & Footprint

| Metric | Stock Yocto BSP | **Custom Buildroot OS** | Improvement |
| :--- | :---: | :---: | :---: |
| **Linux Kernel** | `5.15.35` | **`5.15.173`** | Updated LTS |
| **RootFS Used (NAND)** | `197 MB` (46%) | **`32.9 MB` (8%)** | **~6× smaller** |
| **NAND Free Space** | `231 MB` | **`394.0 MB`** | **+163 MB free** |
| **RAM Available (Idle)** | `~440 MB` | **`441.3 MB`** | Lean footprint |
| **microSD (`J4`)** | Manual | **Auto-mounted (`29.1 GB`)** | Verified R/W |
| **Web File Manager** | None | **HTTP `:8080` Live** | Upload/Download verified |

### Expected Network Transfer Speeds
| Protocol | Real-World Speed | Bottleneck |
| :--- | :---: | :--- |
| **HTTP Web UI (`:8080`)** | **~8–11 MB/s** | 100 Mbps Ethernet |
| **`rsync` (plain)** | **~8–11 MB/s** | 100 Mbps Ethernet |
| **SFTP / SCP (SSH)** | **~4–7 MB/s** | Cortex-A7 encryption CPU |
| **USB 2.0 / microSD writes** | **~4–10 MB/s** | Media write speed |

---

## 💡 8-LED Status Dashboard

Mapped directly from the carrier board schematic (pages 3, 4, and 13) and verified against `/sys/kernel/debug/gpio`. Carrier board LEDs (`D7`, `D8`, `D28`–`D32`) are **active-LOW** (`0 = ON`, `1 = OFF`).

| LED | Schematic Net | Linux Control | Live Indication |
| :--- | :--- | :--- | :--- |
| **`phycore-green`** | SOM LED (`gpio132`) | `/sys/class/leds/phycore-green` | 💓 **Heartbeat blink** (OS alive) |
| **`D7` (`ULED1`)** | `GPIO2_IO11` (`gpio43`) | Active-LOW GPIO | 🟢 **Ethernet Link (`eth1`)** UP |
| **`D8` (`ULED2`)** | `GPIO2_IO12` (`gpio44`) | Active-LOW GPIO | 🌐 **IPv4 Address** assigned |
| **`D32` (`USER_LED1`)** | `GPIO3_IO03` (`gpio67`) | Active-LOW GPIO | 💽 **microSD (`J4`)** mounted at `/mnt/sd` |
| **`D31` (`USER_LED2`)** | `GPIO3_IO04` (`gpio68`) | Active-LOW GPIO | 🔌 **USB Drive (`P10`)** mounted at `/mnt/usb` |
| **`D30` (`USER_LED3`)** | `GPIO3_IO02` (`gpio66`) | Active-LOW GPIO | 🖥️ **Web UI (`:8080`)** running |
| **`D29` (`USER_LED4`)** | `GPIO4_IO20` (`gpio116`) | Active-LOW GPIO | 🔐 **SSH / SFTP (`sshd`)** running |
| **`D28` (`USER_LED5`)** | `GPIO5_IO09` (`gpio137`) | Active-LOW GPIO | ✅ **Overall Ready** (Solid = Eth + IP + SD/USB; Blink = Waiting) |

> *At boot, `rb-led-status.sh` runs a short visual chase across all carrier LEDs so you can verify every LED at a glance.*

---

## 📂 Repository Structure

```text
Linux_storage_server-/
├── board-info/
│   ├── config.gz                         # Exact factory kernel config (SHA256 verified)
│   └── ruggedboard-imx6ul.dtb            # Exact factory Device Tree Blob (ubi0:1)
├── images/
│   └── SHA256SUMS.txt                    # Checksums for built images (binaries gitignored)
├── overlay/
│   ├── etc/
│   │   ├── fstab
│   │   ├── hostname                      # ruggedboard-nas
│   │   ├── hosts
│   │   ├── init.d/
│   │   │   ├── S60storage                # Auto-mount scanner + Web UI launcher
│   │   │   └── S65ledstatus              # 8-LED dashboard daemon launcher
│   │   ├── network/interfaces            # eth1 static fallback 169.254.61.10 + DHCP
│   │   ├── profile.d/storage-motd.sh     # Live login status banner
│   │   ├── samba/smb.conf                # Ready-to-use SMB2 config
│   │   └── udev/rules.d/
│   │       └── 99-storage-automount.rules
│   └── usr/local/bin/
│       ├── rb-automount.sh               # Hotplug SD/USB mount helper
│       ├── rb-led-status.sh              # 8-LED status daemon
│       └── storage-webui.py              # Zero-dep Python 3 Web File Manager (:8080)
├── first-boot.log                        # Captured COM4 serial boot log
├── post-build.sh                         # Buildroot post-build hook
├── resume-build.sh                       # WSL2 Buildroot build/resume script
├── ruggedboard_storage_defconfig         # Complete Buildroot 2024.02.x defconfig
├── tftp-serve.py                         # Minimal RFC 1350 TFTP server for Barebox flashing
└── verify-and-copy.sh                    # Image staging & SHA256 verification script
```

*(Note: Large binary images — `zImage`, `rootfs.ubifs`, `rootfs.ext4`, `rootfs.tar`, and raw NAND backups `mtd0–mtd2` — are excluded via `.gitignore` to respect GitHub's file size limits. Checksums are preserved in [`images/SHA256SUMS.txt`](images/SHA256SUMS.txt).)*

---

## 🚀 Quick Start (Using the Built Server)

1. **Connect Ethernet (`J2`)** to your PC or router.
2. **Insert a microSD card (`J4`)** and/or **USB flash drive (`P10`)** — both auto-mount automatically.
3. **Open the Web File Manager:**
   ```text
   http://169.254.61.10:8080/
   ```
   *(Direct PC-to-board static fallback is `169.254.61.10/16`; when connected to a router, `udhcpc` requests a DHCP lease on `eth1`.)*
4. **SSH / SFTP / rsync:**
   ```bash
   ssh root@169.254.61.10
   # No default password — set one immediately with:
   passwd
   ```
5. **Serial Debug Console (`J6` USB-C):** `115200 8N1`, no flow control (`ttymxc0`).

---

<details>
<summary><b>🛠️ How to Rebuild & Flash from Scratch (Click to Expand)</b></summary>

### 1. Build with Buildroot (2024.02.x)
```bash
git clone --depth 1 --branch 2024.02.x https://github.com/buildroot/buildroot.git
cp ruggedboard_storage_defconfig buildroot/configs/
gzip -dc board-info/config.gz > board-info/kernel.config
make -C buildroot O=$PWD/out ruggedboard_storage_defconfig
make -C out
```

### 2. Back Up Factory NAND First
```bash
nanddump -q -f mtd0.img /dev/mtd0   # 4 MB  barebox
nanddump -q -f mtd1.img /dev/mtd1   # 1 MB  barebox-environment
nanddump -q -f mtd2.img /dev/mtd2   # 507 MB root (ubi0)
```

### 3. Flash Kernel & RootFS
* **Kernel (`ubi0:0`)** from Linux:
  ```bash
  ubiupdatevol /dev/ubi0_0 zImage
  ```
* **RootFS (`ubi0:2`)** from Barebox bootloader over TFTP (using `tftp-serve.py`):
  ```bash
  ubiattach /dev/nand0.root
  ifup -f eth0
  eth0.ipaddr=169.254.61.10
  eth0.netmask=255.255.0.0
  eth0.serverip=169.254.61.50
  tftp rootfs.ubifs /tmp/rootfs.ubifs
  ubiupdatevol /dev/nand0.root.ubi.root /tmp/rootfs.ubifs
  reset
  ```

> **Note:** On the custom Buildroot kernel (without systemd naming rules), the onboard `J2` Ethernet port (`50:2d:f4:3e:33:10`, `2188000.ethernet`) enumerates as **`eth1`**, whereas Barebox refers to it as `eth0`.

</details>

---

<div align="center">

<!-- Footer Wave -->
<img src="https://capsule-render.vercel.app/api?type=waving&color=0:22d3ee,50:0e7490,100:0f172a&height=120&section=footer" width="100%" />

**Built on real hardware • Tested over `COM4` & 100 Mbps Ethernet • Verified end-to-end on RuggedBoard i.MX6UL**

</div>
