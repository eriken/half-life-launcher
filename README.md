# Half-Life Launcher for Mac

Play **Half-Life**, **Opposing Force** and **Blue Shift** on your Apple Silicon Mac, natively,
with no Windows, Wine or emulation needed.

![The launcher with Half-Life selected](docs/screenshot.png)

The launcher downloads the games from your own Steam account and runs them with
[Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs), an open-source engine that plays the
original games. Everything else is included: there's nothing to install or compile.

## What you need

- A Mac with Apple Silicon (M1 or newer) and macOS 14 Sonoma or later
- The games on your Steam account. Each game needs Half-Life, since they share its files.

## Getting started

1. **Download** the latest `.dmg` from the
   [Releases page](https://github.com/eriken/half-life-launcher/releases/latest).
2. **Install:** open it and drag **Half-Life Launcher** into Applications.
3. **Choose a game** in the launcher and click **Download**. A Terminal window opens where
   you sign in to Steam, with your Steam Guard code if asked. The launcher never sees your
   password. Half-Life's files download first if you don't have them yet.
4. **Click Play.**

Downloads go to `~/Downloads/half-life-steam`. To use another folder, open
**Half-Life Launcher → Settings**.

## Tips

- **Windowed or fullscreen:** pick one under the Play button. Windowed is the default,
  because switching apps with ⌘-Tab doesn't bring a fullscreen game back on macOS.
- **Console:** press the key left of `1` (on many non-US keyboards, the key left of `Z`).
- **Bigger HUD on large screens:** type `hud_scale 2` in the console, then restart the game.
- **Saves and settings** are kept in `~/Library/Application Support/Half-Life Launcher`.
  Your Steam files are never changed.

## Uninstalling

Delete the app, the `~/Library/Application Support/Half-Life Launcher` folder, and the
game files folder (`~/Downloads/half-life-steam` unless you changed it).

## Credits

Made possible by [Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs),
[hlsdk-portable](https://github.com/FWGS/hlsdk-portable) and [SDL](https://www.libsdl.org).
Each release lists the exact versions it was built from.

This project isn't affiliated with or endorsed by Valve or Gearbox Software. Half-Life,
Opposing Force and Blue Shift are their trademarks, and you need your own copies from Steam.

## Contributing and license

Found a bug or want to help? See [CONTRIBUTING.md](CONTRIBUTING.md). To build it yourself or
make a release, see [docs/development.md](docs/development.md).

The launcher is released under the [MIT License](LICENSE). The engine, game code and SDL
bundled in the app keep their own licenses.
