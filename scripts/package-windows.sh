#!/bin/sh
# Build the portable Windows release folder and ZIP.
# Usage: sh scripts/package-windows.sh <version> <native-build-dir> [output-dir]
# <native-build-dir> is the folder produced by runtime/build-win.sh in the
# RaymanOriginsPCRecomp checkout (it contains Rayman Origins Co-op.exe + DLLs).
set -eu

VERSION=${1:-}
BUILD=${2:-}
OUT=${3:-dist}

if [ -z "$VERSION" ] || [ -z "$BUILD" ]; then
    echo "usage: sh scripts/package-windows.sh <version> <native-build-dir> [output-dir]" >&2
    exit 2
fi
if [ ! -f "$BUILD/Rayman Origins Co-op.exe" ]; then
    echo "error: $BUILD/Rayman Origins Co-op.exe was not found" >&2
    exit 1
fi

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
NAME="rayman-origins-coop-$VERSION-windows-x64"
STAGE="$OUT/$NAME"

rm -rf "$STAGE" "$OUT/$NAME.zip" "$OUT/$NAME.zip.sha256"
mkdir -p "$STAGE"

# Playable payload: the native exe and the DLLs it loads.
cp "$BUILD/Rayman Origins Co-op.exe" "$STAGE/"
for dll in "$BUILD"/*.dll; do
    [ -f "$dll" ] && cp "$dll" "$STAGE/"
done
printf '%s\n' "$VERSION" > "$STAGE/.ray-coop-portable"

# Launcher, docs and the optional source patches.
cp "$ROOT/README.md" "$ROOT/LICENSE" "$ROOT/THIRD_PARTY_NOTICES.md" "$ROOT/CHANGELOG.md" "$STAGE/"
cp "$ROOT/Rayman-Co-Op.bat" "$STAGE/"
cp -R "$ROOT/patches" "$ROOT/scripts" "$ROOT/docs" "$ROOT/assets" "$STAGE/"

chmod 755 "$STAGE/scripts/install.sh" "$STAGE/scripts/package.sh" "$STAGE/scripts/coop-wsl.sh" \
    "$STAGE/scripts/bootstrap-wsl.sh" "$STAGE/scripts/package-windows.sh"
find "$STAGE" -type d -exec chmod 755 {} +

if command -v zip >/dev/null 2>&1; then
    ( cd "$OUT" && zip -qr "$NAME.zip" "$NAME" )
elif command -v powershell.exe >/dev/null 2>&1; then
    # Git Bash on Windows usually has no zip; Compress-Archive ships with PowerShell 5.1.
    ( cd "$OUT" && powershell.exe -NoLogo -NoProfile -Command "Compress-Archive -Path '$NAME' -DestinationPath '$NAME.zip' -CompressionLevel Optimal" )
else
    echo "error: need zip (Linux) or powershell.exe Compress-Archive (Windows) to create the ZIP" >&2
    exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
    ( cd "$OUT" && sha256sum "$NAME.zip" > "$NAME.zip.sha256" )
elif command -v powershell.exe >/dev/null 2>&1; then
    ( cd "$OUT" && powershell.exe -NoLogo -NoProfile -Command "(Get-FileHash '$NAME.zip' -Algorithm SHA256).Hash.ToLower() + '  $NAME.zip' | Set-Content -Encoding ascii '$NAME.zip.sha256'" )
fi

echo "Built $OUT/$NAME.zip"
du -h "$OUT/$NAME.zip" | awk '{print "Size: " $1}'
