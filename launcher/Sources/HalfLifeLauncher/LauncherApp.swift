import AppKit
import SwiftUI

@main
struct LauncherApp: App {
	@NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
	// A plain property: @State is a macro the command-line tools can't expand.
	private let model = LauncherModel()

	var body: some Scene {
		Window("Half-Life Launcher", id: "main") {
			ContentView()
				.environment(model)
				.frame(minHeight: 520)
				.onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
					// Picks up downloads finished in Terminal.
					model.refresh()
				}
		}
		.commands {
			CommandGroup(after: .toolbar) {
				Button("Refresh") { model.refresh() }
					.keyboardShortcut("r")
				// Kept in the menu bar only, for when the engine itself is updated.
				if !model.isSelfContained {
					Button("Rebuild Engine") { model.rebuildEngine() }
						.disabled(model.isBuilding || model.projectRoot == nil)
				}
			}
		}

		Settings {
			SettingsView()
				.environment(model)
				.tint(Theme.hazardOrange)
				.preferredColorScheme(.dark)
		}
	}
}

/// Started via `swift run`, the process isn't a regular app until told so.
final class AppDelegate: NSObject, NSApplicationDelegate {
	func applicationDidFinishLaunching(_ notification: Notification) {
		NSApp.setActivationPolicy(.regular)
		NSApp.activate(ignoringOtherApps: true)
	}

	func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
