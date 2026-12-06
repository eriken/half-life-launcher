# Contributing

Thanks for helping out! Bug reports, fixes and ideas are all welcome.

## Reporting a bug

Open an [issue](https://github.com/eriken/half-life-launcher/issues) and include:

- Your macOS version and Mac model (for example macOS 15.2, MacBook Air M2)
- The launcher version (Half-Life Launcher → About Half-Life Launcher)
- Which game, and what you did right before the problem
- The launcher's log: the text in the **Log** panel at the bottom of the window

Before pasting a log or screenshot, check it for anything you'd rather keep private, such
as your Mac username in folder paths.

Problems inside the game itself, like a crash on a certain map, often come from the engine
or the game code. Those are worth reporting to
[Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs/issues) or
[hlsdk-portable](https://github.com/FWGS/hlsdk-portable/issues) as well.

## Making changes

1. Fork the repository and create a branch for your change.
2. Build and test it with the steps in [docs/development.md](docs/development.md). For
   launcher changes, `scripts/make-launcher-app.sh` builds the app; try it with at least one
   game.
3. Open a pull request that says what changed and how you tested it. Screenshots help for
   anything visible.

Keep pull requests focused on one thing, and follow the style of the code around your
change.

## Please don't commit

- **Game files** or anything else from Steam or Valve: maps, models, sounds, WADs. The
  launcher downloads these from each player's own Steam account.
- **Build output** (`build/`, `run/`, `src/`, `tools/`). `.gitignore` already skips them.
- **Personal details**, such as full paths with your username, in code, logs or
  screenshots.

## License

By contributing, you agree that your contributions are licensed under the
[MIT License](LICENSE).
