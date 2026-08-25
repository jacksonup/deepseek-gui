#!/bin/bash
set -euo pipefail

APP_NAME="DeepSeek"
BUNDLE_ID="local.deepseek.harness.gui"
BUILD_DIR="$(cd "$(dirname "$0")" && pwd)/build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"

rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

LOCAL_TMP="${BUILD_DIR}/tmp"
mkdir -p "${LOCAL_TMP}/module-cache"

echo ">>> 编译 ${APP_NAME} (arm64)..."
swiftc -O -swift-version 5 \
    -module-cache-path "${LOCAL_TMP}/module-cache" \
    -framework Cocoa -framework WebKit \
    -o "${APP_DIR}/Contents/MacOS/${APP_NAME}" \
    "$(dirname "$0")/src/main.swift"

echo ">>> 生成图标 (@lobehub/icons deepseek-color.svg -> icns)..."
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
swiftc -swift-version 5 \
    -module-cache-path "${LOCAL_TMP}/module-cache" \
    -o "${BUILD_DIR}/make_icon" "${SRC_DIR}/make_icon.swift"
"${BUILD_DIR}/make_icon" "${SRC_DIR}/assets/deepseek-color.svg" "${BUILD_DIR}/icon-1024.png"
"${SRC_DIR}/make_icns.sh" "${BUILD_DIR}/icon-1024.png" "${BUILD_DIR}/AppIcon.icns"
cp "${BUILD_DIR}/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"

echo ">>> 写入 Info.plist..."
cp "$(dirname "$0")/Info.plist" "${APP_DIR}/Contents/Info.plist"

echo ">>> ad-hoc 签名..."
codesign --force --deep -s - "${APP_DIR}"

echo ">>> 完成: ${APP_DIR}"
