// swift-tools-version: 6.0
import PackageDescription

let package = Package(
	name: "HalfLifeLauncher",
	platforms: [.macOS(.v14)],
	targets: [
		.executableTarget(
			name: "HalfLifeLauncher",
			path: "Sources/HalfLifeLauncher",
			swiftSettings: [.swiftLanguageMode(.v5)]
		),
	]
)
