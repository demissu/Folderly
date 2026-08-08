import Foundation
import AppKit

struct IconPreset: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var styleRawValue: String
    var symbol: String

    var backgroundRed: Double
    var backgroundGreen: Double
    var backgroundBlue: Double
    var backgroundAlpha: Double

    var foregroundRed: Double
    var foregroundGreen: Double
    var foregroundBlue: Double
    var foregroundAlpha: Double

    init(
        id: UUID = UUID(),
        name: String,
        styleRawValue: String,
        symbol: String,
        background: NSColor,
        foreground: NSColor
    ) {
        self.id = id
        self.name = name
        self.styleRawValue = styleRawValue
        self.symbol = symbol

        let bg = background.usingColorSpace(.deviceRGB) ?? background
        let fg = foreground.usingColorSpace(.deviceRGB) ?? foreground

        backgroundRed = Double(bg.redComponent)
        backgroundGreen = Double(bg.greenComponent)
        backgroundBlue = Double(bg.blueComponent)
        backgroundAlpha = Double(bg.alphaComponent)

        foregroundRed = Double(fg.redComponent)
        foregroundGreen = Double(fg.greenComponent)
        foregroundBlue = Double(fg.blueComponent)
        foregroundAlpha = Double(fg.alphaComponent)
    }

    var backgroundColor: NSColor {
        NSColor(
            calibratedRed: backgroundRed,
            green: backgroundGreen,
            blue: backgroundBlue,
            alpha: backgroundAlpha
        )
    }

    var foregroundColor: NSColor {
        NSColor(
            calibratedRed: foregroundRed,
            green: foregroundGreen,
            blue: foregroundBlue,
            alpha: foregroundAlpha
        )
    }
}
