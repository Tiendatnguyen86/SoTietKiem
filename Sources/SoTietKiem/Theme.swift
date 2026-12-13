import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

enum Theme {
    // Deep forest teal: >4.5:1 contrast on both light and dark system backgrounds.
    static let accent: Color = adaptiveColor(
        light: (0.059, 0.463, 0.431),   // #0F766E
        dark: (0.176, 0.831, 0.749)     // #2DD4BF
    )

    // Semantic financial meaning only (inflow, outflow, debt).
    static let income: Color = adaptiveColor(
        light: (0.086, 0.502, 0.239),   // #16803D
        dark: (0.290, 0.871, 0.502)     // #4ADE80
    )

    static let expense: Color = adaptiveColor(
        light: (0.725, 0.110, 0.110),   // #B91C1C
        dark: (0.973, 0.443, 0.443)     // #F87171
    )

    static let debt: Color = adaptiveColor(
        light: (0.302, 0.341, 0.620),   // #4D579E
        dark: (0.588, 0.643, 0.961)     // #96A4F5
    )

    static var groupedBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .systemGroupedBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    static var surfaceBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    static var tertiarySurface: Color {
        #if canImport(UIKit)
        Color(uiColor: .tertiarySystemGroupedBackground)
        #else
        Color(nsColor: .underPageBackgroundColor)
        #endif
    }

    static var separator: Color {
        #if canImport(UIKit)
        Color(uiColor: .separator)
        #else
        Color.gray.opacity(0.25)
        #endif
    }

    // 4pt spacing scale
    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space5: CGFloat = 20
    static let space6: CGFloat = 24

    // Nested continuous corner radii
    static let cardRadius: CGFloat = 16
    static let innerRadius: CGFloat = 12
    static let controlRadius: CGFloat = 10

    private static func adaptiveColor(
        light: (CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat)
    ) -> Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            let tuple = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: tuple.0, green: tuple.1, blue: tuple.2, alpha: 1.0)
        })
        #else
        Color(red: light.0, green: light.1, blue: light.2)
        #endif
    }
}

extension ToolbarItemPlacement {
    static var trailingAction: ToolbarItemPlacement {
        #if os(iOS)
        return .topBarTrailing
        #else
        return .primaryAction
        #endif
    }
}

extension View {
    @ViewBuilder
    func iosInsetGroupedList() -> some View {
        #if os(iOS)
        self.listStyle(.insetGrouped)
        #else
        self.listStyle(.inset)
        #endif
    }

    @ViewBuilder
    func iosInlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder
    func iosDecimalPadKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.decimalPad)
        #else
        self
        #endif
    }

    @ViewBuilder
    func iosASCIIKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.asciiCapable)
        #else
        self
        #endif
    }
}
