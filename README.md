# Half-Life Launcher

Play Half-Life, Opposing Force and Blue Shift natively on Apple Silicon Macs with the
open-source [Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs) engine and
[hlsdk-portable](https://github.com/FWGS/hlsdk-portable) game code.

![The launcher with Half-Life selected](docs/screenshot.png)

No game content is included: you download your own copies from Steam with SteamCMD,
signing in to Steam yourself in Terminal.

## Requirements

- An Apple Silicon Mac with the Xcode Command Line Tools
- Homebrew packages: `brew install sdl3 pkg-config`
- The games on your Steam account

## Launcher app

```bash
scripts/make-launcher-app.sh
open "build/Half-Life Launcher.app"
```

For each game, the launcher shows which files are present and offers buttons to
download, build and play.

## Scripts

| Script | What it does |
| --- | --- |
| `scripts/download-assets.sh [app_id...]` | Downloads game files with SteamCMD (70 Half-Life, 50 Opposing Force, 130 Blue Shift) into `~/Downloads/half-life-steam`, or `$HL_ASSETS_DIR` if set. |
| `scripts/build.sh [engine] [branch...]` | Clones and builds the engine, then the game code (`master`, `opfor`, `bshift`). |
| `scripts/play.sh [game]` | Starts a game (`valve`, `gearbox` or `bshift`). `HL_DISPLAY_MODE=fullscreen` turns on fullscreen. |

The Steam files are mounted read-only. Saves and settings are kept in `run/`.

## Notes

- Windowed is the default mode, because ⌘-Tab doesn't bring a fullscreen game back on macOS.
- The developer console is enabled. Its key is the one left of `1` on US keyboards; on many
  ISO keyboards it is the key left of `Z`.
- Larger HUD: run `hud_scale 2` in the console, then restart the game.
