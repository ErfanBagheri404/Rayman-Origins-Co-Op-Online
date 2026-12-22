# Windows wizard (`Rayman-Co-Op.bat`)

`Rayman-Co-Op.bat` is a double-click setup and launch helper for Windows players. The portable **Windows x64**
release already contains `Rayman Origins Co-op.exe` and its DLLs: the wizard only asks for your game folder and
launches it directly, with no WSL or compiler. It never ships the game itself.

For a source install, the wizard can also install WSL2 + Ubuntu, install the Ubuntu build requirements, clone and
build the tested upstream commit, apply this repository's two patches, rebuild the runtime, remember where the game
is installed, and launch it. With an existing checkout it uses that instead.

The release folder must stay together: `Rayman-Co-Op.bat`, `Rayman Origins Co-op.exe`, its DLLs, and `scripts\`
(the wizard modules, `coop-wsl.sh` and `bootstrap-wsl.sh`) all belong beside each other. Windows 10/11 x64 with
Windows PowerShell 5.1 are required. WSL2 (WSLg) is needed only for a source build or the WSL fallback; the portable
release needs neither.

## Supported platforms

| Platform | Status | Notes |
|---|---|---|
| **Windows 10/11 x64** | **Supported** | The portable release launches the native Windows exe directly; no WSL is needed. The source wizard can also build and run the Linux game inside **WSL2 + WSLg**. Needs Windows PowerShell 5.1; tested on Windows 11. |
| **Linux x86-64** | **Supported** | Native Linux build using `scripts/install.sh`; this PowerShell wizard is Windows-only. Requires Vulkan 1.1. |
| **Native Windows x64** | **Supported** | The release ZIP includes `Rayman Origins Co-op.exe`. A source build can use `<checkout>\private\build-win\Rayman Origins Co-op.exe` or `%RAYMAN_NATIVE_EXE%`. If no native exe is present, Play falls back to the WSL build. |
| **Android** | **Not supported by this mod** | Upstream has an Android port, but this mod's menu and re-exec/session flow target Linux/WSL PC only. |
| **macOS** | **Not supported** | Neither the upstream PC recomp nor this mod targets macOS. |

## Tested game version

We tested with **`Rayman.Origins.v1.0.32504-GOG`**, the DRM-free GOG install of Rayman Origins for PC. A valid game
folder contains `Rayman Origins.exe` and `GameData\`; a GOG copy also has `goggame-1207659234.info`.

- **All players must use the same game version and game data**, plus the same mod build. Mixing versions or editions
  can desync or fail when the session starts.
- Use GOG `1.0.32504` on every PC if possible; that is the configuration we tested.
- Steam `1.0.32504` is the same game generation, but this repository has not tested a Steam copy or mixed
  GOG/Steam rooms.
- The Windows executable reports `FileVersion 0`, so the wizard cannot check the game version for you. Confirm it
  before inviting friends.

The wizard prints this reminder before every launch.

## First run

Double-click **`Rayman-Co-Op.bat`** (or run it from a terminal with no arguments). The welcome banner is shown on every
run (command line, menu, help and error recovery).

**Portable release:** choose **[1] Install / update**, select your Rayman Origins folder, and the wizard saves the
path. Choose **[2] Play online co-op** to start `Rayman Origins Co-op.exe`. There is no WSL step, no patch step and no
compile. The game folder must contain `Rayman Origins.exe` and `GameData`; the wizard only reads it.

**Source checkout:** on a PC with no saved setup the install flow starts automatically and prints four labeled steps:
1/4 choose WSL and checkout, 2/4 prepare the checkout and build requirements, 3/4 apply the patches and rebuild the
runtime, 4/4 verify and save the setup. Every prompt says what your answer changes, and every error says what failed
and what to try next.

1. **Find WSL.** It lists your WSL distributions. With one distribution it uses it automatically; with several it
   shows a numbered list and defaults to the first one that is not `docker-*`. If no distribution exists it offers
   to run `wsl --install -d Ubuntu --no-launch` through an elevated Windows prompt. Approve it, restart Windows if
   asked, then double-click `Rayman-Co-Op.bat` again to resume.
2. **Check Ubuntu is ready.** It reads the default WSL user. On a brand-new Ubuntu install, finish the Ubuntu
   first-run username/password prompt once if Windows asks; the wizard can also continue as `root` until that is done.
3. **Find the upstream checkout.** It searches as the WSL default user and as `root` for a folder containing
   `runtime/src/netplay_session.c` and `runtime/src/netplay_menu.c`. Common paths include
   `~/RaymanOriginsPCRecomp` and `/root/RaymanOriginsPCRecomp`.
4. **Set up upstream automatically if none exists.** It offers first-time setup in the chosen distro as `root`:
   installs clang/build tools/FFmpeg/SDL3/Vulkan headers and `python3-venv`, clones upstream `netplay` at
   `296644e2de4a58687b5b5b9c3d554c3dd71265ca` into `/root/RaymanOriginsPCRecomp`, creates `.venv` with
   capstone/pefile/pillow, prepares the Vulkan header links and libshaderc symlink, prepares DXVK native (or
   preserves an existing older fallback), and runs `tools/full_pipeline.sh`. This is the 10–20 minute first build;
   its output is shown live. If you decline, you can enter an existing WSL or Windows checkout path instead.
5. **Inspect it.** It prints the upstream commit, patch state, whether `private/build/rayman` exists, and which
   launch/DXVK/Mesa pieces it can see.
6. **Apply the patches and rebuild.** This runs `scripts/install.sh <checkout>` inside WSL. A normal rebuild takes
   under a minute because the lifted objects under `private/obj/` are reused. For an existing checkout that was
   never built, it offers the same automatic requirements + `tools/full_pipeline.sh`; declining applies the patches
   with `install.sh --no-build` and leaves the build for later.
7. **Verify.** It checks that both patches are installed and that the binary is present, saves the setup under
   `%LOCALAPPDATA%\RaymanCoOp\settings.json`, then asks whether to launch.

First-time setup needs a legal Rayman Origins PC folder (containing `Rayman Origins.exe` and `GameData`) because
the upstream pipeline reads the game files. The automatic bootstrap does **not** install Mesa Dozen under
`/opt/mesa-dzn` or guarantee GPU-specific WSL Vulkan graphics; if the game exits before a window opens, follow
[INSTALL.md](INSTALL.md#wsl2-graphics-and-launch-wrapper). See also the tested wrapper below.

## Menu

| Option | What it does |
|---|---|
| `[1] Install / update the co-op mod` | Portable release: asks for the game folder and saves the portable setup. Source build: reuses the saved setup or lets you pick another WSL distribution/checkout, checks the patches, applies them if needed, rebuilds the runtime, saves settings, and offers to launch. |
| `[2] Play online co-op` | Uses the saved setup and launches the native Windows exe when present, otherwise the WSL build. Waits for the game to exit. On first launch it detects your game folder (Steam default/library folders, GOG registry, and common drive folders) or asks you for the folder with `Rayman Origins.exe` and `GameData`. |
| `[3] Check my setup` | Portable release: shows the Windows build folder, exe, game folder and readiness. Source build: shows WSL distribution/user, checkout, tested base commit, patch state, game binary, lifted objects, launch script, DXVK native, Mesa Dozen, the native Windows build and game folder. A native exe counts as a game build even when the WSL binary is absent. |
| `[4] Restore the original online mode` | Source build: runs `scripts/install.sh --restore` to put the backed-up upstream files back and rebuild. Portable release: explains that the exe is prebuilt and points you to your normal game launcher. |
| `[5] Online play guide` | LAN, direct-IP internet play (TCP + UDP `7777`) and virtual LAN / mesh VPN steps. |
| `[6] First-time requirements / troubleshooting` | What to install, the tested commits/version, and common failure fixes. |
| `[0] Exit` | Close the wizard. |

While the game is running, keep the wizard/terminal window open; closing it can close the game with it. A native
Windows game opens its own window; the WSL fallback opens through WSLg.

## Command line

```
Rayman-Co-Op.bat                 open the menu (first run starts setup)
Rayman-Co-Op.bat install         install/update the portable setup, or find/choose a WSL checkout
Rayman-Co-Op.bat play            launch the native Windows exe if present, else the WSL build (detects a game folder if not saved)
Rayman-Co-Op.bat check           print setup status; exit 0 only when ready to play
Rayman-Co-Op.bat restore         restore original upstream online files
Rayman-Co-Op.bat guide           print the online play guide
Rayman-Co-Op.bat help            show usage
```

Switches:

- `-Yes` — accept detected/default answers (`install -Yes` picks the default WSL distribution, the found checkout,
  and the detected game folder where possible).
- `-NoPause` — do not wait for Enter at the end; useful from scripts. Errors still exit non-zero.
- `-Target <folder>` — configure a native Windows source checkout directly, for example
  `Rayman-Co-Op.bat install -Target E:\RaymanOriginsPCRecomp`.

For example, a desktop shortcut with `Rayman-Co-Op.bat play` launches the saved setup directly.

## How launching works

### Native Windows build (preferred)

The wizard checks the portable `Rayman Origins Co-op.exe` beside `Rayman-Co-Op.bat`, then
`$env:RAYMAN_NATIVE_EXE`, then `<checkout>\private\build-win\Rayman Origins Co-op.exe` (read directly for a Windows
checkout path, or inside WSL for a WSL checkout). When the executable exists, status and Check show
**Native Windows build: found**, and Play starts it directly on Windows:

```
Start-Process -FilePath <native exe> -ArgumentList '"<game folder>"' -WorkingDirectory (Split-Path -Parent <native exe>) -PassThru
```

Play waits for the process to exit, reports a start failure or non-zero exit code, and does **not** use WSL for that
launch. The WSL build is ignored while a native exe exists, even if `private/build/rayman` is missing. Rebuild the
native exe inside WSL with `cd <checkout> && sh runtime/build-win.sh`; keep its DLLs beside `Rayman Origins Co-op.exe` in
`private\build-win`.

### WSL fallback

When no native exe is found, Play launches the WSL build. If the checkout contains `play-wsl.sh`, the wizard runs it
with the game folder as its argument. This is the supported hook for a machine that needs custom WSL graphics
environment variables. Otherwise the wizard launches `private/build/rayman` directly:

- If `/opt/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json` exists, it exports the Mesa Dozen ICD, its library path
  and `MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA` (when those variables are not already set).
- If the checkout has no default DXVK library under
  `private/deps/dxvk/build-native/src/d3d9/`, it looks for the older
  `$HOME/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so` and uses it with `DXVK_WSI_DRIVER=SDL2`.
- Otherwise it uses the checkout's default runtime setup.

The game folder is converted to a WSL path with `wslpath` before the runtime is started.

### Tested WSL launch wrapper

The setup we tested on Windows 11 / WSL2 (NVIDIA GPU, Mesa Dozen under `/opt/mesa-dzn`, and a dxvk-native 1.9.2b
build under `/root/dxvk-native-192`) used this wrapper at the checkout root so the wizard would call it
automatically:

```sh
#!/bin/sh
# Rayman Origins (PC recomp) on WSL2: Vulkan through Mesa Dozen (D3D12 / GPU-PV), WSLg window.
cd /root/RaymanOriginsPCRecomp
export USF_DXVK_LIB=/root/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so
export DXVK_WSI_DRIVER=SDL2
export LD_LIBRARY_PATH=/opt/mesa-dzn/lib/x86_64-linux-gnu:/usr/lib/wsl/lib
export VK_DRIVER_FILES=/opt/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json
export MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA
exec private/build/rayman "$@"
```

Adjust the paths to your checkout and builds. The DXVK 3.1.1 native bridge needs a Vulkan 1.3 driver; if your WSL
graphics stack only exposes Vulkan 1.2 (as with Dozen here), the older 1.9.2b dxvk-native library is the fallback.
The upstream `tools/full_pipeline.sh` builds the lifted game objects and runtime, not DXVK native or Mesa, so
expect to set that up separately for WSL. See [INSTALL.md](INSTALL.md#wsl2-graphics-and-launch-wrapper) for the
short version.

## Settings and files

- Saved setup: `%LOCALAPPDATA%\RaymanCoOp\settings.json` (WSL distro, WSL user, checkout path, game folder).
  Delete it to reset the wizard; the next run starts setup again. If the saved checkout is no longer accessible,
  the wizard searches again instead of failing immediately.
- Patches live only in the checkout's `runtime/src/netplay_menu.c` and `runtime/src/netplay_session.c`.
- Backups made by the shell installer: `<checkout>/private/coop-install-backup/`.
- The wizard never installs into or edits files inside the Windows game folder. The game and DXVK may write
  their own log/cache files there when launched.

## Troubleshooting

- **`wsl.exe was not found` / no distributions** — accept the wizard's WSL2 + Ubuntu install prompt (or run
  `wsl --install -d Ubuntu` in an Administrator terminal), reboot if asked, finish Ubuntu first-run setup, then
  rerun `Rayman-Co-Op.bat`; first-time setup resumes. Very old Windows 10 builds may need to install WSL manually
  from Microsoft before the wizard can continue.
- **No checkout found** — accept the automatic first-time setup inside WSL, or type an existing checkout's WSL or
  Windows path when prompted. The automatic path installs packages, clones the tested commit, creates `.venv`,
  prepares Vulkan headers/DXVK and runs `tools/full_pipeline.sh`.
- **`The co-op patches do not apply`** — upstream changed a patched file, or the tree is partly patched. Try the
  tested commit `296644e2de4a58687b5b5b9c3d554c3dd71265ca` in a separate clone, or run Restore if only this mod was
  applied.
- **`No game build was found` / `not built yet`** — neither the native Windows exe nor the WSL runtime exists. Build
  the native exe inside WSL with `cd <checkout> && sh runtime/build-win.sh`; or rerun Install / update and accept the
  automatic build, or inside WSL run `RAYMAN_GAME="<game folder>" sh tools/full_pipeline.sh`; then install again.
  Declining the build applies the patches with `install.sh --no-build` and keeps warning until built.
- **Native game exits before a window opens** — rebuild `private\build-win` in WSL with `sh runtime/build-win.sh`
  and confirm its DLLs are beside `Rayman Origins Co-op.exe`, then retry. If it opened the stock menu instead, rerun Install /
  update so the co-op patches apply to that checkout.
- **WSL game exits before a window opens** — check WSLg, Vulkan (Mesa Dozen) and DXVK. First-time setup prepares build
  requirements and DXVK, but not Mesa Dozen under `/opt/mesa-dzn`; use the tested wrapper above and run the game
  once from WSL directly to read the full error.
- **First-time setup fails** — read the WSL output shown in the wizard. It names the failing stage; rerun after
  fixing it and completed downloads/builds are reused. For manual steps see [INSTALL.md](INSTALL.md).
- **Room fills, then stalls after START GAME** — TCP reached the host but UDP `7777` did not. Forward both TCP and
  UDP `7777`, or use a virtual LAN/mesh VPN that carries UDP.
- **Version mismatch** — ensure every player has the same game version and data (tested:
  `Rayman.Origins.v1.0.32504-GOG`) and the same mod build.
- **Restore fails with `no backup found`** — the checkout was patched by an earlier/manual method without
  `private/coop-install-backup/`. Re-apply the original upstream files with `git checkout -- runtime/src/...` in
  that checkout if you do not need to preserve other edits, then rebuild.
