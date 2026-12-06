#!/bin/bash
# Downloads Half-Life (app 70, the shared "valve" base content) and
# Blue Shift (app 130) from Steam with SteamCMD, using your own account.
#
# Run this yourself in a terminal: SteamCMD asks for your password and
# Steam Guard code in its own prompt. Nothing is stored by this script.
#
# Usage: scripts/download-assets.sh [app_id...]
#   Default: 70 130. Half-Life (70) is always included.
#   Steam username comes from $STEAM_USER or a prompt.
#   SteamCMD is downloaded from Valve on first use, into tools/ or
#   $HL_TOOLS_DIR if set.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS_DIR="${HL_TOOLS_DIR:-$ROOT/tools}"
STEAMCMD="$TOOLS_DIR/steamcmd/steamcmd.sh"
ASSETS_DIR="${HL_ASSETS_DIR:-$HOME/Downloads/half-life-steam}"

# Steam app ids. Half-Life's base content is required by every GoldSrc game.
APPS=(70)
for app in "${@:-130}"; do
	[ "$app" = 70 ] || APPS+=("$app")
done

if [ ! -x "$STEAMCMD" ]; then
	echo "==> Downloading SteamCMD from Valve"
	mkdir -p "$TOOLS_DIR/steamcmd"
	curl -fsSL https://steamcdn-a.akamaihd.net/client/installer/steamcmd_osx.tar.gz \
		| tar -xz -C "$TOOLS_DIR/steamcmd"
fi

USERNAME="${STEAM_USER:-}"
if [ -z "$USERNAME" ]; then
	read -r -p "Steam username: " USERNAME
fi

mkdir -p "$ASSETS_DIR"

ARGS=(
	+@sSteamCmdForcePlatformType windows
	+force_install_dir "$ASSETS_DIR"
	+login "$USERNAME"
)
for app in "${APPS[@]}"; do
	ARGS+=(+app_update "$app" validate)
done
ARGS+=(+quit)

"$STEAMCMD" "${ARGS[@]}"

echo
echo "Done. Game folders in $ASSETS_DIR:"
ls -d "$ASSETS_DIR"/*/ 2>/dev/null || true
