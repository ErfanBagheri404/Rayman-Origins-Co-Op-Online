#!/bin/sh
# First-time WSL setup for the Rayman Origins Online Co-Op wizard.
# Installs Ubuntu build requirements, the pinned upstream netplay checkout, the Python environment,
# DXVK native and the lifted game + runtime. Run as root inside the WSL distribution.
# Usage: sh scripts/bootstrap-wsl.sh <checkout-path> <game-folder>
set -eu

TARGET=${1:-}
GAME=${2:-}
UPSTREAM_URL=https://github.com/BelmanteGu/RaymanOriginsPCRecomp.git
BASE_COMMIT=296644e2de4a58687b5b5b9c3d554c3dd71265ca
DXVK_TAG=v3.1.1
DXVK_URL=https://github.com/doitsujin/dxvk.git
PY_PACKAGES='capstone==5.0.9 pefile==2024.8.26 pillow==13.0.0'
SDL3_FALLBACK_TAG=release-3.4.2
SDL3_FALLBACK_URL=https://github.com/libsdl-org/SDL.git

step() { printf '\n[bootstrap] %s\n' "$*"; }
die() { printf '[bootstrap] ERROR: %s\n' "$*" >&2; exit 1; }

[ -n "$TARGET" ] && [ -n "$GAME" ] || die 'usage: sh scripts/bootstrap-wsl.sh <checkout-path> <game-folder>'
case "$TARGET" in
    /*) ;;
    *) die "checkout path must be an absolute Linux path: $TARGET" ;;
esac
[ "$TARGET" != "/" ] || die 'refusing to use / as the checkout path'
TARGET=$(printf '%s' "$TARGET" | sed 's#/*$##')
GAME=$(printf '%s' "$GAME" | sed 's#/*$##')
[ "$(id -u)" -eq 0 ] || die "first-time setup installs packages and must run as root in WSL"
command -v apt-get >/dev/null 2>&1 || die 'this setup script supports Ubuntu/Debian WSL distributions with apt-get'
command -v wslpath >/dev/null 2>&1 || die 'wslpath is missing; this setup must run inside WSL'
[ -d "$GAME" ] || die "game folder not found in WSL: $GAME"
[ -f "$GAME/Rayman Origins.exe" ] || die "Rayman Origins.exe was not found in: $GAME"
[ -d "$GAME/GameData" ] || die "GameData was not found in: $GAME"
[ -d "$TARGET" ] || mkdir -p "$TARGET"
[ -d "$TARGET" ] || die "cannot create checkout directory: $TARGET"
if [ ! -e "$TARGET/runtime/src/netplay_session.c" ] && [ -n "$(ls -A "$TARGET" 2>/dev/null || true)" ]; then
    die "target folder exists but is not a RaymanOriginsPCRecomp checkout: $TARGET"
fi

# If the wizard prepares an existing checkout, keep its original owner instead of leaving root-owned files behind.
OWNER=$(stat -c '%u:%g' "$TARGET" 2>/dev/null || true)
restore_owner() {
    rc=$?
    if [ -n "$OWNER" ] && [ "$OWNER" != "0:0" ] && [ -d "$TARGET" ]; then
        chown -R "$OWNER" "$TARGET" 2>/dev/null || true
    fi
    exit "$rc"
}
trap restore_owner EXIT INT TERM

step 'Checking Ubuntu build requirements'
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
BASE_PACKAGES='build-essential clang git pkg-config ca-certificates zlib1g-dev
    libavformat-dev libavcodec-dev libswscale-dev libswresample-dev libavutil-dev libopus-dev
    libshaderc-dev libvulkan-dev python3-venv python3-pip meson ninja-build glslang-tools'
# shellcheck disable=SC2086
apt-get install -y --no-install-recommends $BASE_PACKAGES
if apt-cache show libsdl3-dev >/dev/null 2>&1; then
    apt-get install -y --no-install-recommends libsdl3-dev
else
    # Ubuntu 24.04 does not package SDL3; build the same 3.4.2 release into /usr/local.
    step 'SDL3 is not packaged for this Ubuntu release; building SDL3 into /usr/local'
    apt-get install -y --no-install-recommends cmake libx11-dev libxext-dev libxrandr-dev \
        libxcursor-dev libxi-dev libxfixes-dev libxss-dev libwayland-dev libxkbcommon-dev \
        libegl1-mesa-dev libgles2-mesa-dev
    SDL3_SRC=/usr/local/src/SDL-$SDL3_FALLBACK_TAG
    if [ ! -x /usr/local/lib/libSDL3.so ]; then
        if [ ! -d "$SDL3_SRC/.git" ]; then
            git clone --depth 1 --branch "$SDL3_FALLBACK_TAG" "$SDL3_FALLBACK_URL" "$SDL3_SRC"
        fi
        (cd "$SDL3_SRC" && cmake -S . -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr/local \
            -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF -DSDL_INSTALL_TESTS=OFF \
            && ninja -C build install)
        ldconfig
    fi
fi

step 'Preparing the tested upstream netplay checkout'
if [ ! -d "$TARGET/.git" ]; then
    git clone --branch netplay "$UPSTREAM_URL" "$TARGET"
    git -C "$TARGET" checkout --detach "$BASE_COMMIT"
else
    if ! git -C "$TARGET" cat-file -e "$BASE_COMMIT^{commit}" 2>/dev/null; then
        git -C "$TARGET" fetch --depth 1 origin "$BASE_COMMIT"
    fi
    [ -f "$TARGET/runtime/src/netplay_session.c" ] || die "target exists but has no upstream source files: $TARGET"
fi

step 'Creating the Python environment (capstone, pefile, pillow)'
VENV_PY="$TARGET/.venv/bin/python"
if [ ! -x "$VENV_PY" ] || ! "$VENV_PY" -I -c 'import capstone, pefile, PIL' >/dev/null 2>&1; then
    [ -x "$VENV_PY" ] || python3 -m venv "$TARGET/.venv"
    # shellcheck disable=SC2086
    "$VENV_PY" -m pip install --disable-pip-version-check --no-input -q $PY_PACKAGES
fi

step 'Preparing Vulkan headers for runtime/build.sh'
mkdir -p "$TARGET/private/include"
if [ ! -e "$TARGET/private/include/vulkan" ]; then
    ln -sfn /usr/include/vulkan "$TARGET/private/include/vulkan"
fi
if [ ! -e "$TARGET/private/include/vk_video" ]; then
    ln -sfn /usr/include/vk_video "$TARGET/private/include/vk_video"
fi
[ -f "$TARGET/private/include/vulkan/vulkan.h" ] || die 'Vulkan headers are missing under /usr/include/vulkan'
[ -f "$TARGET/private/include/vk_video/vulkan_video_codec_h264std.h" ] || die 'Vulkan video headers are missing under /usr/include/vk_video'

# runtime/build.sh links -lshaderc_shared; Debian/Ubuntu package only the versioned libshaderc.so symlink.
MULTIARCH=$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || gcc -print-multiarch)
if [ ! -e "/usr/lib/$MULTIARCH/libshaderc_shared.so" ] && [ -f "/usr/lib/$MULTIARCH/libshaderc.so" ]; then
    ln -s libshaderc.so "/usr/lib/$MULTIARCH/libshaderc_shared.so"
fi

step 'Checking the DXVK native bridge'
DXVK_LIB="$TARGET/private/deps/dxvk/build-native/src/d3d9/libdxvk_d3d9.so"
OLD_DXVK=''
for p in "$HOME/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so" \
         /root/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so; do
    if [ -f "$p" ]; then OLD_DXVK=$p; break; fi
done
if [ -e "$DXVK_LIB" ]; then
    echo '[bootstrap] checkout already has its DXVK 3.1.1 native library'
elif [ -n "$OLD_DXVK" ]; then
    echo "[bootstrap] using the existing Vulkan 1.2 fallback DXVK 1.9.2 build: $OLD_DXVK"
else
    mkdir -p "$TARGET/private/deps"
    if [ ! -d "$TARGET/private/deps/dxvk/.git" ]; then
        git clone --depth 1 --branch "$DXVK_TAG" --recurse-submodules --shallow-submodules \
            "$DXVK_URL" "$TARGET/private/deps/dxvk"
    fi
    (
        cd "$TARGET/private/deps/dxvk"
        if [ ! -d build-native ]; then
            meson setup build-native --buildtype release \
                -Denable_d3d9=true -Denable_d3d8=false -Denable_d3d10=false -Denable_d3d11=false -Denable_dxgi=false \
                -Dnative_sdl3=enabled -Dnative_sdl2=disabled -Dnative_glfw=disabled
        fi
        ninja -C build-native
    )
    [ -e "$DXVK_LIB" ] || die "DXVK build finished without producing $DXVK_LIB"
fi

if [ ! -f "$TARGET/private/build/rayman" ]; then
    step 'Building the lifted game and runtime (tools/full_pipeline.sh; first run takes several minutes)'
    (cd "$TARGET" && RAYMAN_GAME="$GAME" SKIP_A64=1 sh tools/full_pipeline.sh)
fi
[ -f "$TARGET/private/build/rayman" ] || die "upstream pipeline finished without producing private/build/rayman"
echo "[bootstrap] ready: $TARGET/private/build/rayman"
