#!/bin/bash
# Builds the Xash3D FWGS engine and game libraries from hlsdk-portable,
# natively for this Mac.
#
# Usage: scripts/build.sh [engine] [branch...]
#   engine  = (re)build the engine. Built automatically when missing.
#   branch  = hlsdk-portable branch: master (Half-Life), bshift, opfor
# Output: build/engine and build/games/<game folder>
# Environment:
#   HL_ENGINE_CONFIGURE_ARGS  Extra arguments for the engine's ./waf configure,
#                             such as --enable-bundled-deps for release builds.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/src"
JOBS="$(sysctl -n hw.ncpu)"

BUILD_ENGINE=0
BRANCHES=()
for arg in "$@"; do
	case "$arg" in
		engine) BUILD_ENGINE=1 ;;
		*) BRANCHES+=("$arg") ;;
	esac
done
[ -x "$ROOT/build/engine/xash3d" ] || BUILD_ENGINE=1

if [ ! -d "$SRC/xash3d-fwgs" ]; then
	echo "==> Cloning xash3d-fwgs"
	git clone --recursive --depth 1 https://github.com/FWGS/xash3d-fwgs.git "$SRC/xash3d-fwgs"
fi
if [ ! -d "$SRC/hlsdk-portable" ]; then
	echo "==> Cloning hlsdk-portable"
	git clone https://github.com/FWGS/hlsdk-portable.git "$SRC/hlsdk-portable"
fi

if [ "$BUILD_ENGINE" = 1 ]; then
	echo "==> Building engine"
	(
		cd "$SRC/xash3d-fwgs"
		# shellcheck disable=SC2086 # word splitting intended
		./waf configure -T release -3 --sdl-use-pkgconfig ${HL_ENGINE_CONFIGURE_ARGS:-}
		./waf build -j"$JOBS"
		./waf install --destdir="$ROOT/build/engine"
	)
fi

for branch in ${BRANCHES[@]+"${BRANCHES[@]}"}; do
	echo "==> Building game libraries: $branch"
	stage="$ROOT/build/.stage-$branch"
	rm -rf "$stage"
	(
		cd "$SRC/hlsdk-portable"
		git checkout -q "$branch"
		git submodule update --init --recursive
		./waf configure -T release -8
		./waf build -j"$JOBS"
		./waf install --destdir="$stage"
	)
	# The install contains exactly one game folder (valve, bshift, gearbox...).
	for dir in "$stage"/*/; do
		game="$(basename "$dir")"
		mkdir -p "$ROOT/build/games"
		rm -rf "$ROOT/build/games/$game"
		mv "$dir" "$ROOT/build/games/$game"
		echo "==> Installed build/games/$game"
	done
	rm -rf "$stage"
done

echo "==> Done"
