import Foundation

/// A GoldSrc game the launcher knows how to build and run.
struct Game: Identifiable, Hashable {
	/// Game folder name, as used by Steam and the engine's `-game` argument.
	let id: String
	let title: String
	let developer: String
	let year: Int
	/// Steam app id, used by SteamCMD.
	let steamAppID: Int
	/// hlsdk-portable branch containing the game code.
	let sdkBranch: String
	let symbol: String

	static let baseGameID = "valve"

	static let catalog: [Game] = [
		Game(id: "valve", title: "Half-Life", developer: "Valve", year: 1998,
		     steamAppID: 70, sdkBranch: "master", symbol: "flask"),
		Game(id: "gearbox", title: "Opposing Force", developer: "Gearbox Software", year: 1999,
		     steamAppID: 50, sdkBranch: "opfor", symbol: "shield.lefthalf.filled"),
		Game(id: "bshift", title: "Blue Shift", developer: "Gearbox Software", year: 2001,
		     steamAppID: 130, sdkBranch: "bshift", symbol: "lock.shield"),
	]
}

/// How the game window is shown. Fullscreen breaks Cmd-Tab on macOS.
enum DisplayMode: String, CaseIterable, Identifiable {
	case windowed
	case fullscreen

	var id: String { rawValue }
	var title: String { self == .windowed ? "Windowed" : "Fullscreen" }
}

/// What is present on disk for one game.
struct GameStatus: Equatable {
	var assetsInstalled = false
	var baseAssetsInstalled = false
	var engineBuilt = false
	var gameBuilt = false

	var hasAllAssets: Bool { assetsInstalled && baseAssetsInstalled }
	var isBuilt: Bool { engineBuilt && gameBuilt }
	var isReady: Bool { hasAllAssets && isBuilt }
}
