import SwiftUI
import UIKit

enum PaperTheme {
    // Fixed light palette for saved reports, independent of the device appearance.
    static let cream = UIColor(red: 250/255, green: 246/255, blue: 239/255, alpha: 1)
    static let espresso = UIColor(red: 52/255, green: 45/255, blue: 39/255, alpha: 1)
    static let clay = UIColor(red: 147/255, green: 67/255, blue: 40/255, alpha: 1)

    private static func adaptive(_ light: UIColor, _ dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }

    static let canvas = adaptive(cream, UIColor(red: 33/255, green: 30/255, blue: 28/255, alpha: 1))
    static let surface = adaptive(
        UIColor(red: 1, green: 253/255, blue: 249/255, alpha: 1),
        UIColor(red: 48/255, green: 43/255, blue: 39/255, alpha: 1)
    )
    static let ink = adaptive(espresso, cream)
    static let muted = ink.opacity(0.74)
    static let accent = adaptive(clay, UIColor(red: 248/255, green: 178/255, blue: 142/255, alpha: 1))
    static let onAccent = adaptive(cream, espresso)

    /// Compare each axis independently, always against the present result.
    static func typeLabel(_ type: String, present: String?) -> Text {
        guard let present, type.count == present.count else { return Text(verbatim: type) }
        let letters = zip(type, present).map { letter, reference in
            var part = AttributedString(String(letter))
            if letter != reference {
                part.foregroundColor = accent
                part.underlineStyle = .single
            }
            return part
        }
        return Text(letters.reduce(into: AttributedString()) { $0.append($1) })
    }
}

extension View {
    func paperScreen() -> some View {
        self
            .foregroundStyle(PaperTheme.ink)
            .tint(PaperTheme.accent)
            .background(PaperTheme.canvas.ignoresSafeArea())
    }
}
