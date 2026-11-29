#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Solstice.app"

cd "$PROJECT_DIR"

CACHE_DIR="/tmp/solstice-module-cache"
mkdir -p "$CACHE_DIR"
export CLANG_MODULE_CACHE_PATH="$CACHE_DIR"
export SWIFTPM_MODULECACHE_OVERRIDE="$CACHE_DIR"
export TMPDIR="/tmp"

echo "▸ Building Solstice (Release)..."
swift build -c release --disable-sandbox \
    -Xswiftc -module-cache-path -Xswiftc "$CACHE_DIR" \
    -Xcc -fmodules-cache-path="$CACHE_DIR"

BIN_PATH="$(swift build -c release --disable-sandbox --show-bin-path)/Solstice"
if [[ ! -f "$BIN_PATH" ]]; then
    echo "✗ Built binary not found at $BIN_PATH" >&2
    exit 1
fi

echo "▸ Generating native macOS AppIcon.icns..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

swift -module-cache-path "$CACHE_DIR" "$SCRIPT_DIR/generate_icon.swift" "$APP_BUNDLE/Contents/Resources/AppIcon.icns" "$BUILD_DIR/AppIcon-1024.png"

echo "▸ Assembling Solstice.app bundle..."
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/Solstice"
chmod +x "$APP_BUNDLE/Contents/MacOS/Solstice"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Solstice</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.atelierastra.solstice</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Solstice</string>
    <key>CFBundleDisplayName</key>
    <string>Solstice</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>2.0.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>NSHumanReadableCopyright</key>
    <string>© 2026 Atelier Astra. Calm things, carefully made.</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.productivity</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "▸ Code-signing Solstice.app (ad-hoc)..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "✓ Built successfully: $APP_BUNDLE"
