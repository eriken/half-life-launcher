import SwiftUI

struct GameDetailView: View {
	@Environment(LauncherModel.self) private var model
	let game: Game

	private var status: GameStatus { model.status(for: game) }
	private var baseGame: Game { Game.catalog.first { $0.id == Game.baseGameID }! }

	var body: some View {
		VStack(alignment: .leading, spacing: 20) {
			VStack(alignment: .leading, spacing: 14) {
				header
				HazardStripe()
			}
			steps
			LogView()
		}
		.padding(24)
		.tint(game.accent)
		.background { Theme.background(accent: game.accent) }
		.navigationTitle(game.title)
	}

	private var header: some View {
		HStack(alignment: .center, spacing: 16) {
			Image(systemName: game.symbol)
				.font(.system(size: 34))
				.foregroundStyle(.tint)
				.frame(width: 56, height: 56)
				.background(.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
				.overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.tint.opacity(0.35)))
			VStack(alignment: .leading, spacing: 4) {
				Text(game.title).font(.largeTitle.weight(.semibold))
				Text("\(game.developer) · \(String(game.year))")
					.font(.system(.callout, design: .monospaced))
					.textCase(.uppercase)
					.kerning(1)
					.foregroundStyle(.secondary)
			}
			Spacer()
			VStack(alignment: .trailing, spacing: 8) {
				playButton
				displayModePicker
			}
		}
	}

	@ViewBuilder
	private var playButton: some View {
		if model.isPlaying(game) {
			Button(role: .destructive) {
				model.stopGame()
			} label: {
				Label("Stop", systemImage: "stop.fill")
					.frame(minWidth: 90)
			}
			.controlSize(.large)
			.help("Quit the running game")
		} else if status.isReady && !model.isPlaying {
			Button {
				model.play(game)
			} label: {
				Label("Play", systemImage: "play.fill")
					.frame(minWidth: 90)
			}
			.buttonStyle(.borderedProminent)
			.controlSize(.large)
			.keyboardShortcut(.defaultAction)
		} else {
			// Not playable yet: a plain grey button, plus the reason underneath.
			VStack(alignment: .trailing, spacing: 6) {
				Button {} label: {
					Label("Play", systemImage: "play.fill")
						.frame(minWidth: 90)
				}
				.buttonStyle(.bordered)
				.controlSize(.large)
				.disabled(true)
				Text(notReadyReason)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
	}

	private var displayModePicker: some View {
		Picker("Display", selection: Binding(get: { model.displayMode }, set: { model.displayMode = $0 })) {
			ForEach(DisplayMode.allCases) { mode in
				Text(mode.title).tag(mode)
			}
		}
		.pickerStyle(.segmented)
		.labelsHidden()
		.fixedSize()
		.disabled(model.isPlaying)
		.help(model.displayMode == .fullscreen
			? "Fullscreen: switching apps with ⌘-Tab doesn't bring the game back."
			: "Windowed: a normal Mac window, so ⌘-Tab works.")
	}

	private var notReadyReason: String {
		if model.isPlaying { return "Another game is running" }
		if !status.baseAssetsInstalled { return "Needs Half-Life base files" }
		if !status.assetsInstalled { return "Needs game files" }
		return "Needs building"
	}

	private var steps: some View {
		GroupBox {
			VStack(spacing: 0) {
				if game.id != Game.baseGameID {
					StepRow(
						title: "Half-Life base files",
						detail: status.baseAssetsInstalled
							? "Installed. Every Half-Life game needs these."
							: "Required by every Half-Life game.",
						done: status.baseAssetsInstalled
					) {
						downloadButton(for: baseGame, installed: status.baseAssetsInstalled)
					}
					Divider()
				}
				StepRow(
					title: "Game files",
					detail: status.assetsInstalled
						? "Installed in \(model.assetsDirectory.displayPath)"
						: "Downloaded from Steam with your own account (app \(game.steamAppID)).",
					done: status.assetsInstalled
				) {
					if status.assetsInstalled {
						Button("Show in Finder") { model.revealAssets(game) }
					}
					downloadButton(for: game, installed: status.assetsInstalled)
				}
				Divider()
				StepRow(
					title: "Engine and game code",
					detail: buildDetail,
					done: status.isBuilt
				) {
					// The self-contained app ships the engine and game code prebuilt.
					if !model.isSelfContained {
						Button(status.gameBuilt ? "Rebuild" : "Build") { model.build(game) }
							.disabled(model.isBuilding || model.projectRoot == nil)
					}
				}
			}
		}
		.groupBoxStyle(PanelStyle())
	}

	private var buildDetail: String {
		if model.isSelfContained {
			return status.isBuilt ? "Xash3D FWGS and \(game.title) code are included with the app."
				: "Missing from the app. Download it again."
		}
		if model.buildLabel == game.title { return "Building…" }
		if status.isBuilt { return "Xash3D FWGS and \(game.title) code are built for this Mac." }
		if status.engineBuilt { return "Compiles \(game.title) from hlsdk-portable (\(game.sdkBranch))." }
		return "Compiles the Xash3D FWGS engine and \(game.title) from source."
	}

	@ViewBuilder
	private func downloadButton(for target: Game, installed: Bool) -> some View {
		Button(installed ? "Verify" : "Download") { model.download(target) }
			.help("Opens Terminal running SteamCMD. You sign in to Steam there.")
	}
}

private struct StepRow<Actions: View>: View {
	let title: String
	let detail: String
	let done: Bool
	@ViewBuilder let actions: Actions

	var body: some View {
		HStack(spacing: 12) {
			Image(systemName: done ? "checkmark.circle.fill" : "circle.dashed")
				.font(.title2)
				.foregroundStyle(done ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
			VStack(alignment: .leading, spacing: 2) {
				Text(title).font(.headline)
				Text(detail)
					.font(.callout)
					.foregroundStyle(.secondary)
					.lineLimit(2)
					.truncationMode(.middle)
			}
			Spacer()
			actions
		}
		.padding(.vertical, 10)
		.padding(.horizontal, 6)
	}
}

struct LogView: View {
	@Environment(LauncherModel.self) private var model

	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			HStack {
				Text("LOG")
					.font(.system(.caption, design: .monospaced).weight(.semibold))
					.kerning(2)
					.foregroundStyle(.secondary)
				Spacer()
				if model.isBuilding {
					Button("Cancel Build") { model.cancelBuild() }
				}
				Button("Clear") { model.clearLog() }
					.disabled(model.log.isEmpty)
			}
			ScrollViewReader { proxy in
				ScrollView {
					Text(model.log.isEmpty ? "Build and game output appears here." : model.log)
						.font(.system(.caption, design: .monospaced))
						.foregroundStyle(Theme.terminalAmber.opacity(model.log.isEmpty ? 0.45 : 0.95))
						.textSelection(.enabled)
						.frame(maxWidth: .infinity, alignment: .leading)
						.padding(8)
					Color.clear.frame(height: 1).id("end")
				}
				.background(Theme.terminal, in: RoundedRectangle(cornerRadius: 8))
				.overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.panelStroke))
				.onChange(of: model.log) {
					proxy.scrollTo("end", anchor: .bottom)
				}
			}
		}
		.frame(maxHeight: .infinity)
	}
}
