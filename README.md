<div align="center">

<img src="assets/banner.png" alt="Rayman Origins — Online Co-Op" width="100%">

# Rayman Origins — Online Co-Op

**Play Rayman Origins with up to 3 friends, each on their own PC.**

[![Latest release](https://img.shields.io/github/v/release/ErfanBagheri404/Rayman-Origins-Co-Op-Online?style=flat-square&color=F89018)](https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20WSL-5C0A16?style=flat-square)](#requirements)
[![Players](https://img.shields.io/badge/players-2--4-F89018?style=flat-square)](#how-to-play)
[![License](https://img.shields.io/badge/license-MIT-5C0A16?style=flat-square)](LICENSE)

A small, source-only mod for [BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp):
a polished English online menu and a more resilient netplay session.

</div>

![The online co-op menu, opened with F2 in game](assets/screenshot-menu.png)

## What this is

This repository contains **patches, an installer and documentation** for the PC recompilation of Rayman Origins.
It does not contain the game, the recompiler, lifted game code, executables or playable game data.

The upstream project already has an online co-op beta on its `netplay` branch. This mod builds on that branch and adds:

- **A fully English online menu** — the original overlay was hard-coded Portuguese. Every title, button, roster label, hint and status message is now English.
- **A cleaner overlay** — layered wine-red panel, gold header rule, readable roster cards, a bright gold selection row and a footer with the controls.
- **More forgiving netplay transport** — paced UDP input packets, a larger receive buffer, a bounded receive loop, and input continuity if the TCP control connection drops.
- **Optional diagnostics** — set `USF_NETDBG=1` to print the netplay packet trace; it is completely off by default.

Everything is applied as two small patches against the upstream `netplay` branch, so the networking and game logic stay where they belong.

## Requirements

- A legal PC copy of **Rayman Origins** (Steam or Ubisoft Connect). The game files are read from your install; nothing is redistributed here.
- A working **RaymanOriginsPCRecomp** checkout on the `netplay` branch, built once.
- **Linux x86-64** with Vulkan 1.1, or **Windows with WSL2** (WSLg) and Vulkan.
- The upstream build dependencies (clang, SDL3, FFmpeg, Vulkan, Python venv). See the [upstream README](https://github.com/BelmanteGu/RaymanOriginsPCRecomp#playing-on-the-pc-linux).
- A LAN or internet connection. LAN discovery is automatic; across the internet players use **ENTER ADDRESS** with the host's IP (see [Play across the internet](#play-across-the-internet-different-cities)).

> This mod targets the Linux/WSL PC build. Android is not supported by this menu yet.

## Install

### 1. Get the upstream PC recomp working

If you do not already have a built checkout:

```sh
git clone https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git
cd RaymanOriginsPCRecomp
git checkout netplay
sh tools/full_pipeline.sh
```

The first build takes roughly 10 minutes. Follow the upstream README if you need the toolchain packages.

### 2. Apply this mod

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

Run the same executable as before:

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

**WSL2:** by default WSL2 sits behind an extra NAT layer, so forwarding ports only to Windows does not reach the game
inside the WSL distro. Either enable mirrored networking (`[wsl2]` / `networkingMode=mirrored` in
`C:\Users\<you>\.wslconfig`) so WSL shares the Windows interfaces, or install a mesh VPN inside the WSL distro and use
its IP. On the Windows Firewall, allow both TCP and UDP `7777`.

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

**The installer says a patch does not apply** — your upstream checkout is not on the tested base. Reset it to the
`netplay` branch at commit `296644e`, or update the patches. The installer always prints the failing patch.

**The build fails** — make sure the upstream tree built successfully before installing the mod, and run the installer
again with `--restore` if you want to get back to a clean tree.

More detail: [docs/INSTALL.md](docs/INSTALL.md) · [docs/PLAYING.md](docs/PLAYING.md) · [docs/PORT_FORWARDING.md](docs/PORT_FORWARDING.md)

## Repository layout

```
patches/     the two patches applied to the upstream runtime
scripts/     install.sh and the release packager
assets/      icon, banner, social preview and screenshot
docs/        install, playing and port forwarding guides
.github/     validation, release workflow and issue templates
```

## Development

The patches are tested against upstream `netplay` commit
[`296644e`](https://github.com/BelmanteGu/RaymanOriginsPCRecomp/commit/296644e2de4a58687b5b5b9c3d554c3dd71265ca).

```sh
# dry-run the patches against a clean upstream checkout
git clone --depth 1 --branch netplay https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git /tmp/upstream
sh scripts/install.sh --check /tmp/upstream

# build a release archive locally
sh scripts/package.sh 0.1.0 dist
```

Tagging `v*` runs the release workflow, validates both patches against the upstream base, builds the archives and
publishes them to GitHub Releases.

## Credits and legal

- [BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp) — the PC recompilation,
  runtime and original netplay implementation.
- The online menu's original Portuguese strings and layout came from that project.
- Rayman Origins and all related characters and artwork are © Ubisoft. This is an unofficial fan project, not
  affiliated with or endorsed by Ubisoft.
- No game code, executables or playable game data are distributed here. The icon and screenshot are documentation
  assets; you still need your own copy of the game.

[MIT](LICENSE) for the installer, documentation and original changes in this repository.
