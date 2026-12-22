# Install guide

This mod is a pair of patches for the `netplay` branch of
[BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp). The release page also
publishes a **portable Windows x64 build** (`Rayman Origins Co-op.exe` plus its DLLs) for players who do not want to
compile the PC recomp. The game itself is never redistributed.

## Supported platforms

| Platform | Status | Notes |
|---|---|---|
| **Windows 10/11 x64** | **Supported** | Download the portable Windows x64 release and run `Rayman-Co-Op.bat`; no WSL is needed. The source wizard can also launch a native exe or fall back to the Linux game inside **WSL2 + WSLg**. Requires Windows PowerShell 5.1; tested on Windows 11. |
| **Linux x86-64** | **Supported** | Build natively; requires **Vulkan 1.1**. Apply the mod with `scripts/install.sh`. |
| **Native Windows x64** | **Supported** | The release ZIP includes `Rayman Origins Co-op.exe`. A source build can use `<checkout>\private\build-win\Rayman Origins Co-op.exe` or `%RAYMAN_NATIVE_EXE%`. If no native exe is present, Play falls back to the WSL build. |
| **Android** | **Not supported by this mod** | Upstream has an Android port, but this mod's re-exec/session flow and menu target the Linux/WSL PC build only. |
| **macOS** | **Not supported** | Neither the upstream PC recomp nor this mod targets macOS. |

## What you need

- Rayman Origins for PC, installed and readable on this machine. **Tested: `Rayman.Origins.v1.0.32504-GOG`** (GOG
  DRM-free). Every player must use the same game version and game data, plus the same mod build; mixing versions
  or GOG/Steam editions in one room can desync or fail to start. The wizard cannot read a useful version number
  from the executable, so check your copy yourself.
- Linux x86-64 with Vulkan 1.1, or **Windows 10/11 (x64)** with Windows PowerShell 5.1. On Windows, Play launches a
  native Windows exe if present, otherwise **WSL2 + WSLg** is required for the WSL fallback.
- **Easiest:** the portable **Windows x64** release ZIP. It includes `Rayman Origins Co-op.exe` and its DLLs, so
  you do not need WSL or an upstream checkout.
- **From source (optional):** a built `RaymanOriginsPCRecomp` checkout on the `netplay` branch: either a native
  Windows exe (`private\build-win\Rayman Origins Co-op.exe`) or a WSL build (`private/build/rayman`). The tested
  base commit is `296644e2de4a58687b5b5b9c3d554c3dd71265ca`. On first run the Windows wizard can prepare and build
  the WSL runtime for you (about 10–20 minutes and several hundred MB of downloads). To build the native exe inside
  WSL, run `cd <checkout> && sh runtime/build-win.sh`.
- Upstream build dependencies from the
  [upstream README](https://github.com/BelmanteGu/RaymanOriginsPCRecomp#playing-on-the-pc-linux):
  clang, SDL3, FFmpeg, Vulkan headers, Python virtualenv with the project requirements. The Windows first-time
  bootstrap installs these in Ubuntu automatically.

The upstream pipeline is the part that talks to the game files and generates lifted code under `private/`. That
output is large and game-derived and is never part of this repository.

## Fastest path — portable Windows release

1. Download `rayman-origins-coop-<version>-windows-x64.zip` from the latest release.
2. Extract the whole folder; keep `Rayman Origins Co-op.exe`, its DLLs and `Rayman-Co-Op.bat` together.
3. Double-click `Rayman-Co-Op.bat`, choose **[1] Install / update**, and select your Rayman Origins folder.
4. Choose **[2] Play online co-op**.

The wizard saves the game-folder path and launches the native exe directly. Nothing in the game folder is modified,
and WSL is not involved. Continue below only if you want to build the source mod yourself.

## Step 1 — build upstream first (source install)

**Windows/WSL2 shortcut:** the wizard can do this step automatically when it finds no checkout. On first run it
installs WSL2 + Ubuntu if needed (with your approval), then installs the Ubuntu build packages, clones the tested
`netplay` commit into `/root/RaymanOriginsPCRecomp`, creates `.venv`, prepares the Vulkan/DXVK pieces, and runs
`tools/full_pipeline.sh`. WSLg graphics still depend on your machine; see
[WSL2 graphics](#wsl2-graphics-and-launch-wrapper) if the WSL game exits before a window. A native Windows exe can
be rebuilt in WSL with `cd <checkout> && sh runtime/build-win.sh` and does not use WSLg.

To build it yourself (Linux, or Windows without the automatic bootstrap):

```sh
git clone --branch netplay https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git
cd RaymanOriginsPCRecomp
git rev-parse HEAD        # 296644e2de4a58687b5b5b9c3d554c3dd71265ca, or a later compatible netplay commit
sh tools/full_pipeline.sh
./private/build/rayman    # smoke test: the game should start
```

Wait until `full_pipeline.sh` finishes. It builds the lifted objects and runs `runtime/build.sh` at the end.

## Step 2 — install the mod

### Windows: double-click the wizard

For the portable release, extract the ZIP and double-click **`Rayman-Co-Op.bat`**; choose **[1] Install / update**
and select your game folder. No WSL setup or compile is needed.

For a source build, extract the release folder and double-click **`Rayman-Co-Op.bat`**. On a fresh PC the wizard
offers to install WSL2/Ubuntu and run the first-time WSL bootstrap above, then applies both patches, rebuilds the
runtime, finds your game folder, and launches the game. With an existing built checkout it uses that instead.
When a native Windows exe is present (`private\build-win\Rayman Origins Co-op.exe` or `%RAYMAN_NATIVE_EXE%`), **Play** launches it
directly; otherwise it runs the WSL build through WSLg. Its menu also checks status, restores upstream, and prints
the online play guide. Setup still needs a legal PC game copy; WSL Vulkan/DXVK graphics remain hardware-specific.
Full walkthrough: [docs/WINDOWS_WIZARD.md](WINDOWS_WIZARD.md).

The bootstrap is also available directly inside WSL (as `root`, or through the wizard):

```sh
sh /mnt/e/path/to/release/scripts/bootstrap-wsl.sh /root/RaymanOriginsPCRecomp "/mnt/f/rayman origins"
```

It installs Ubuntu build packages, the pinned upstream checkout, Python packages, Vulkan headers/DXVK native,
and runs the pipeline. It is safe to rerun; existing downloads and built objects are reused. It is separate from
`install.sh`, which only applies this repository's two patches and rebuilds the runtime.

### From a release archive (shell installer, Linux / WSL)

```sh
curl -L -o coop.tar.gz \
  https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest/download/rayman-origins-coop.tar.gz
tar -xzf coop.tar.gz
sh rayman-origins-coop-*/scripts/install.sh ../RaymanOriginsPCRecomp
```

### From a clone

```sh
git clone https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online.git
sh Rayman-Origins-Co-Op-Online/scripts/install.sh ../RaymanOriginsPCRecomp
```

By default the installer rebuilds the runtime after applying the patches:

```sh
cd ../RaymanOriginsPCRecomp
sh runtime/build.sh
```

The rebuild takes well under a minute on a normal desktop because the expensive lifting work and the lifted objects
under `private/obj/` are reused.

### If you only have the source checkout (not built yet)

The installer still applies the two patches, then stops before building and tells you to run the upstream pipeline:

```sh
sh scripts/install.sh --no-build /path/to/RaymanOriginsPCRecomp
cd /path/to/RaymanOriginsPCRecomp
sh tools/full_pipeline.sh
```

The pipeline compiles the patched runtime at the end. In the Windows wizard, accepting the automatic build for
an unbuilt checkout runs this full setup; declining it applies the patches with `install.sh --no-build` and
reminds you how to build later.

## Options

```sh
sh scripts/install.sh --check  <upstream>   # only verify that both patches apply
sh scripts/install.sh --no-build <upstream> # apply patches, skip runtime/build.sh
sh scripts/install.sh --restore <upstream>  # put the original runtime files back and rebuild
sh scripts/install.sh --help
```

The installer stores clean copies of the two original files in `private/coop-install-backup/`. `--restore` copies
them back and removes the backup.

## What gets changed

| Patch | File | Change |
|---|---|---|
| `0001-english-online-ui.patch` | `runtime/src/netplay_menu.c` | English strings and redesigned overlay |
| `0002-netplay-session-hardening.patch` | `runtime/src/netplay_session.c` | UDP pacing, bounded receive, control-channel drop handling, opt-in `USF_NETDBG` traces |

Nothing else in the upstream tree is modified. The patched files are ordinary runtime C sources; no binaries are
committed or downloaded by the installer.

## Manual install

If you prefer not to use the installer:

```sh
cd /path/to/RaymanOriginsPCRecomp
mkdir -p private/coop-install-backup
cp runtime/src/netplay_menu.c    private/coop-install-backup/netplay_menu.c.orig
cp runtime/src/netplay_session.c private/coop-install-backup/netplay_session.c.orig
git apply /path/to/patches/0001-english-online-ui.patch
git apply /path/to/patches/0002-netplay-session-hardening.patch
sh runtime/build.sh
```

## Run

```sh
cd /path/to/RaymanOriginsPCRecomp
./private/build/rayman
```

The game finds your Steam install automatically; pass the game folder if needed:

```sh
./private/build/rayman "/path/to/Rayman Origins"
```

On Windows, the wizard launches the native `private\build-win\Rayman Origins Co-op.exe` (or `%RAYMAN_NATIVE_EXE%`) directly when
present. If no native exe exists, launch the WSL build inside the WSL desktop session (WSLg) so the window and
keyboard input are available. The Windows wizard (`Rayman-Co-Op.bat`) does this for you; see
[WINDOWS_WIZARD.md](WINDOWS_WIZARD.md). See the upstream README for `RAYMAN_RES`, `RAYMAN_FULLSCREEN`, `RAYMAN_FPS`
and `RAYMAN_TOUCH`.

## WSL2 graphics and launch wrapper

This section is needed only for the **WSL fallback** (or direct Linux/WSL play). A native Windows exe launched by
the wizard does not use WSL2, WSLg or DXVK native. For the WSL fallback, the upstream `tools/full_pipeline.sh`
compiles the lifted game and the runtime, but it does not install or build the WSL Vulkan stack. A WSL2 game needs
WSLg, a Vulkan driver (on NVIDIA WSL2, Mesa Dozen through D3D12/GPU-PV built from source can be needed because the
Windows WSL driver may expose no Vulkan ICD), and a DXVK native library. This is separate from the co-op mod.

The configuration we tested with this mod:

- Windows 11 + WSL2 with WSLg, WSL distro default user `root`.
- Mesa Dozen installed under `/opt/mesa-dzn`, exposing Vulkan 1.2 (not Vulkan 1.3).
- dxvk-native **1.9.2b** built under `/root/dxvk-native-192` (old, but works with the Vulkan 1.2 Dozen driver).
  The default DXVK 3.1.1 native library requires Vulkan 1.3.
- A `play-wsl.sh` wrapper in the checkout root:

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

Adjust paths to your checkout and builds. The Windows wizard detects a `play-wsl.sh` in the checkout root and
calls it with the game folder; without one, it launches with auto-detected Dozen/DXVK environment where present.
The first-time WSL bootstrap symlinks `private/include/vulkan` and `private/include/vk_video` from the system
Vulkan headers and creates `libshaderc_shared.so` next to the system `libshaderc.so` when needed. It checks out
DXVK 3.1.1 and builds it only when no existing `/root/dxvk-native-192` fallback or checkout DXVK library is
present; an existing Vulkan 1.2 fallback is preserved. Mesa Dozen under `/opt/mesa-dzn` is not installed
automatically. If the game exits before a window appears, run the wrapper once directly inside WSL (or
`private/build/rayman`) to read the full Vulkan/DXVK error and follow this section.

## Keeping or removing the mod

- **Keep up to date:** pull the latest upstream `netplay` branch. If upstream changes either patched file, run
  `scripts/install.sh --restore` first, pull, then install the mod again.
- **Go back to stock online beta:** `sh scripts/install.sh --restore /path/to/RaymanOriginsPCRecomp`.
- **Clean clone option:** since the patches are small, you can also work on a separate clone of the upstream repo
  for online play and leave another clone untouched.

## Legal

Rayman Origins and its artwork are © Ubisoft. This is an unofficial fan project and is not affiliated with or
endorsed by Ubisoft. You must own a copy of the game. No game files, executables or lifted game code are included in
this repository.
