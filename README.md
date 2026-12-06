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

`scripts/make-launcher-app.sh --self-contained` builds the release version instead: the
engine, all game code and SDL3 ship inside the app, and saves go to
`~/Library/Application Support/Half-Life Launcher`. `scripts/make-dmg.sh` packs it into a
disk image.

## Releases

Pushing a tag like `v1.0` runs [the release workflow](.github/workflows/release.yml) on
GitHub Actions. It builds the self-contained app for macOS 14 or later, signs it with a
Developer ID certificate, notarizes it, and attaches the disk image to a GitHub release.
Running the workflow by hand builds the disk image as a downloadable artifact without
publishing anything. Build releases on CI only: local builds contain your own folder paths.

```bash
git tag v1.0
git push origin v1.0
```

The workflow needs these repository secrets (Settings → Secrets and variables → Actions).
Without them it still builds, unsigned, but won't publish a release.

| Secret | What it is |
| --- | --- |
| `DEVELOPER_ID_P12_BASE64` | Your "Developer ID Application" certificate and its private key, exported from Keychain Access as a `.p12` file, then base64-encoded: `base64 -i cert.p12 \| pbcopy` |
| `DEVELOPER_ID_P12_PASSWORD` | The password you gave the `.p12` file when exporting it |
| `APPLE_API_KEY_P8` | The contents of an App Store Connect API key file (`AuthKey_….p8`). Create one under App Store Connect → Users and Access → Integrations → Team Keys, with the Developer role |
| `APPLE_API_KEY_ID` | That key's ID |
| `APPLE_API_ISSUER_ID` | The Issuer ID shown above the list of keys |

Release notes list the exact Xash3D FWGS, hlsdk-portable and SDL versions each build
uses, with links to their sources.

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
