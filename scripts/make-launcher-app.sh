#!/bin/bash
# Builds the SwiftUI launcher and wraps it in an app bundle.
# Output: build/Half-Life Launcher.app
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Half-Life Launcher.app"

(cd "$ROOT/launcher" && swift build -c release)
BIN="$(cd "$ROOT/launcher" && swift build -c release --show-bin-path)/HalfLifeLauncher"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/HalfLifeLauncher"

# App icon (Dock, Finder, Spotlight, Raycast all read it from the bundle).
ICONSET="$(mktemp -d)/AppIcon.iconset"
swift "$ROOT/scripts/make-icon.swift" "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"

# HLProjectRoot tells the app where scripts/, build/ and run/ live.
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key><string>Half-Life Launcher</string>
	<key>CFBundleDisplayName</key><string>Half-Life Launcher</string>
	<key>CFBundleIdentifier</key><string>local.halflife.launcher</string>
	<key>CFBundleExecutable</key><string>HalfLifeLauncher</string>
	<key>CFBundleIconFile</key><string>AppIcon</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>0.1</string>
	<key>CFBundleVersion</key><string>1</string>
	<key>LSMinimumSystemVersion</key><string>14.0</string>
	<key>LSApplicationCategoryType</key><string>public.app-category.games</string>
	<key>NSHighResolutionCapable</key><true/>
	<key>HLProjectRoot</key><string>$ROOT</string>
</dict>
</plist>
EOF

codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built $APP"
