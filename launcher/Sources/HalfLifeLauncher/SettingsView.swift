import AppKit
import SwiftUI

struct SettingsView: View {
	@Environment(LauncherModel.self) private var model

	var body: some View {
		Form {
			LabeledContent("Game files") {
				VStack(alignment: .leading, spacing: 6) {
					Text(model.assetsDirectory.displayPath)
						.textSelection(.enabled)
						.truncationMode(.middle)
					HStack {
						Button("Choose…", action: chooseAssetsFolder)
						Button("Use Default") { model.assetsDirectory = LauncherModel.defaultAssetsDirectory }
							.disabled(model.assetsDirectory == LauncherModel.defaultAssetsDirectory)
					}
				}
			}
			if let paths = model.paths, paths.isSelfContained {
				LabeledContent("Saves and settings") {
					Text(paths.run.displayPath)
						.textSelection(.enabled)
						.truncationMode(.middle)
				}
			} else {
				LabeledContent("Project folder") {
					Text(model.projectRoot?.displayPath ?? "Not found")
						.textSelection(.enabled)
						.foregroundStyle(model.projectRoot == nil ? .red : .primary)
				}
			}
		}
		.formStyle(.grouped)
		.frame(width: 520)
		.padding()
	}

	private func chooseAssetsFolder() {
		let panel = NSOpenPanel()
		panel.canChooseDirectories = true
		panel.canChooseFiles = false
		panel.canCreateDirectories = true
		panel.directoryURL = model.assetsDirectory
		panel.prompt = "Use Folder"
		panel.message = "Choose the folder Steam game files are downloaded into."
		if panel.runModal() == .OK, let url = panel.url {
			model.assetsDirectory = url
		}
	}
}
