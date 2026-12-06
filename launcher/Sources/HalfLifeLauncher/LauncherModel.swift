import AppKit
import Foundation
import Observation

extension URL {
	/// The path with the home folder shown as ~, so the username isn't on screen.
	var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

/// Owns paths, on-disk status and the scripts the launcher runs.
@MainActor
@Observable
final class LauncherModel {
	private(set) var statuses: [String: GameStatus] = [:]
	/// What is being built right now, if anything.
	private(set) var buildLabel: String?
	/// The game currently running, if any.
	private(set) var playingGameID: String?
	private(set) var log = ""
	private(set) var lastError: String?
	var selectedGameID: Game.ID? = "bshift"

	var displayMode: DisplayMode {
		didSet { UserDefaults.standard.set(displayMode.rawValue, forKey: Keys.displayMode) }
	}

	var assetsDirectory: URL {
		didSet { UserDefaults.standard.set(assetsDirectory.path, forKey: Keys.assetsDirectory); refresh() }
	}
	let projectRoot: URL?

	private var buildProcess: Process?
	private var gameProcess: Process?
	private static let maxLogLength = 200_000

	private enum Keys {
		static let assetsDirectory = "assetsDirectory"
		static let displayMode = "displayMode"
	}

	static let defaultAssetsDirectory = FileManager.default.homeDirectoryForCurrentUser
		.appendingPathComponent("Downloads/half-life-steam")

	init() {
		projectRoot = Self.locateProjectRoot()
		if let saved = UserDefaults.standard.string(forKey: Keys.assetsDirectory) {
			assetsDirectory = URL(fileURLWithPath: saved)
		} else {
			assetsDirectory = Self.defaultAssetsDirectory
		}
		displayMode = UserDefaults.standard.string(forKey: Keys.displayMode)
			.flatMap(DisplayMode.init(rawValue:)) ?? .windowed
		refresh()
	}

	// MARK: - Status

	func status(for game: Game) -> GameStatus {
		statuses[game.id] ?? GameStatus()
	}

	var isBuilding: Bool { buildLabel != nil }
	var isPlaying: Bool { playingGameID != nil }

	func isPlaying(_ game: Game) -> Bool {
		playingGameID == game.id
	}

	func refresh() {
		let fm = FileManager.default
		let base = assetsDirectory.appendingPathComponent("\(Game.baseGameID)/liblist.gam").path
		let baseInstalled = fm.fileExists(atPath: base)
		let engineBuilt = projectRoot.map {
			fm.isExecutableFile(atPath: $0.appendingPathComponent("build/engine/xash3d").path)
		} ?? false

		var result: [String: GameStatus] = [:]
		for game in Game.catalog {
			var status = GameStatus()
			status.baseAssetsInstalled = baseInstalled
			status.assetsInstalled = fm.fileExists(
				atPath: assetsDirectory.appendingPathComponent("\(game.id)/liblist.gam").path)
			status.engineBuilt = engineBuilt
			if let root = projectRoot {
				let gameDir = root.appendingPathComponent("build/games/\(game.id)")
				status.gameBuilt = Self.containsDylib(gameDir.appendingPathComponent("dlls"))
					&& Self.containsDylib(gameDir.appendingPathComponent("cl_dlls"))
			}
			result[game.id] = status
		}
		statuses = result
	}

	private static func containsDylib(_ dir: URL) -> Bool {
		let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
		return files.contains { $0.hasSuffix(".dylib") }
	}

	// MARK: - Actions

	/// Opens Terminal running SteamCMD, so the Steam password and Steam Guard
	/// code are typed into SteamCMD itself and never pass through the launcher.
	func download(_ game: Game) {
		guard let script = scriptURL("download-assets.sh") else { return }
		let command = """
		#!/bin/bash
		export HL_ASSETS_DIR=\(Self.shellQuote(assetsDirectory.path))
		\(Self.shellQuote(script.path)) \(game.steamAppID)
		echo
		echo "You can close this window and return to the launcher."
		"""
		let file = FileManager.default.temporaryDirectory
			.appendingPathComponent("download-\(game.id).command")
		do {
			try command.write(to: file, atomically: true, encoding: .utf8)
			try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
			appendLog("==> Opened Terminal to download \(game.title) (Steam app \(game.steamAppID))\n")
			NSWorkspace.shared.open(file)
		} catch {
			lastError = "Couldn't start the download: \(error.localizedDescription)"
		}
	}

	func build(_ game: Game) {
		runBuild(label: game.title, arguments: [game.sdkBranch])
	}

	func rebuildEngine() {
		runBuild(label: "Engine", arguments: ["engine"])
	}

	private func runBuild(label: String, arguments: [String]) {
		guard !isBuilding, let script = scriptURL("build.sh") else { return }
		appendLog("==> Building \(label)\n")
		do {
			buildProcess = try runScript(script, arguments: arguments) { [weak self] status in
				guard let self else { return }
				self.appendLog(status == 0 ? "==> \(label) built\n" : "==> Build failed (exit \(status))\n")
				if status != 0 { self.lastError = "Building \(label) failed. See the log for details." }
				self.buildProcess = nil
				self.buildLabel = nil
				self.refresh()
			}
			buildLabel = label
		} catch {
			lastError = "Couldn't run build.sh: \(error.localizedDescription)"
		}
	}

	func play(_ game: Game) {
		guard gameProcess == nil, let script = scriptURL("play.sh") else { return }
		appendLog("==> Launching \(game.title) (\(displayMode.title.lowercased()))\n")
		do {
			gameProcess = try runScript(script, arguments: [game.id]) { [weak self] status in
				guard let self else { return }
				self.appendLog("==> \(game.title) exited (status \(status))\n")
				self.gameProcess = nil
				self.playingGameID = nil
			}
			playingGameID = game.id
		} catch {
			lastError = "Couldn't run play.sh: \(error.localizedDescription)"
		}
	}

	/// Asks the game to quit, then force-quits it if it doesn't.
	func stopGame() {
		guard let process = gameProcess else { return }
		process.terminate()
		DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
			if process.isRunning { kill(process.processIdentifier, SIGKILL) }
		}
	}

	func cancelBuild() {
		buildProcess?.terminate()
	}

	func clearLog() { log = "" }
	func dismissError() { lastError = nil }

	func revealAssets(_ game: Game) {
		let dir = assetsDirectory.appendingPathComponent(game.id)
		let target = FileManager.default.fileExists(atPath: dir.path) ? dir : assetsDirectory
		NSWorkspace.shared.activateFileViewerSelecting([target])
	}

	// MARK: - Process plumbing

	private func scriptURL(_ name: String) -> URL? {
		guard let root = projectRoot else {
			lastError = "Couldn't find the project folder (the one containing scripts/)."
			return nil
		}
		return root.appendingPathComponent("scripts/\(name)")
	}

	private func runScript(_ script: URL, arguments: [String],
	                       onExit: @escaping @MainActor (Int32) -> Void) throws -> Process {
		let process = Process()
		process.executableURL = URL(fileURLWithPath: "/bin/bash")
		process.arguments = [script.path] + arguments
		process.currentDirectoryURL = projectRoot

		// Apps started from Finder get a minimal PATH; the build needs Homebrew's tools.
		var env = ProcessInfo.processInfo.environment
		let path = env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
		env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + path
		env["HL_ASSETS_DIR"] = assetsDirectory.path
		env["HL_DISPLAY_MODE"] = displayMode.rawValue
		env["NOCOLOR"] = "1"
		process.environment = env

		let pipe = Pipe()
		process.standardOutput = pipe
		process.standardError = pipe
		pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
			let data = handle.availableData
			guard !data.isEmpty else { return }
			let text = String(decoding: data, as: UTF8.self)
			Task { @MainActor in self?.appendLog(text) }
		}
		process.terminationHandler = { finished in
			let status = finished.terminationStatus
			Task { @MainActor in
				pipe.fileHandleForReading.readabilityHandler = nil
				onExit(status)
			}
		}
		try process.run()
		return process
	}

	private func appendLog(_ text: String) {
		let clean = text.replacingOccurrences(of: "\u{1B}\\[[0-9;]*m", with: "", options: .regularExpression)
			.replacingOccurrences(of: Self.homePath + "/", with: "~/")
		log += clean
		if log.count > Self.maxLogLength {
			log = String(log.suffix(Self.maxLogLength))
		}
	}

	/// Home folder path, shown as ~ in the log so the username isn't on screen.
	private static let homePath = NSHomeDirectory()

	private static func shellQuote(_ s: String) -> String {
		"'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
	}

	/// The project root is written into the app bundle by make-launcher-app.sh.
	/// When run with `swift run`, it is found by walking up from the executable.
	private static func locateProjectRoot() -> URL? {
		let fm = FileManager.default
		func isRoot(_ url: URL) -> Bool {
			fm.fileExists(atPath: url.appendingPathComponent("scripts/play.sh").path)
		}
		if let path = Bundle.main.object(forInfoDictionaryKey: "HLProjectRoot") as? String,
		   isRoot(URL(fileURLWithPath: path)) {
			return URL(fileURLWithPath: path)
		}
		if let path = ProcessInfo.processInfo.environment["HL_PROJECT_ROOT"],
		   isRoot(URL(fileURLWithPath: path)) {
			return URL(fileURLWithPath: path)
		}
		var dir = Bundle.main.executableURL?.deletingLastPathComponent()
		while let current = dir, current.path != "/" {
			if isRoot(current) { return current }
			dir = current.deletingLastPathComponent()
		}
		return nil
	}
}
