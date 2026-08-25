#!/bin/bash
set -euo pipefail

# 用法: make_icns.sh <1024.png> <out.icns>
SRC="$1"
OUT="$2"
ICONSET="$(dirname "$OUT")/AppIcon.iconset"

rm -rf "${ICONSET}"
mkdir -p "${ICONSET}"

for s in 16 32 128 256 512; do
    sips -z "$s" "$s" "${SRC}" --out "${ICONSET}/icon_${s}x${s}.png" >/dev/null
done
sips -z 32  32   "${SRC}" --out "${ICONSET}/icon_16x16@2x.png"   >/dev/null
sips -z 64  64   "${SRC}" --out "${ICONSET}/icon_32x32@2x.png"   >/dev/null
sips -z 256 256  "${SRC}" --out "${ICONSET}/icon_128x128@2x.png" >/dev/null
sips -z 512 512  "${SRC}" --out "${ICONSET}/icon_256x256@2x.png" >/dev/null
cp "${SRC}" "${ICONSET}/icon_512x512@2x.png"

iconutil -c icns "${ICONSET}" -o "${OUT}"
echo "OK -> ${OUT}"
