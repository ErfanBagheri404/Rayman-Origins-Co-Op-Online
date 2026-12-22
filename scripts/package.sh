#!/bin/sh
# Build the release archives for this mod.
# Usage: sh scripts/package.sh <version> [output-dir]
set -eu

VERSION=${1:-}
OUT=${2:-dist}

if [ -z "$VERSION" ]; then
    echo "usage: sh scripts/package.sh <version> [output-dir]" >&2
    exit 2
fi

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
NAME="rayman-origins-coop-$VERSION"
STAGE="$OUT/$NAME"

rm -rf "$STAGE" "$OUT/$NAME.tar.gz" "$OUT/$NAME.zip" "$OUT/$NAME.tar.gz.sha256" "$OUT/$NAME.zip.sha256"
mkdir -p "$STAGE"

# Top-level files
cp "$ROOT/README.md" "$ROOT/LICENSE" "$ROOT/THIRD_PARTY_NOTICES.md" "$ROOT/CHANGELOG.md" "$STAGE/"
cp "$ROOT/Rayman-Co-Op.bat" "$STAGE/"

# Mod payload and docs
cp -R "$ROOT/patches" "$ROOT/scripts" "$ROOT/docs" "$ROOT/assets" "$STAGE/"

# Make permissions deterministic in the archive (the repository checkout already sets the executable bit).
chmod 755 "$STAGE/scripts/install.sh" "$STAGE/scripts/package.sh" "$STAGE/scripts/package-windows.sh" "$STAGE/scripts/coop-wsl.sh" "$STAGE/scripts/bootstrap-wsl.sh"
find "$STAGE" -type d -exec chmod 755 {} +

( cd "$OUT" && tar -czf "$NAME.tar.gz" "$NAME" )
if command -v zip >/dev/null 2>&1; then
    ( cd "$OUT" && zip -qr "$NAME.zip" "$NAME" )
fi

if command -v sha256sum >/dev/null 2>&1; then
    ( cd "$OUT" && sha256sum "$NAME.tar.gz" > "$NAME.tar.gz.sha256" )
    if [ -f "$OUT/$NAME.zip" ]; then
        ( cd "$OUT" && sha256sum "$NAME.zip" > "$NAME.zip.sha256" )
    fi
fi

echo "Built $OUT/$NAME.tar.gz"
if [ -f "$OUT/$NAME.zip" ]; then echo "Built $OUT/$NAME.zip"; fi
