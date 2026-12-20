#!/bin/sh
# Apply the Rayman Origins Online Co-Op patches to a RaymanOriginsPCRecomp checkout.
# The patches modify only runtime/src/netplay_menu.c and runtime/src/netplay_session.c.
set -eu

BASE_COMMIT=296644e2de4a58687b5b5b9c3d554c3dd71265ca
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PATCHES="$ROOT/patches"
P1="$PATCHES/0001-english-online-ui.patch"
P2="$PATCHES/0002-netplay-session-hardening.patch"
FILES="runtime/src/netplay_menu.c runtime/src/netplay_session.c"

MODE=install
BUILD=1
TARGET=""

die() {
    echo "error: $*" >&2
    exit 1
}

usage() {
    cat <<EOF
Usage: sh scripts/install.sh [options] <path-to-RaymanOriginsPCRecomp>

Options:
  --check       verify that the patches apply (or are already applied), do not change files
  --no-build    apply the patches without running runtime/build.sh
  --restore     restore the original runtime files from private/coop-install-backup/
  -h, --help    show this help

The target must be a checkout of BelmanteGu/RaymanOriginsPCRecomp on the netplay branch.
Tested against upstream commit $BASE_COMMIT.
EOF
}

for arg in "$@"; do
    case "$arg" in
        -h|--help) usage; exit 0 ;;
        --restore) MODE=restore ;;
        --check) MODE=check ;;
        --no-build) BUILD=0 ;;
        -*) echo "error: unknown option: $arg" >&2; usage >&2; exit 2 ;;
        *)
            if [ -n "$TARGET" ]; then
                echo "error: more than one target path given" >&2
                usage >&2
                exit 2
            fi
            TARGET=$arg
            ;;
    esac
done

[ -n "$TARGET" ] || { usage >&2; exit 2; }
[ -d "$TARGET" ] || die "target directory not found: $TARGET"
TARGET=$(CDPATH= cd -- "$TARGET" && pwd)

for f in $FILES; do
    [ -f "$TARGET/$f" ] || die "not a RaymanOriginsPCRecomp checkout (missing $f): $TARGET"
done
for p in "$P1" "$P2"; do
    [ -f "$p" ] || die "patch file missing: $p"
done

HAVE_GIT=0
if command -v git >/dev/null 2>&1; then HAVE_GIT=1; fi
if [ "$HAVE_GIT" = 0 ] && ! command -v patch >/dev/null 2>&1; then
    die "need either git or patch to apply the patches"
fi

check_forward() {
    (cd "$TARGET" && if [ "$HAVE_GIT" = 1 ]; then
        git apply --check "$1" >/dev/null 2>&1
    else
        patch -p1 --dry-run --silent < "$1" >/dev/null 2>&1
    fi)
}

check_reverse() {
    (cd "$TARGET" && if [ "$HAVE_GIT" = 1 ]; then
        git apply --reverse --check "$1" >/dev/null 2>&1
    else
        patch -p1 --reverse --dry-run --silent < "$1" >/dev/null 2>&1
    fi)
}

apply_patch() {
    (cd "$TARGET" && if [ "$HAVE_GIT" = 1 ]; then
        git apply "$1"
    else
        patch -p1 --forward < "$1"
    fi)
}

BACKUP="$TARGET/private/coop-install-backup"

rebuild() {
    if [ "$BUILD" = 0 ]; then
        echo "Skipped rebuild (--no-build)."
        return 0
    fi
    if [ -d "$TARGET/private/obj/x64" ] && [ -d "$TARGET/private/include" ]; then
        echo "Rebuilding runtime..."
        (cd "$TARGET" && sh runtime/build.sh)
        echo "Done: $TARGET/private/build/rayman"
    else
        echo "This checkout has not been built yet."
        echo "Run the upstream pipeline, which compiles the patched runtime at the end:"
        echo "  cd \"$TARGET\" && sh tools/full_pipeline.sh"
    fi
}

if [ "$MODE" = restore ]; then
    [ -d "$BACKUP" ] || die "no backup found at $BACKUP (nothing to restore)"
    for f in $FILES; do
        base=$(basename "$f")
        [ -f "$BACKUP/$base.orig" ] || die "backup file missing: $BACKUP/$base.orig"
        cp "$BACKUP/$base.orig" "$TARGET/$f"
        echo "Restored $f"
    done
    rm -rf "$BACKUP"
    rebuild
    exit 0
fi

N_FWD=0
N_REV=0
CONFLICT=""
for p in "$P1" "$P2"; do
    if check_forward "$p"; then
        N_FWD=$((N_FWD + 1))
    elif check_reverse "$p"; then
        N_REV=$((N_REV + 1))
    else
        CONFLICT="$p"
    fi
done

if [ -n "$CONFLICT" ]; then
    echo "error: patch does not apply: $CONFLICT" >&2
    echo "The mod is tested against upstream netplay commit $BASE_COMMIT." >&2
    echo "If the tree is partially patched, run this installer with --restore first." >&2
    exit 1
fi

if [ "$MODE" = check ]; then
    if [ "$N_REV" = 2 ]; then
        echo "Already installed: both patches are present."
    else
        echo "Both patches apply cleanly to: $TARGET"
    fi
    exit 0
fi

if [ "$N_REV" = 2 ]; then
    echo "The mod is already installed in: $TARGET"
    rebuild
    exit 0
fi

if [ "$N_REV" != 0 ]; then
    die "the tree is partially patched ($N_REV/2 present); run --restore, then try again"
fi

mkdir -p "$BACKUP"
for f in $FILES; do
    base=$(basename "$f")
    if [ ! -f "$BACKUP/$base.orig" ]; then
        cp "$TARGET/$f" "$BACKUP/$base.orig"
    fi
done

echo "Applying patches (base upstream commit $BASE_COMMIT)..."
apply_patch "$P1"
apply_patch "$P2"

echo "Patched:"
echo "  runtime/src/netplay_menu.c"
echo "  runtime/src/netplay_session.c"
echo "Originals saved in: $BACKUP"

rebuild
