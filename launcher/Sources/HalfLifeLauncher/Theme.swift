import SwiftUI

/// Colours for an industrial research-facility look: dark steel panels,
/// hazard-suit orange and an amber terminal for the log. Always dark.
enum Theme {
	static let hazardOrange = Color(hex: 0xFF9A1F)
	static let hazardYellow = Color(hex: 0xF2A516)
	static let terminalAmber = Color(hex: 0xFFB347)

	static let backgroundTop = Color(hex: 0x23262A)
	static let backgroundBottom = Color(hex: 0x111315)
	static let panel = Color(hex: 0x1A1D20).opacity(0.85)
	static let panelStroke = Color.white.opacity(0.08)
	static let terminal = Color(hex: 0x0A0B0C)

	/// Window background for the detail pane, with a faint glow in the accent colour.
	static func background(accent: Color) -> some View {
		ZStack {
			LinearGradient(colors: [backgroundTop, backgroundBottom], startPoint: .top, endPoint: .bottom)
			RadialGradient(colors: [accent.opacity(0.16), .clear], center: .topTrailing,
			               startRadius: 0, endRadius: 520)
		}
		.ignoresSafeArea()
	}
}

extension Game {
	/// Each game gets its own accent: hazard-suit orange, military green, security blue.
	var accent: Color {
		switch id {
		case "gearbox": Color(hex: 0x8DB340)
		case "bshift": Color(hex: 0x4A90E2)
		default: Theme.hazardOrange
		}
	}
}

extension Color {
	init(hex: UInt32) {
		self.init(.sRGB,
		          red: Double((hex >> 16) & 0xff) / 255,
		          green: Double((hex >> 8) & 0xff) / 255,
		          blue: Double(hex & 0xff) / 255)
	}
}

/// A thin band of diagonal yellow and black warning stripes.
struct HazardStripe: View {
	var height: CGFloat = 6

	var body: some View {
		Canvas { context, size in
			context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.hazardYellow))
			let step = height * 2.4
			var x = -size.height
			while x < size.width {
				var stripe = Path()
				stripe.move(to: CGPoint(x: x, y: size.height))
				stripe.addLine(to: CGPoint(x: x + step / 2, y: size.height))
				stripe.addLine(to: CGPoint(x: x + step / 2 + size.height, y: 0))
				stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
				stripe.closeSubpath()
				context.fill(stripe, with: .color(Color(hex: 0x16181A)))
				x += step
			}
		}
		.frame(height: height)
		.clipShape(RoundedRectangle(cornerRadius: 2))
	}
}

/// A dark steel panel, used in place of GroupBox.
struct PanelStyle: GroupBoxStyle {
	func makeBody(configuration: Configuration) -> some View {
		configuration.content
			.padding(.horizontal, 10)
			.padding(.vertical, 4)
			.background(Theme.panel, in: RoundedRectangle(cornerRadius: 10))
			.overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.panelStroke))
	}
}
