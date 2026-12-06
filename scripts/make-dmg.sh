#!/bin/bash
# Packs build/Half-Life Launcher.app into a disk image with an Applications
# shortcut, so it can be dragged into /Applications.
#
# Usage: scripts/make-dmg.sh [output.dmg]
#   Default output: build/Half-Life-Launcher-$HL_VERSION.dmg
# Environment:
#   HL_VERSION     Used in the default file name (default 0.1).
#   SIGN_IDENTITY  Signs the disk image too, unless "-" or unset.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Half-Life Launcher.app"
VERSION="${HL_VERSION:-0.1}"
DMG="${1:-$ROOT/build/Half-Life-Launcher-$VERSION.dmg}"
IDENTITY="${SIGN_IDENTITY:--}"

[ -d "$APP" ] || { echo "error: $APP missing (scripts/make-launcher-app.sh --self-contained)" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$DMG"
# hdiutil sometimes fails with "Resource busy" on CI machines; retry a few times.
for attempt in 1 2 3 4 5; do
	if hdiutil create -volname "Half-Life Launcher" -srcfolder "$STAGE" \
		-format UDZO -imagekey zlib-level=9 -ov "$DMG"; then
		break
	fi
	[ "$attempt" = 5 ] && exit 1
	echo "hdiutil failed, retrying in 5 seconds…" >&2
	sleep 5
done

if [ "$IDENTITY" != "-" ]; then
	codesign --force --sign "$IDENTITY" --timestamp "$DMG"
fi

echo "Built $DMG"
