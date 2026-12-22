# Changelog

All notable changes to this mod are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/)
and the project uses [Semantic Versioning](https://semver.org/).

## [0.3.0] — 2026-12-21

### Added

- **Portable Windows x64 release:** `rayman-origins-coop-<version>-windows-x64.zip` contains the native
  `Rayman Origins Co-op.exe`, its DLLs, `Rayman-Co-Op.bat`, scripts, patches and docs. Players extract it, run
  `Rayman-Co-Op.bat`, choose their Rayman Origins folder and play. No WSL setup, patch step or compile is needed.
- **Windows-only wizard mode:** a folder with `.ray-coop-portable` or `Rayman Origins Co-op.exe` is detected as the
  portable bundle; Install / update, Play, Check, Restore and Show-Status work without a WSL distribution.
- **Source checkout targeting:** `Rayman-Co-Op.bat install -Target <checkout>` configures a native Windows source
  checkout directly, with or without WSL. Status reads the Windows folder without invoking `wsl.exe`.
- `scripts/package-windows.sh` builds the portable ZIP and `.sha256` from a `runtime/build-win.sh` output folder.

### Changed

- **Native Windows is a supported way to play.** The prebuilt exe was renamed to `Rayman Origins Co-op.exe`, and
  the wizard, docs and site now point at that name in preference to `rayman.exe`. When it is present, **Play**
  launches it directly with its working directory set to the exe folder instead of going through WSL. Status,
  Check, Setup Help, Usage and the site describe it as supported; portable and native-only builds skip patch checks.
- **Fastest install path is now the portable release.** README, `docs/INSTALL.md`, `docs/WINDOWS_WIZARD.md`,
  `docs/PLAYING.md`, `docs/PORT_FORWARDING.md` and the landing page lead with the prebuilt Windows ZIP; the WSL
  wizard is documented as the source-build / fallback path.
- `.bat` packaging includes the PowerShell wizard modules and helper scripts next to `Rayman-Co-Op.bat`.

## [0.2.0] — 2026-12-20

### Added

- **Windows setup and launch wizard:** double-click `Rayman-Co-Op.bat` to find a built RaymanOriginsPCRecomp
  checkout inside WSL, apply both co-op patches, rebuild the runtime, detect the game folder, save the setup, and
  launch through WSLg. Menu and command line cover install/update, play, check, restore, the online play guide,
  and first-time requirements; `-Yes` and `-NoPause` support scripts.
- **Fresh-PC first-run setup:** if WSL2/Ubuntu is missing, the wizard offers the official elevated
  `wsl --install -d Ubuntu --no-launch`. When no checkout exists it runs `scripts/bootstrap-wsl.sh` inside WSL to
  install Ubuntu build dependencies, clone the tested upstream commit into `/root/RaymanOriginsPCRecomp`, create
  the Python environment, prepare Vulkan header links/libshaderc and DXVK native, and run `tools/full_pipeline.sh`.
  Existing unbuilt checkouts can use the same automatic build; declining applies the patches with `--no-build`.
- `scripts/windows-launcher.ps1` and `scripts/coop-wsl.sh`: native Windows PowerShell UI plus a POSIX WSL helper
  with no extra PowerShell modules; detects `play-wsl.sh` in the checkout or applies tested Mesa Dozen / old
  dxvk-native environment, and launches with the game folder converted through `wslpath`.
- Full virtual LAN / mesh VPN tutorial for playing without router port forwarding: Tailscale, ZeroTier, Radmin
  VPN / Hamachi, using **ENTER ADDRESS** with the host's virtual IP, WSL placement, TCP + UDP `7777` requirements,
  and why game-accelerator VPNs such as PacketRaft are not a virtual LAN.
- [docs/WINDOWS_WIZARD.md](docs/WINDOWS_WIZARD.md), including the tested WSL2 Vulkan/DXVK launch wrapper.
- **Native Windows build detection:** the wizard's status/check reports `<checkout>\private\build-win\Rayman Origins Co-op.exe`
  or `$env:RAYMAN_NATIVE_EXE` when present. Native launch support is described in the Unreleased section above.

### Changed

- Documented the tested game copy as **`Rayman.Origins.v1.0.32504-GOG`** and clarified that every player must
  use the same game version, data and mod build; Steam and mixed GOG/Steam rooms are not tested.
- Release archive includes `Rayman-Co-Op.bat`; packaging sets executable bits for the WSL helper and preserves
  CRLF for Windows `.bat`/`.ps1` files.
- Expanded first-time setup, game-folder detection, restore and version-mismatch troubleshooting.
- Welcome banner now shows for every run (command line, menu, help, unknown command and error recovery), not only the
  interactive menu.
- First-time / fresh-PC setup is split into its own files with clear section names: welcome banner (`scripts\wizard-banner.ps1`),
  WSL installer (`scripts\wizard-wsl-installer.ps1`), fresh-PC setup (`scripts\wizard-setup.ps1`), shared helpers
  (`scripts\wizard-common.ps1`), game-folder detection (`scripts\wizard-game.ps1`) and actions (`scripts\wizard-actions.ps1`);
  every PowerShell file stays under 700 lines.
- Fresh-PC setup prints four labeled steps and every prompt/error now states what it does or why it stopped and what to try next.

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
