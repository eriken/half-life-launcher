#!/bin/bash
# Builds the SwiftUI launcher and wraps it in an app bundle.
# Output: build/Half-Life Launcher.app
#
# Usage: scripts/make-launcher-app.sh [--self-contained]
#   (default)         Development app: runs the scripts in this checkout.
#   --self-contained  Release app: ships scripts, the engine, all game code and
#                     the libraries they need, so it runs on any Apple Silicon
#                     Mac. Needs build/engine and build/games (scripts/build.sh).
# Environment:
#   HL_VERSION     Version shown in Finder (default 0.1).
#   SIGN_IDENTITY  codesign identity (default "-", ad-hoc). Any other identity,
#                  such as "Developer ID Application: …", also turns on the
#                  hardened runtime and secure timestamps that notarization needs.
#   HL_DEPS_LIB    Extra folder to find @rpath libraries in, such as a
#                  self-built SDL3's lib/ folder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Half-Life Launcher.app"
VERSION="${HL_VERSION:-0.1}"
IDENTITY="${SIGN_IDENTITY:--}"
MIN_MACOS=14.0

SELF_CONTAINED=0
case "${1:-}" in
	--self-contained) SELF_CONTAINED=1 ;;
	"") ;;
	*) echo "unknown option: $1" >&2; exit 1 ;;
esac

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

# HLProjectRoot tells a development app where scripts/, build/ and run/ live.
# The self-contained app finds everything in its own Resources instead.
PROJECT_ROOT_KEY=""
if [ "$SELF_CONTAINED" = 0 ]; then
	PROJECT_ROOT_KEY="<key>HLProjectRoot</key><string>$ROOT</string>"
fi

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key><string>Half-Life Launcher</string>
	<key>CFBundleDisplayName</key><string>Half-Life Launcher</string>
	<key>CFBundleIdentifier</key><string>io.github.eriken.HalfLifeLauncher</string>
	<key>CFBundleExecutable</key><string>HalfLifeLauncher</string>
	<key>CFBundleIconFile</key><string>AppIcon</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$VERSION</string>
	<key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
	<key>LSApplicationCategoryType</key><string>public.app-category.games</string>
	<key>NSHighResolutionCapable</key><true/>
	$PROJECT_ROOT_KEY
</dict>
</plist>
EOF

is_macho() { file -b "$1" | grep -q "Mach-O"; }

# Copies a library the engine links against into the engine folder and points
# every reference at the copy, so nothing is loaded from Homebrew or a build
# folder on the player's Mac. Follows the copied library's own dependencies.
bundle_deps() {
	local file="$1" dest="$2" dep name src
	for dep in $(otool -L "$file" | awk 'NR > 1 { print $1 }'); do
		case "$dep" in
			/usr/lib/* | /System/*) continue ;;
		esac
		name="$(basename "$dep")"
		[ "$name" = "$(basename "$file")" ] && continue
		if [ ! -e "$dest/$name" ]; then
			src=""
			case "$dep" in
				@rpath/* | @loader_path/* | @executable_path/*)
					for dir in "$(dirname "$file")" ${HL_DEPS_LIB:+"$HL_DEPS_LIB"} /opt/homebrew/lib; do
						[ -e "$dir/$name" ] && { src="$dir/$name"; break; }
					done ;;
				*) src="$dep" ;;
			esac
			[ -n "$src" ] || { echo "error: can't find $dep (needed by $file)" >&2; exit 1; }
			echo "    bundling $name"
			cp -L "$src" "$dest/$name"
			chmod u+w "$dest/$name"
			install_name_tool -id "@rpath/$name" "$dest/$name" 2>/dev/null
			bundle_deps "$dest/$name" "$dest"
		fi
		case "$dep" in
			@rpath/*) ;;
			*) install_name_tool -change "$dep" "@loader_path/$name" "$file" 2>/dev/null ;;
		esac
	done
}

if [ "$SELF_CONTAINED" = 1 ]; then
	ENGINE="$ROOT/build/engine"
	GAMES="$ROOT/build/games"
	[ -x "$ENGINE/xash3d" ] || { echo "error: engine not built (scripts/build.sh engine)" >&2; exit 1; }
	for game in valve gearbox bshift; do
		[ -d "$GAMES/$game" ] || { echo "error: $game code not built (scripts/build.sh master opfor bshift)" >&2; exit 1; }
	done

	RES="$APP/Contents/Resources"
	echo "==> Copying scripts, engine and game code"
	mkdir -p "$RES/scripts"
	cp "$ROOT/scripts/play.sh" "$ROOT/scripts/download-assets.sh" "$RES/scripts/"
	rsync -a --exclude Xash3D.app "$ENGINE/" "$RES/engine/"
	rsync -a "$GAMES/" "$RES/games/"

	echo "==> Bundling libraries"
	while IFS= read -r -d '' f; do
		is_macho "$f" || continue
		chmod u+w "$f"
		# Library ids hold the build machine's path; they're never used to load anything.
		case "$f" in *.dylib) install_name_tool -id "@rpath/$(basename "$f")" "$f" 2>/dev/null ;; esac
		bundle_deps "$f" "$RES/engine"
	done < <(find "$RES/engine" "$RES/games" -type f -print0)

	# Warn about libraries built for a newer macOS than the app claims to support.
	while IFS= read -r -d '' f; do
		is_macho "$f" || continue
		minos="$(otool -l "$f" | awk '/minos/ { print $2; exit }')"
		if [ -n "$minos" ] && [ "$(printf '%s\n%s\n' "$MIN_MACOS" "$minos" | sort -V | tail -1)" != "$MIN_MACOS" ]; then
			echo "warning: ${f#"$RES/"} needs macOS $minos (app says $MIN_MACOS)" >&2
		fi
	done < <(find "$RES/engine" "$RES/games" -type f -print0)
fi

echo "==> Signing ($IDENTITY)"
SIGN_ARGS=(--force --sign "$IDENTITY")
[ "$IDENTITY" = "-" ] || SIGN_ARGS+=(--options runtime --timestamp)
# Nested code first, then the app itself.
while IFS= read -r -d '' f; do
	is_macho "$f" || continue
	codesign "${SIGN_ARGS[@]}" "$f" 2>&1 | { grep -v "replacing existing signature" || true; }
done < <(find "$APP/Contents/Resources" -type f -print0)
codesign "${SIGN_ARGS[@]}" "$APP" 2>&1 | { grep -v "replacing existing signature" || true; }
codesign --verify --strict --deep "$APP"

echo "Built $APP"
