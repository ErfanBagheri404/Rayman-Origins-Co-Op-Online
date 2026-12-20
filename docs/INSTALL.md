# Install guide

This mod is a pair of patches for the `netplay` branch of
[BelmanteGu/RaymanOriginsPCRecomp](https://github.com/BelmanteGu/RaymanOriginsPCRecomp). It does not ship the game or a
prebuilt executable.

## What you need

- Rayman Origins for PC (Steam or Ubisoft Connect), installed and readable on this machine.
- Linux x86-64 with Vulkan 1.1, or WSL2 with WSLg on Windows.
- A built `RaymanOriginsPCRecomp` checkout on the `netplay` branch. The tested base commit is
  `296644e2de4a58687b5b5b9c3d554c3dd71265ca`.
- Upstream build dependencies from the
  [upstream README](https://github.com/BelmanteGu/RaymanOriginsPCRecomp#playing-on-the-pc-linux):
  clang, SDL3, FFmpeg, Vulkan headers, Python virtualenv with the project requirements.

The upstream pipeline is the part that talks to the game files and generates lifted code under `private/`. That
output is large and game-derived and is never part of this repository.

## Step 1 — build upstream first

```sh
git clone https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git
cd RaymanOriginsPCRecomp
git checkout netplay
git rev-parse HEAD        # should be 296644e2de4a58687b5b5b9c3d554c3dd71265ca, or a later compatible netplay commit
sh tools/full_pipeline.sh
./private/build/rayman    # smoke test: the game should start
```

Wait until `full_pipeline.sh` finishes. It builds the lifted objects and runs `runtime/build.sh` at the end.

## Step 2 — install the mod

### From a release archive (recommended)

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

The pipeline compiles the patched runtime at the end.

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

From WSL, launch the game inside the WSL desktop session (WSLg) so the window and keyboard input are available.
See the upstream README for `RAYMAN_RES`, `RAYMAN_FULLSCREEN`, `RAYMAN_FPS` and `RAYMAN_TOUCH`.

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
