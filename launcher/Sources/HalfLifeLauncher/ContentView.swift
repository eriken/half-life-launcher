import SwiftUI

struct ContentView: View {
	@Environment(LauncherModel.self) private var model

	private var selection: Binding<Game.ID?> {
		Binding(get: { model.selectedGameID }, set: { model.selectedGameID = $0 })
	}

	var body: some View {
		NavigationSplitView {
			List(Game.catalog, selection: selection) { game in
				GameRow(game: game, status: model.status(for: game), isPlaying: model.isPlaying(game))
					.tag(game.id)
			}
			// min == ideal, so revealing the sidebar animates to one width instead of
			// animating to the minimum and then snapping to the ideal width.
			.navigationSplitViewColumnWidth(min: 230, ideal: 230, max: 320)
		} detail: {
			if let id = model.selectedGameID, let game = Game.catalog.first(where: { $0.id == id }) {
				GameDetailView(game: game)
					.navigationSplitViewColumnWidth(min: 520, ideal: 640)
			} else {
				ContentUnavailableView("Select a game", systemImage: "gamecontroller")
					.navigationSplitViewColumnWidth(min: 520, ideal: 640)
					.background { Theme.background(accent: Theme.hazardOrange) }
			}
		}
		.toolbar {
			ToolbarItemGroup {
				if let label = model.buildLabel {
					ProgressView().controlSize(.small)
					Text("Building \(label)…").foregroundStyle(.secondary)
				}
				Button {
					model.refresh()
				} label: {
					Label("Refresh", systemImage: "arrow.clockwise")
				}
				.help("Check game files and builds again")
			}
		}
		.tint(Theme.hazardOrange)
		.preferredColorScheme(.dark)
		.alert("Something went wrong",
		       isPresented: Binding(get: { model.lastError != nil }, set: { if !$0 { model.dismissError() } })) {
			Button("OK") { model.dismissError() }
		} message: {
			Text(model.lastError ?? "")
		}
	}
}

struct GameRow: View {
	let game: Game
	let status: GameStatus
	let isPlaying: Bool

	var body: some View {
		HStack(spacing: 10) {
			Image(systemName: game.symbol)
				.font(.title3)
				.frame(width: 26)
				.foregroundStyle(game.accent)
			VStack(alignment: .leading, spacing: 2) {
				Text(game.title).font(.headline)
				Text(subtitle)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
		.padding(.vertical, 4)
	}

	private var subtitle: String {
		if isPlaying { return "Playing" }
		if status.isReady { return "Ready to play" }
		if !status.hasAllAssets { return "Game files needed" }
		return "Needs building"
	}
}
