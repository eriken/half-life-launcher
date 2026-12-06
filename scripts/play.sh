#!/bin/bash
# Assembles a runnable game folder and launches Xash3D FWGS.
#
# The Steam asset folder is mounted read-only (-rodir), so it is never
# modified. Saves, configs, the engine and the compiled game libraries
# live in run/ instead.
#
# Usage: scripts/play.sh [game] [extra engine args...]
#   game defaults to bshift (Blue Shift).
# Environment:
#   HL_DISPLAY_MODE  windowed (default) or fullscreen. Fullscreen breaks
#                    Cmd-Tab on macOS: switching back doesn't show the game.
#   HL_ENGINE_DIR, HL_GAMES_DIR, HL_RUN_DIR
#                    Override build/engine, build/games and run/. The
#                    self-contained launcher app points these at its bundle
#                    and at ~/Library/Application Support.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS_DIR="${HL_ASSETS_DIR:-$HOME/Downloads/half-life-steam}"
RUN_DIR="${HL_RUN_DIR:-$ROOT/run}"
GAME="${1:-bshift}"
shift || true

ENGINE_BUILD="${HL_ENGINE_DIR:-$ROOT/build/engine}"
GAME_BUILD="${HL_GAMES_DIR:-$ROOT/build/games}/$GAME"

fail() { echo "error: $*" >&2; exit 1; }

[ -x "$ENGINE_BUILD/xash3d" ] || fail "engine not built ($ENGINE_BUILD)"
[ -d "$GAME_BUILD" ]    || fail "game libraries for '$GAME' not built ($GAME_BUILD)"
[ -d "$ASSETS_DIR/valve" ]    || fail "Half-Life base content missing: $ASSETS_DIR/valve (run scripts/download-assets.sh)"
[ -d "$ASSETS_DIR/$GAME" ]    || fail "game content missing: $ASSETS_DIR/$GAME (run scripts/download-assets.sh)"

# Engine binaries and the engine's own valve/extras.pk3.
mkdir -p "$RUN_DIR"
rsync -a "$ENGINE_BUILD/" "$RUN_DIR/"

# Compiled game libraries (dlls/ and cl_dlls/).
rsync -a "$GAME_BUILD/" "$RUN_DIR/$GAME/"

cd "$RUN_DIR"
export XASH3D_BASEDIR="$RUN_DIR"

# Display mode. The engine reads video.cfg before creating its window, so
# set it here. fullscreen: 0 windowed, 1 exclusive, 2 borderless.
DISPLAY_MODE="${HL_DISPLAY_MODE:-windowed}"
VIDEO_CFG="$RUN_DIR/$GAME/video.cfg"
mkdir -p "$RUN_DIR/$GAME"
touch "$VIDEO_CFG"

cfg_get() { sed -n "s/^$1 \"\(.*\)\"\$/\1/p" "$VIDEO_CFG" | head -1; }
cfg_set() {
	if grep -q "^$1 " "$VIDEO_CFG"; then
		sed -i '' "s/^$1 .*/$1 \"$2\"/" "$VIDEO_CFG"
	else
		echo "$1 \"$2\"" >> "$VIDEO_CFG"
	fi
}

case "$DISPLAY_MODE" in
	windowed)
		# Coming from fullscreen (or first run): start maximized. After that,
		# keep whatever window size the player chose.
		if [ "$(cfg_get fullscreen)" != 0 ]; then
			cfg_set fullscreen 0
			cfg_set vid_maximized 1
		fi
		;;
	fullscreen)
		cfg_set fullscreen 2
		;;
	*) fail "unknown HL_DISPLAY_MODE '$DISPLAY_MODE' (use windowed or fullscreen)" ;;
esac

# Run the engine from a minimal Xash3D.app bundle. As a bare executable,
# macOS treats the game as a second-class app: Cmd-Tab activates it but
# doesn't bring back its fullscreen Space. Only the small xash3d loader goes
# in the bundle; it loads libxash.dylib from the current folder (run/).
APP="$RUN_DIR/Xash3D.app"
# Only rebuild the bundle when the engine changed: a freshly copied and signed
# program looks new to macOS, which scans it again and slows the launch.
STAMP="$RUN_DIR/.xash3d-app.sha1"
SOURCE_SHA="$(shasum "$RUN_DIR/xash3d" | cut -d' ' -f1)"
if [ "$(cat "$STAMP" 2>/dev/null)" != "$SOURCE_SHA" ]; then
	mkdir -p "$APP/Contents/MacOS"
	cp -f "$RUN_DIR/xash3d" "$APP/Contents/MacOS/xash3d"
	cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key><string>Xash3D</string>
	<key>CFBundleIdentifier</key><string>local.halflife.xash3d</string>
	<key>CFBundleExecutable</key><string>xash3d</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>1.0</string>
	<key>LSApplicationCategoryType</key><string>public.app-category.games</string>
	<key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
	codesign --force --sign - "$APP" >/dev/null 2>&1 || true
	echo "$SOURCE_SHA" > "$STAMP"
fi

# -console: the developer console is off by default on macOS.
exec "$APP/Contents/MacOS/xash3d" -rodir "$ASSETS_DIR" -game "$GAME" -console "$@"
