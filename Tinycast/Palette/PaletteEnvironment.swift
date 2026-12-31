import SwiftUI

/// A stored environment value would freeze at panel-build time; a body re-reads under Observation.
private struct InterfaceMetricsScope: ViewModifier {
    let settings: AppSettings

    func body(content: Content) -> some View {
        content.environment(\.metrics, settings.interfaceSize.metrics)
    }
}

extension EnvironmentValues {
    /// Drives the lightweight entrance of visible rows on expand or open; defaults to settled.
    @Entry var paletteEntriesRevealed = true
}

/// Reports a dynamically sized expanded screen's scroll content height to `RootPaletteView`.
struct PaletteFittedContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat? { nil }

    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = nextValue() ?? value
    }
}

extension View {
    /// Shared, so the ⌘K menu's own hosted hierarchy cannot drift from the palette's.
    func paletteEnvironment(_ core: AppCore) -> some View {
        self
            .modifier(InterfaceMetricsScope(settings: core.settings))
            .environment(core)
            .environment(core.settings)
            .environment(core.palette)
            .environment(core.widgets)
            .environment(core.appIndex)
            .environment(core.clipboardStore)
            .environment(core.favorites)
            .environment(core.visibility)
            .environment(core.aliases)
            .environment(core.fallbacks)
            .environment(core.calcHistory)
            .environment(core.currencyRates)
            .environment(core.emojiIndex)
            .environment(core.frequentEmoji)
            .environment(core.fileSearch)
            .environment(core.dictionary)
            .environment(core.menuSearch)
            .environment(core.windowSwitch)
            .environment(core.runningApps)
            .environment(core.hotKeys)
            .environment(core.uninstall)
            .environment(core.quicklinks)
            .environment(core.snippetsStore)
            .environment(core.calendarStore)
            .environment(core.meetingClock)
            .environment(core.updateCoordinator)
            .motionScope()
    }
}
