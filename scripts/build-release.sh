#!/bin/bash

set -euo pipefail

VERSION="${1:-0.2.0}"
BUILD_NUMBER="${2:-2}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

MASTER_ICON="FolderlyIcon.png"
ICONSET="Folderly.iconset"
ICNS="Folderly.icns"

DIST="dist"
APP="$DIST/Folderly.app"
ZIP="$DIST/Folderly-v${VERSION}.zip"

echo ""
echo "Folderly Release Builder"
echo "────────────────────────"
echo "Version: $VERSION"
echo "Build:   $BUILD_NUMBER"
echo ""

# ------------------------------------------------------------
# Requirements
# ------------------------------------------------------------

if [ ! -f "$MASTER_ICON" ]; then
    echo "ERROR: $MASTER_ICON not found."
    echo "Place the 1024×1024 Folderly master icon in:"
    echo "$ROOT/$MASTER_ICON"
    exit 1
fi

# ------------------------------------------------------------
# Clean release artifacts
# ------------------------------------------------------------

echo "→ Cleaning old release artifacts..."

rm -rf "$ICONSET"
rm -f "$ICNS"
rm -rf "$APP"
rm -f "$ZIP"

mkdir -p "$DIST"

# ------------------------------------------------------------
# App icon
# ------------------------------------------------------------

echo "→ Creating macOS iconset..."

mkdir -p "$ICONSET"

sips -z 16 16 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_16x16.png" >/dev/null

sips -z 32 32 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_16x16@2x.png" >/dev/null

sips -z 32 32 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_32x32.png" >/dev/null

sips -z 64 64 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_32x32@2x.png" >/dev/null

sips -z 128 128 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_128x128.png" >/dev/null

sips -z 256 256 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_128x128@2x.png" >/dev/null

sips -z 256 256 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_256x256.png" >/dev/null

sips -z 512 512 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_256x256@2x.png" >/dev/null

sips -z 512 512 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_512x512.png" >/dev/null

sips -z 1024 1024 \
    "$MASTER_ICON" \
    --out "$ICONSET/icon_512x512@2x.png" >/dev/null

echo "→ Creating Folderly.icns..."

iconutil \
    -c icns \
    "$ICONSET" \
    -o "$ICNS"

# ------------------------------------------------------------
# Swift release build
# ------------------------------------------------------------

echo "→ Building Folderly in release mode..."

swift build -c release

EXECUTABLE=".build/release/Folderly"

if [ ! -f "$EXECUTABLE" ]; then
    echo "ERROR: Release executable was not created."
    exit 1
fi

# ------------------------------------------------------------
# Application bundle
# ------------------------------------------------------------

echo "→ Creating Folderly.app..."

mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"

cp "$EXECUTABLE" \
    "$APP/Contents/MacOS/Folderly"

cp "$ICNS" \
    "$APP/Contents/Resources/Folderly.icns"

chmod +x \
    "$APP/Contents/MacOS/Folderly"

# ------------------------------------------------------------
# Info.plist
# ------------------------------------------------------------

echo "→ Creating Info.plist..."

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
"http://www.apple.com/DTDs/PropertyList-1.0.dtd">

<plist version="1.0">
<dict>

    <key>CFBundleName</key>
    <string>Folderly</string>

    <key>CFBundleDisplayName</key>
    <string>Folderly</string>

    <key>CFBundleExecutable</key>
    <string>Folderly</string>

    <key>CFBundleIdentifier</key>
    <string>com.folderly.app</string>

    <key>CFBundlePackageType</key>
    <string>APPL</string>

    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>

    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>

    <key>CFBundleIconFile</key>
    <string>Folderly.icns</string>

    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>

    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>

    <key>NSHighResolutionCapable</key>
    <true/>

    <key>NSPrincipalClass</key>
    <string>NSApplication</string>

</dict>
</plist>
PLIST

echo "→ Validating Info.plist..."

plutil -lint \
    "$APP/Contents/Info.plist"

# ------------------------------------------------------------
# Ad-hoc signing
# ------------------------------------------------------------

echo "→ Signing Folderly.app..."

codesign \
    --force \
    --deep \
    --sign - \
    "$APP"

echo "→ Verifying signature..."

codesign \
    --verify \
    --deep \
    --strict \
    --verbose=2 \
    "$APP"

# ------------------------------------------------------------
# Verify version
# ------------------------------------------------------------

APP_VERSION=$(
    defaults read \
    "$ROOT/$APP/Contents/Info" \
    CFBundleShortVersionString
)

if [ "$APP_VERSION" != "$VERSION" ]; then
    echo "ERROR: Bundle version verification failed."
    exit 1
fi

echo "✓ Bundle version: $APP_VERSION"

# ------------------------------------------------------------
# ZIP
# ------------------------------------------------------------

echo "→ Creating release ZIP..."

ditto \
    -c \
    -k \
    --sequesterRsrc \
    --keepParent \
    "$APP" \
    "$ZIP"

# ------------------------------------------------------------
# Cleanup temporary icon files
# ------------------------------------------------------------

rm -rf "$ICONSET"
rm -f "$ICNS"

# ------------------------------------------------------------
# Done
# ------------------------------------------------------------

echo ""
echo "✓ Folderly v${VERSION} is ready."
echo ""
echo "Application:"
echo "  $APP"
echo ""
echo "GitHub Release:"
echo "  $ZIP"
echo ""
