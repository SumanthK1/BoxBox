import SwiftUI

extension BoxBoxTheme {
    enum Colors {
        static let background = Color(red: 0.05, green: 0.06, blue: 0.10)
        static let surface = Color(red: 0.10, green: 0.12, blue: 0.18)
        static let surfaceRaised = Color(red: 0.14, green: 0.16, blue: 0.24)
        static let accent = Color(red: 1.0, green: 0.36, blue: 0.30)
        static let secondaryAccent = Color(red: 0.34, green: 0.70, blue: 1.0)
        static let textPrimary = Color.white
        static let textSecondary = Color.white.opacity(0.72)
        static let border = Color.white.opacity(0.10)
        static let success = Color(red: 0.25, green: 0.83, blue: 0.53)
        static let warning = Color(red: 1.0, green: 0.76, blue: 0.32)
        static let danger = Color(red: 1.0, green: 0.42, blue: 0.42)
    }
}
