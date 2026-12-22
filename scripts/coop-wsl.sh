#!/bin/sh
# WSL-side helper for Rayman-Co-Op.bat / windows-launcher.ps1.
# Prints machine-readable key=value lines for "status"; install/restore/launch stream their normal output.
set -u

BASE_COMMIT=296644e2de4a58687b5b5b9c3d554c3dd71265ca
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

die() {
    echo "coop-wsl: $*" >&2
    exit 1
}

resolve_path() {
    p=${1:-}
    [ -n "$p" ] || die "empty path"
    p=$(printf '%s' "$p" | sed 's#[/\\][/\\]*$##')
    [ -n "$p" ] || p=/
    case $p in
        /*) printf '%s\n' "$p" ;;
        [A-Za-z]:[\\/]*|\\\\*) wslpath -u "$p" 2>/dev/null || die "cannot convert Windows path: $p" ;;
        *) printf '%s\n' "$p" ;;
    esac
}

is_target() {
    [ -d "$1" ] && [ -f "$1/runtime/src/netplay_session.c" ] && [ -f "$1/runtime/src/netplay_menu.c" ]
}

patch_state() {
    target=$1
    out=$(sh "$SCRIPTS/install.sh" --check "$target" 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ]; then
        case $out in
            *"Already installed"*) printf 'installed' ;;
            *) printf 'clean' ;;
        esac
    else
        printf 'conflict'
    fi
}

cmd_find_target() {
    for p in \
        "$HOME/RaymanOriginsPCRecomp" \
        "$HOME/rayman-origins-pcrecomp" \
        "$HOME/RaymanOriginsPCRecomp-netplay" \
        "$HOME/Projects/RaymanOriginsPCRecomp" \
        "$HOME/projects/RaymanOriginsPCRecomp" \
        "$HOME/dev/RaymanOriginsPCRecomp" \
        "$HOME/src/RaymanOriginsPCRecomp" \
        "/root/RaymanOriginsPCRecomp" \
        "/opt/RaymanOriginsPCRecomp" \
        "/workspace/RaymanOriginsPCRecomp"; do
        if is_target "$p"; then
            printf '%s\n' "$p"
            return 0
        fi
    done
    for root in "$HOME" /root /opt /workspace /srv; do
        [ -d "$root" ] || continue
        hit=$(find "$root" -maxdepth 5 -type f -path '*/runtime/src/netplay_session.c' 2>/dev/null | head -n 1)
        if [ -n "$hit" ]; then
            printf '%s\n' "${hit%/runtime/src/netplay_session.c}"
            return 0
        fi
    done
    return 1
}

cmd_resolve() {
    p=$(resolve_path "${1:-}") || exit 1
    printf '%s\n' "$p"
}

cmd_is_target() {
    p=$(resolve_path "${1:-}") || exit 1
    is_target "$p" || exit 1
    printf '%s\n' "$p"
}

cmd_status() {
    target=$(resolve_path "${1:-}") || { printf 'TARGET_OK=0\n'; return 1; }
    if ! is_target "$target"; then
        printf 'TARGET_OK=0\n'
        return 1
    fi
    printf 'TARGET_OK=1\n'
    cd "$target" || { printf 'TARGET_OK=0\n'; return 1; }

    head=$(git rev-parse HEAD 2>/dev/null || true)
    [ -n "$head" ] || head=unknown
    base_ok=0
    [ "$head" = "$BASE_COMMIT" ] && base_ok=1
    printf 'HEAD=%s\n' "$head"
    printf 'BASE_OK=%s\n' "$base_ok"
    printf 'PATCH=%s\n' "$(patch_state "$target")"

    if [ -f private/build/rayman ]; then printf 'BINARY=1\n'; else printf 'BINARY=0\n'; fi
    if [ -d private/obj/x64 ]; then printf 'OBJ=1\n'; else printf 'OBJ=0\n'; fi
    if [ -d private/include ]; then printf 'INCLUDE=1\n'; else printf 'INCLUDE=0\n'; fi

    dxvk_default=0
    for f in private/deps/dxvk/build-native/src/d3d9/libdxvk_d3d9.so.0 \
             private/deps/dxvk/build-native/src/d3d9/libdxvk_d3d9.so; do
        [ -e "$f" ] && dxvk_default=1
    done
    printf 'DXVK_DEFAULT=%s\n' "$dxvk_default"

    dxvk_old=0
    for f in "$HOME/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so" \
             "/root/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so"; do
        [ -f "$f" ] && dxvk_old=1
    done
    printf 'DXVK_OLD=%s\n' "$dxvk_old"

    if [ -f play-wsl.sh ]; then printf 'PLAY_WSL=1\n'; else printf 'PLAY_WSL=0\n'; fi

    dzn=0
    for f in /opt/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json \
             "$HOME/.local/share/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json"; do
        [ -f "$f" ] && dzn=1
    done
    printf 'DZN=%s\n' "$dzn"
}

cmd_setup() {
    target=$(resolve_path "${1:-}") || exit 1
    game=$(resolve_path "${2:-}") || exit 1
    [ -d "$game" ] || die "game folder not found from WSL: $game"
    [ -f "$game/Rayman Origins.exe" ] || die "Rayman Origins.exe not found in: $game"
    [ -d "$game/GameData" ] || die "GameData not found in: $game"
    exec sh "$SCRIPTS/bootstrap-wsl.sh" "$target" "$game"
}

cmd_install() {
    target=$(resolve_path "${1:-}") || exit 1
    is_target "$target" || die "not a RaymanOriginsPCRecomp checkout: $target"
    exec sh "$SCRIPTS/install.sh" "$target"
}

cmd_patch() {
    target=$(resolve_path "${1:-}") || exit 1
    is_target "$target" || die "not a RaymanOriginsPCRecomp checkout: $target"
    exec sh "$SCRIPTS/install.sh" --no-build "$target"
}

cmd_restore() {
    target=$(resolve_path "${1:-}") || exit 1
    is_target "$target" || die "not a RaymanOriginsPCRecomp checkout: $target"
    exec sh "$SCRIPTS/install.sh" --restore "$target"
}

cmd_launch() {
    target=$(resolve_path "${1:-}") || exit 1
    game=$(resolve_path "${2:-}") || exit 1
    is_target "$target" || die "not a RaymanOriginsPCRecomp checkout: $target"
    [ -f "$target/private/build/rayman" ] || die "the game is not built yet (missing private/build/rayman in $target)"
    [ -d "$game" ] || die "game folder not found from WSL: $game (from '$2')"
    [ -f "$game/Rayman Origins.exe" ] || die "Rayman Origins.exe not found in: $game"
    cd "$target" || die "cannot enter $target"

    echo "coop-wsl: build    $target"
    echo "coop-wsl: game     $game"

    if [ -f play-wsl.sh ]; then
        echo "coop-wsl: launcher play-wsl.sh (custom WSL launch script)"
        if [ "${RAYMAN_COOP_DRY_RUN:-0}" = 1 ]; then
            echo "coop-wsl: DRY RUN -> sh ./play-wsl.sh \"$game\""
            exit 0
        fi
        exec sh ./play-wsl.sh "$game"
    fi

    # Mesa Dozen (Vulkan on WSL through D3D12) if it is installed in the usual prefix.
    if [ -f /opt/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json ]; then
        if [ -z "${VK_DRIVER_FILES:-}" ]; then
            export VK_DRIVER_FILES=/opt/mesa-dzn/share/vulkan/icd.d/dzn_icd.x86_64.json
        fi
        case ":${LD_LIBRARY_PATH:-}:" in
            *":/opt/mesa-dzn/lib/x86_64-linux-gnu:"*) ;;
            *) export LD_LIBRARY_PATH="/opt/mesa-dzn/lib/x86_64-linux-gnu:/usr/lib/wsl/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ;;
        esac
        : "${MESA_D3D12_DEFAULT_ADAPTER_NAME:=NVIDIA}"
        export MESA_D3D12_DEFAULT_ADAPTER_NAME
        echo "coop-wsl: Vulkan   Mesa Dozen (/opt/mesa-dzn)"
    fi

    # The old dxvk-native 1.9.2 build is the fallback when the checkout has no default 3.1.1 library.
    if [ -z "${USF_DXVK_LIB:-}" ] && [ ! -e private/deps/dxvk/build-native/src/d3d9/libdxvk_d3d9.so.0 ]; then
        for p in "$HOME/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so" \
                 "/root/dxvk-native-192/build-native/src/d3d9/libdxvk_d3d9.so"; do
            if [ -f "$p" ]; then
                export USF_DXVK_LIB="$p"
                : "${DXVK_WSI_DRIVER:=SDL2}"
                export DXVK_WSI_DRIVER
                echo "coop-wsl: DXVK     $p"
                break
            fi
        done
    fi

    echo "coop-wsl: command  ./private/build/rayman \"$game\""
    if [ "${RAYMAN_COOP_DRY_RUN:-0}" = 1 ]; then
        echo "coop-wsl: DRY RUN (RAYMAN_COOP_DRY_RUN=1)"
        exit 0
    fi
    exec ./private/build/rayman "$game"
}

usage() {
    echo "usage: coop-wsl.sh find-target | resolve <path> | is-target <path> | status <target> | setup <target> <game-folder> | install <target> | patch <target> | restore <target> | launch <target> <game-folder>"
}

case "${1:-}" in
    find-target) cmd_find_target ;;
    resolve) shift; cmd_resolve "${1:-}" ;;
    is-target) shift; cmd_is_target "${1:-}" ;;
    status) shift; cmd_status "${1:-}" ;;
    setup) shift; cmd_setup "${1:-}" "${2:-}" ;;
    install) shift; cmd_install "${1:-}" ;;
    patch) shift; cmd_patch "${1:-}" ;;
    restore) shift; cmd_restore "${1:-}" ;;
    launch) shift; cmd_launch "${1:-}" "${2:-}" ;;
    *) usage >&2; exit 2 ;;
esac
