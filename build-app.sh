#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_NAME="ClaudeCodeStatusFloat"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
BINARY_PATH="$PROJECT_DIR/.build/release/$APP_NAME"

echo "==> Building release binary..."
cd "$PROJECT_DIR"
swift build -c release 2>&1

echo "==> Creating .app bundle at $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

echo "==> Copying binary..."
cp "$BINARY_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

echo "==> Writing Info.plist..."
cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>ClaudeCodeStatusFloat</string>
    <key>CFBundleIdentifier</key>
    <string>com.xika.ClaudeCodeStatusFloat</string>
    <key>CFBundleName</key>
    <string>ClaudeCodeStatusFloat</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>ClaudeCodeStatusFloat uses Apple Events to interact with terminal applications.</string>
    <key>NSAccessibilityUsageDescription</key>
    <string>ClaudeCodeStatusFloat needs Accessibility access to read terminal window titles.</string>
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
read -p "Copy to /Applications? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP_BUNDLE" "/Applications/"
    echo "✅ Copied to /Applications/$APP_NAME.app"
fi
