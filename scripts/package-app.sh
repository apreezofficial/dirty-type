#!/usr/bin/env bash
# Builds Dirty Type in release mode and wraps it in a double-clickable DirtyType.app,
# then zips it to dist/DirtyType-macOS.zip. Run from anywhere: ./scripts/package-app.sh
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="${VERSION:-0.1.0}"
APP="dist/DirtyType.app"

echo "▸ Building universal release binary (arm64 + x86_64)…"
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/DirtyType"

echo "▸ Assembling ${APP}…"
rm -rf dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DirtyType"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Sources/DirtyType/Resources/Logo.png "$APP/Contents/Resources/Logo.png"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Dirty Type</string>
    <key>CFBundleDisplayName</key><string>Dirty Type</string>
    <key>CFBundleExecutable</key><string>DirtyType</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>com.apreezofficial.dirtytype</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.education</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

echo "▸ Ad-hoc signing (no Apple Developer account needed)…"
codesign --force --deep --sign - "$APP"
codesign --verify --verbose=1 "$APP"

echo "▸ Zipping…"
ditto -c -k --keepParent "$APP" dist/DirtyType-macOS.zip

echo "✓ Done: ${APP} and dist/DirtyType-macOS.zip"
