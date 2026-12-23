<div align="center">

<img src="assets/banner.png" alt="Rayman Origins — Online Co-Op" width="100%">

# Rayman Origins — Online Co-Op

**Play Rayman Origins with up to 3 friends, each on their own PC.**

[![Latest release](https://img.shields.io/github/v/release/ErfanBagheri404/Rayman-Origins-Co-Op-Online?style=flat-square&color=F89018)](https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Native%20Windows%20%7C%20WSL2%20%7C%20Linux-5C0A16?style=flat-square)](#supported-platforms)
[![Players](https://img.shields.io/badge/players-2--4-F89018?style=flat-square)](#install)
[![License](https://img.shields.io/badge/license-MIT-5C0A16?style=flat-square)](LICENSE)

A fan-made mod for [BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp):
a polished English online menu, a more resilient netplay session, and a **prebuilt native Windows release**.

</div>

![The online co-op menu, opened with F2 in game](assets/screenshot-menu.png)

![The same in-game cutscene on all four players' screens in a four-player online session](assets/screenshot-four-players.png)

*Four-player online session — all four players see the same in-game cutscene on their own screen.*

## What this is

This repository contains **patches, an installer, documentation and the Windows release packaging** for the PC
recompilation of Rayman Origins. The compiled Windows exe is published as a release asset; the repository itself
does not contain the game, the recompiler, lifted game code or playable game data.

The upstream project already has an online co-op beta on its `netplay` branch. This mod builds on that branch and adds:

- **A fully English online menu** — the original overlay was hard-coded Portuguese. Every title, button, roster label, hint and status message is now English.
- **A cleaner overlay** — layered wine-red panel, gold header rule, readable roster cards, a bright gold selection row and a footer with the controls.
- **More forgiving netplay transport** — paced UDP input packets, a larger receive buffer, a bounded receive loop, and input continuity if the TCP control connection drops.
- **Optional diagnostics** — set `USF_NETDBG=1` to print the netplay packet trace; it is completely off by default.

Everything is applied as two small patches against the upstream `netplay` branch, so the networking and game logic stay where they belong.

This README is also published as a landing page: https://erfanbagheri404.github.io/Rayman-Origins-Co-Op-Online/

## Requirements

- A legal PC copy of **Rayman Origins** for Windows. **Tested by us: `Rayman.Origins.v1.0.32504-GOG`** (GOG DRM-free).
  The game files are read from your own install; nothing is redistributed here. All players must use the same
  game version and game data, plus the same mod build. We have not tested Steam `1.0.32504` or GOG/Steam mixed
  rooms, so use the GOG 1.0.32504 copy on every PC if you can.
- **Easiest:** download the portable **Windows x64** release ZIP. It already contains `Rayman Origins Co-op.exe`
  and its DLLs, so you do not need WSL, a compiler or an upstream checkout.
- **From source (optional):** a working **RaymanOriginsPCRecomp** checkout on the `netplay` branch, built once —
  a native Windows exe (`private/build-win/Rayman Origins Co-op.exe`) or a WSL build. The Windows wizard can install
  WSL2/Ubuntu requirements, prepare the tested upstream commit, and run the WSL build for you (about 10–20 minutes
  with internet access). Rebuild the native exe in WSL with `cd <checkout> && sh runtime/build-win.sh`.
  See [docs/INSTALL.md](docs/INSTALL.md).
- **Windows 10/11 (x64)** with Windows PowerShell 5.1. Play launches a native Windows build directly when present;
  otherwise it runs the game in **WSL2 + WSLg**, which needs a working Vulkan/DXVK setup for WSL. **Linux x86-64**
  needs Vulkan 1.1.
- The upstream build dependencies (clang, SDL3, FFmpeg, Vulkan native libraries, Python venv). The Windows
  first-run setup installs these automatically; manual Linux builds can follow the
  [upstream README](https://github.com/BelmanteGu/RaymanOriginsPCRecomp#playing-on-the-pc-linux). The tested WSL2
  graphics setup (Mesa Dozen + dxvk-native 1.9.2b) is in [docs/INSTALL.md](docs/INSTALL.md#wsl2-graphics-and-launch-wrapper).
- A LAN or internet connection. LAN discovery is automatic; across the internet players use **ENTER ADDRESS** with
  the host's IP, or a virtual LAN/mesh VPN (see [Play across the internet](#play-across-the-internet-different-cities)
  and [Virtual LAN](#virtual-lan-play-without-router-port-forwarding-tailscale-zerotier)).

### Supported platforms

| Platform | Status | How to play |
|---|---|---|
| **Windows 10/11 (x64)** | **Supported** | Download the portable **Windows x64** release and run **`Rayman-Co-Op.bat`**; no WSL is needed. The wizard can also build from source and use **WSL2 + WSLg** as a fallback. Tested on Windows 11. |
| **Linux x86-64** | **Supported** | Build the PC recomp natively and apply the mod with `scripts/install.sh`. Requires Vulkan 1.1. |
| **Native Windows x64** | **Supported** | The release ZIP includes `Rayman Origins Co-op.exe`. A source checkout can build the same exe at `<checkout>\private\build-win\Rayman Origins Co-op.exe` (or set `%RAYMAN_NATIVE_EXE%`). The WSL build is the fallback. |
| **Android** | **Not supported by this mod** | Upstream has an Android port, but this mod's re-exec/session flow and menu target the Linux/WSL PC build only. |
| **macOS** | **Not supported** | Neither the upstream PC recomp nor this mod targets macOS. |

> The supported ways to play are **native Linux x86-64**, **native Windows x64**, and **Windows 10/11 through
> WSL2/WSLg**. On Windows the wizard prefers the native exe; if it is missing, it uses the WSL build.

## Install

### Fastest: portable Windows release (no WSL, no compile)

1. Open the [latest release](https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest) and
   download **`rayman-origins-coop-<version>-windows-x64.zip`**.
2. Extract the **whole folder** somewhere you can keep it. `Rayman Origins Co-op.exe`, its DLLs and
   `Rayman-Co-Op.bat` must stay together.
3. Double-click **`Rayman-Co-Op.bat`**, choose **[1] Install / update**, and point it at your Rayman Origins folder
   (the folder that contains `Rayman Origins.exe` and `GameData`).
4. Choose **[2] Play online co-op**. The wizard launches the native exe directly; WSL is not involved.

You still need your own legal Rayman Origins PC copy. The portable build reads the game files from that folder and
does not modify them. The same ZIP also contains the source patches for anyone who wants to build from upstream.

### 1. Prepare the PC recomp (source install)

If you already have a built checkout, skip to step 2. The Windows wizard can also prepare everything on a fresh
WSL2/Ubuntu machine: it installs the Ubuntu build dependencies, clones the tested upstream `netplay` commit,
creates the Python environment, prepares DXVK native, and runs `tools/full_pipeline.sh`.

For a manual Linux/WSL build instead:

```sh
git clone --branch netplay https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git
cd RaymanOriginsPCRecomp
git checkout 296644e2de4a58687b5b5b9c3d554c3dd71265ca
sh tools/full_pipeline.sh
```

The first build takes roughly 10 minutes and downloads several hundred MB. Follow the upstream README if you
need the toolchain packages.

### 2. Apply this mod

#### Windows: double-click `Rayman-Co-Op.bat` (recommended)

1. For the prebuilt build, use the **portable Windows release** above. For a source build, download the source
   archive and keep the folder together (`Rayman-Co-Op.bat` uses the files in `scripts\` beside it).
   You need a legal Rayman Origins PC install on Windows.
2. Double-click **`Rayman-Co-Op.bat`**.
3. Follow the wizard. With the portable release it only asks for your game folder and saves the setup. For a source
   checkout on a fresh PC it can install WSL2 + Ubuntu (approve the Administrator prompt and restart Windows if
   asked), install the Ubuntu requirements, create and build the tested upstream checkout in WSL, apply both
   patches, rebuild the runtime, find your game folder, and offer to launch. First-time downloads/build take about
   10–20 minutes.

The same menu can check your setup, launch again, restore the original online mode, and print the online play
guide. It works from the command line too:

```bat
Rayman-Co-Op.bat install -Yes -NoPause
Rayman-Co-Op.bat play -NoPause
Rayman-Co-Op.bat check -NoPause
```

The portable release needs no Ubuntu setup at all. For source builds the wizard automates first-time Ubuntu setup,
the upstream WSL build, mod installation and launch on Windows. When `Rayman Origins Co-op.exe` is present (portable
release, `private\build-win\Rayman Origins Co-op.exe`, or `%RAYMAN_NATIVE_EXE%`), **Play** launches that native
Windows exe directly instead of WSL. Otherwise it uses the WSL fallback, where Vulkan graphics are hardware-specific; see
[docs/INSTALL.md](docs/INSTALL.md#wsl2-graphics-and-launch-wrapper) if the WSL game exits before opening a window.
Rebuild the native exe inside WSL with `cd <checkout> && sh runtime/build-win.sh`. Full guide:
[docs/WINDOWS_WIZARD.md](docs/WINDOWS_WIZARD.md).

> **Game version:** we tested with **Rayman.Origins.v1.0.32504-GOG**. The executable does not expose a useful
> version number, so the wizard cannot verify it. Every player must use the same version, data and mod build;
> do not mix GOG/Steam or different versions in one room.

#### Shell installer (Linux / WSL)

Download the latest release and run the installer against your upstream checkout:

```sh
curl -L https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest/download/rayman-origins-coop.tar.gz | tar xz
sh rayman-origins-coop-*/scripts/install.sh ../RaymanOriginsPCRecomp
```

Or clone this repository and use it directly:

```sh
git clone https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online.git
sh Rayman-Origins-Co-Op-Online/scripts/install.sh ../RaymanOriginsPCRecomp
```

The installer:

1. checks that both patches apply to your checkout;
2. backs up the two original runtime files under `private/coop-install-backup/`;
3. applies the patches;
4. rebuilds `private/build/rayman` when the upstream tree has already been built.

Useful options:

```sh
sh scripts/install.sh --check  ../RaymanOriginsPCRecomp   # dry run only
sh scripts/install.sh --no-build ../RaymanOriginsPCRecomp # patch, do not rebuild
sh scripts/install.sh --restore ../RaymanOriginsPCRecomp  # restore the originals and rebuild
```

If you have not run the upstream pipeline yet, the installer will still patch the source and tell you to run
`sh tools/full_pipeline.sh` next; that build will include the mod.

### 3. Play

On Windows, run **`Rayman-Co-Op.bat`** and choose **[2] Play online co-op** (or `Rayman-Co-Op.bat play`). It
launches the portable `Rayman Origins Co-op.exe`, `private\build-win\Rayman Origins Co-op.exe`, or
`%RAYMAN_NATIVE_EXE%` when present. If no native exe is found, it runs the WSL build through WSLg instead, using the
saved checkout and game folder.

Or run the same executable as before:

```sh
./private/build/rayman
```

On the host PC:

1. Press **F2**.
2. Choose **CREATE ROOM**.
3. Share the `ADDRESS` shown in the room panel for players on your LAN. For players in other cities, share your public IP and follow [Play across the internet](#play-across-the-internet-different-cities). The room always uses port `7777`.

On each other PC:

1. Press **F2**.
2. Choose **JOIN A ROOM** to pick the room from the LAN list, or **ENTER ADDRESS** to type the host's LAN IP, public IP or hostname.
3. Wait for the host to start.

The host sees everyone in the roster, then chooses **START GAME**. Every game restarts together into the session.
In game, **F2** shows the roster and lets you leave the room or session.

### Ports and firewall

On the host, allow inbound **TCP 7777** (room lobby, session setup/control and save transfer) and **UDP 7777**
(session inputs). **UDP 7778** is only the LAN discovery beacon; you do not need it when joining by address.

If rooms do not appear in **JOIN A ROOM**, use **ENTER ADDRESS** with the host's IP to bypass discovery.

### Play across the internet (different cities)

Direct IP play works over the internet: there is no account, matchmaking server or relay. One player hosts and
everyone else joins with **ENTER ADDRESS**. The host has to make both ports reach their game. Step-by-step router
instructions with Windows/Linux firewall commands, CGNAT checks and WSL2 notes are in
[docs/PORT_FORWARDING.md](docs/PORT_FORWARDING.md):

1. Forward **TCP 7777** and **UDP 7777** on the router to the host machine's LAN IP. Both protocols are required:
   TCP gets everyone into the room, UDP carries the inputs once **START GAME** is pressed. A host that only forwards
   TCP will fill the room and then stall when the session starts.
2. Find the router's public IP (a "what is my IP" site, or `curl -s https://api.ipify.org`). Players in other cities
   type that public IP in **ENTER ADDRESS**.
3. If your ISP uses CGNAT (the router's WAN address is different from the public IP), incoming port forwards will not
   work. Use a mesh VPN such as Tailscale or ZeroTier on both sides and enter the host's mesh IP instead.

**Windows/WSL2 fallback:** when Play uses the WSL fallback, WSL2 by default sits behind an extra NAT layer, so
forwarding ports only to Windows does not reach the game inside the WSL distro. Either enable mirrored networking
(`[wsl2]` / `networkingMode=mirrored` in `C:\Users\<you>\.wslconfig`) so WSL shares the Windows interfaces, or install
a mesh VPN inside the WSL distro and use its IP. On the Windows Firewall, allow both TCP and UDP `7777`. The native
Windows exe needs no WSL networking: forward to the Windows LAN IP and allow both ports on the Windows Firewall.

### Virtual LAN: play without router port forwarding (Tailscale, ZeroTier)

When nobody can forward ports, or the host's ISP uses CGNAT, all players can join a **virtual LAN / mesh VPN**
instead. Everyone gets a private virtual IP on the same virtual network, the host creates a room as usual, and
friends join with **ENTER ADDRESS** using the host's virtual IP. No router changes and no public IP are needed.
The same tutorial is printed by **`Rayman-Co-Op.bat` -> [5] Online play guide**.

1. **Everyone installs and joins the same virtual network.**
   - **Tailscale:** install and sign in to the same tailnet on every PC. Get the host's IP with `tailscale ip -4`
     (usually `100.x.y.z`).
   - **ZeroTier:** install, join the same network ID on every PC, and authorize each device in ZeroTier Central.
     Use the host's Managed IP (or `zerotier-cli listnetworks`).
   - **Radmin VPN / Hamachi:** create/join one network and share the host's VPN IPv4 address.
2. **If Play uses the WSL fallback, put the VPN inside WSL** (or use Windows WSL mirrored networking and confirm the
   virtual adapter is visible inside WSL). In WSL, `ip addr` should show the virtual IP. A Windows-only VPN adapter
   may not be reachable from a game running inside WSL. For the native Windows exe, install the VPN on Windows as
   usual.
3. **Host:** press **F2 -> CREATE ROOM**. Share the host's **virtual IP**, not the private IP in the room panel and
   not the router's public IP.
4. **Friends:** press **F2 -> ENTER ADDRESS**, type the host's virtual IP and choose **CONNECT**. The host sees
   everyone in the roster, then chooses **START GAME**.
5. If the host's firewall or VPN app asks, allow both **TCP 7777** and **UDP 7777** on the virtual interface.

Notes:

- Always use **ENTER ADDRESS** on a VPN. **JOIN A ROOM** uses LAN broadcast (UDP `7778`), which usually does not
  cross virtual networks. For the same reason, UDP `7778` and router port-forwarding rules are not needed here.
- The virtual network must carry **both TCP 7777 and UDP 7777** between all players. If the room fills but the game
  stalls after **START GAME**, TCP works and UDP is blocked; enable the service's relay/direct-UDP option or try
  another provider.
- Some guest Wi-Fi networks block VPN traffic; switch networks if a friend cannot join the virtual network.
- Every player must use the **same game version and data** plus the same mod build. Our tested copy is
  **`Rayman.Origins.v1.0.32504-GOG`**; do not mix versions or GOG/Steam editions in one room.
- **PacketRaft / game accelerator VPNs** are not virtual LANs. They route your traffic to a server to reduce ping or
  bypass restrictions; they do not put players on one LAN or accept inbound game connections for you. For co-op, use
  port forwarding or a peer-to-peer virtual LAN above. See the note in
  [docs/PORT_FORWARDING.md](docs/PORT_FORWARDING.md#game-accelerator-vpns).
- Step-by-step router/Direct-IP instructions remain in [docs/PORT_FORWARDING.md](docs/PORT_FORWARDING.md); its
  virtual LAN section covers virtual IPs too.

## Controls

| Input | Action |
|---|---|
| **F2** | Open / close the online menu |
| **Arrow keys** / **D-pad** | Move between rows |
| **Enter** / **A** | Select |
| **Esc** / **B** | Back |
| **Mouse** | Click a row |

## How online co-op works

The host opens a room on TCP `7777` and broadcasts its presence to UDP `7778` once a second for LAN discovery.
Clients either hear that beacon or connect directly by address, on a LAN or across the internet. The host keeps the
roster and sends the start command; each game relaunches into the session so every player begins from the same state.
Inputs travel over UDP `7777` with a TCP fallback, and the session uses a shared virtual clock. There is no built-in
NAT traversal or relay: internet play uses direct IP plus host-side port forwarding (or a mesh VPN).

The original online implementation is part of the upstream `netplay` branch. This repository only layers the English
UI and the transport hardening on top.

## Troubleshooting

**`PORT 7777 IN USE`** — another Rayman instance or another program is using the port. Close it and try again.

**No rooms in the list** — discovery is LAN-only. Both PCs must be on the same LAN, the access point must allow
client-to-client traffic, and the host firewall must allow UDP `7778`. Use **ENTER ADDRESS** with the host's LAN IP
(or public/mesh IP across the internet) to bypass discovery.

**`COULD NOT CONNECT` / `HOST CLOSED THE ROOM`** — check the address and TCP `7777` on the host. If the host closed the
room, reopen it and join again. If everyone reaches the room but the game stalls after **START GAME**, UDP `7777` is
not reaching the host; forward both TCP and UDP `7777`.

**`ROOM FULL`** — a room supports four players including the host.

**The Windows wizard finds no checkout / no game folder** — accept the automatic first-time setup (WSL packages,
tested upstream checkout and build), or build `RaymanOriginsPCRecomp` inside WSL first ([docs/INSTALL.md](docs/INSTALL.md))
and enter its path when prompted. For the game folder, pick the folder containing `Rayman Origins.exe` and
`GameData`; see [docs/WINDOWS_WIZARD.md](docs/WINDOWS_WIZARD.md). If Ubuntu was just installed, open it once to
finish its first-run setup, or restart Windows when the WSL installer asks.

**The Windows wizard says no game build was found** — for the portable release, re-download the Windows x64 ZIP and keep
`Rayman Origins Co-op.exe` and its DLLs beside `Rayman-Co-Op.bat`. For a source checkout, build the native exe in WSL
with `cd <checkout> && sh runtime/build-win.sh`, or build the WSL fallback with
`RAYMAN_GAME="<game folder>" SKIP_A64=1 sh tools/full_pipeline.sh`. A native exe at
`private/build-win/Rayman Origins Co-op.exe` or `%RAYMAN_NATIVE_EXE%` is enough; Play prefers it and only falls back to WSL when
no native exe exists.

**The installer says a patch does not apply** — your upstream checkout is not on the tested base. Reset it to the
`netplay` branch at commit `296644e`, or update the patches. Try the Windows wizard's restore option first if only
this mod was applied. The installer always prints the failing patch.

**Players desync, crash on start, or cannot see each other after START GAME** — first confirm everyone has the same
game version and data. We tested **Rayman.Origins.v1.0.32504-GOG**; Steam or other versions/editions are untested
and mixing them is unsupported. Then check UDP `7777` (or UDP over your virtual LAN) is not blocked.

**The build fails** — make sure the upstream tree built successfully before installing the mod, and run the installer
again with `--restore` if you want to get back to a clean tree.

More detail: [docs/INSTALL.md](docs/INSTALL.md) · [docs/PLAYING.md](docs/PLAYING.md) ·
[docs/PORT_FORWARDING.md](docs/PORT_FORWARDING.md) · [docs/WINDOWS_WIZARD.md](docs/WINDOWS_WIZARD.md)

## Repository layout

```
Rayman-Co-Op.bat   Windows setup/play wizard entry point (double-click)
scripts/     install.sh, Windows wizard (PowerShell + WSL helpers), first-time WSL bootstrap and the release packager
patches/     the two patches applied to the upstream runtime
assets/      icon, banner, social preview and screenshots
docs/        install, playing, port forwarding and Windows wizard guides
.github/     validation, release workflow and issue templates
```

## Development

The patches are tested against upstream `netplay` commit
[`296644e`](https://github.com/BelmanteGu/RaymanOriginsPCRecomp/commit/296644e2de4a58687b5b5b9c3d554c3dd71265ca).

```sh
# dry-run the patches against a clean upstream checkout
git clone --depth 1 --branch netplay https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git /tmp/upstream
sh scripts/install.sh --check /tmp/upstream

# build the source release archive locally
sh scripts/package.sh 0.3.0 dist

# build the portable Windows ZIP from a native build folder (adds the exe + DLLs)
sh scripts/package-windows.sh 0.3.0 ../RaymanOriginsPCRecomp/private/build-win dist
```

Tagging `v*` runs the release workflow, validates both patches against the upstream base, builds the source archives
and publishes them to GitHub Releases. The portable Windows ZIP is built from the tested native build with
`scripts/package-windows.sh` and attached to that release with its `.sha256` file.

## Credits and legal

- [BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp) — the PC recompilation,
  runtime and original netplay implementation.
- The online menu's original Portuguese strings and layout came from that project.
- Rayman Origins and all related characters and artwork are © Ubisoft. This is an unofficial fan project, not
  affiliated with or endorsed by Ubisoft.
- No game code, executables or playable game data are distributed here. The icon and screenshots are documentation
  assets; you still need your own copy of the game.

[MIT](LICENSE) for the installer, documentation and original changes in this repository.
