# Changelog

All notable changes to this mod are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/)
and the project uses [Semantic Versioning](https://semver.org/).

## [0.1.2] — 2026-12-20

### Added

- Dedicated port-forwarding guide (`docs/PORT_FORWARDING.md`) with router rule fields, Windows/Linux firewall commands,
  CGNAT check, WSL2 mirrored-vs-NAT steps and mesh-VPN fallback.

## [0.1.1] — 2026-12-20

### Changed

- Clarified that direct-IP play works across the internet, not only on a LAN: forward **both TCP `7777` and UDP
  `7777`** on the host, or use a mesh VPN. Added WSL2 double-NAT and CGNAT notes.
- Corrected the save documentation: the host's saves are copied into each client's session `netplay` folder; the
  client's normal saves are not overwritten.
- Updated the banner wording to mention internet direct IP.

## [0.1.0] — 2026-12-20

### Added

- English translation of every visible string in the online menu (`runtime/src/netplay_menu.c`).
- Redesigned menu overlay: header band, gold selection row, roster cards, player name plate, room address panel,
  empty-room state and footer hints.
- Installer (`scripts/install.sh`) with `--check`, `--no-build` and `--restore` modes.
- Release packaging script and GitHub Actions validation/release workflows.
- Repository icon, banner, social preview and in-game screenshot.
- Install, playing and troubleshooting documentation.

### Changed

- Netplay UDP packets are paced (`UDP_GAP_US`) instead of being sent on every pump.
- Netplay UDP socket uses a larger receive buffer and a bounded drain loop so a burst cannot stall a frame.
- A dropped TCP control connection no longer immediately ends the session when UDP input is available; `BYE`
  or a socket close still leaves the session cleanly.
- Optional `USF_NETDBG=1` packet tracing for diagnosing netplay connections.

### Notes

- Tested against `BelmanteGu/RaymanOriginsPCRecomp` `netplay` commit `296644e2de4a58687b5b5b9c3d554c3dd71265ca`.
- No game files, executables or lifted game code are included in this repository.
