#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_NAME="CCStatus"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
BINARY_PATH="$PROJECT_DIR/.build/release/$APP_NAME"
ASSET_ICON="$PROJECT_DIR/assets/AppIcon.icns"
EXISTING_BUNDLE_ICON="$APP_BUNDLE/Contents/Resources/AppIcon.icns"
ICON_SOURCE=""
ICON_TEMP=""
cleanup() {
    if [[ -n "$ICON_TEMP" && -f "$ICON_TEMP" ]]; then
        rm -f "$ICON_TEMP"
    fi
}
trap cleanup EXIT

if [[ -f "$ASSET_ICON" ]]; then
    ICON_SOURCE="$ASSET_ICON"
elif [[ -f "$EXISTING_BUNDLE_ICON" ]]; then
    ICON_TEMP="$(mktemp -t ccstatus-icon.XXXXXX.icns)"
    cp "$EXISTING_BUNDLE_ICON" "$ICON_TEMP"
    ICON_SOURCE="$ICON_TEMP"
fi

echo "==> Building release binary..."
cd "$PROJECT_DIR"
swift build -c release --product "$APP_NAME" 2>&1

echo "==> Creating .app bundle at $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

echo "==> Copying binary..."
cp "$BINARY_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

if [[ -n "$ICON_SOURCE" ]]; then
    echo "==> Copying app icon..."
    cp "$ICON_SOURCE" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

echo "==> Writing Info.plist..."
cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>CCStatus</string>
    <key>CFBundleIdentifier</key>
    <string>com.xika.CCStatus</string>
    <key>CFBundleName</key>
    <string>CCStatus</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSUIElement</key>
    <true/>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>CCStatus uses Apple Events to interact with terminal applications.</string>
    <key>NSAccessibilityUsageDescription</key>
    <string>CCStatus needs Accessibility access to read terminal window titles.</string>
</dict>
</plist>
PLIST

echo "==> Ad-hoc code signing..."
codesign --force --deep --sign - "$APP_BUNDLE" 2>&1

echo ""
echo "✅ Done! App bundle created at:"
echo "   $APP_BUNDLE"
echo ""
echo "To launch: open $APP_BUNDLE"
echo ""
if [[ -t 0 ]]; then
    read -p "Copy to /Applications? [y/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "/Applications/$APP_NAME.app"
        cp -R "$APP_BUNDLE" "/Applications/"
        echo "✅ Copied to /Applications/$APP_NAME.app"
    fi
fi
