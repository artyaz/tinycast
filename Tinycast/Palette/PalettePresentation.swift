import Foundation

enum PalettePresentation {
    case compactBar, compactWidgets, expanded

    static func resolve(
        compactMode: Bool, mode: PaletteMode, forceExpanded: Bool, query: String,
        showCompactWidgets: @autoclosure () -> Bool
    ) -> Self {
        guard compactMode, mode == .launcher, !forceExpanded, query.allSatisfy(\.isWhitespace) else {
            return .expanded
        }
        guard showCompactWidgets() else { return .compactBar }
        return query.isEmpty ? .compactWidgets : .expanded
    }

    var renderingOutset: CGFloat { self == .compactBar ? Theme.Size.paletteGlassOutset : 0 }

    func height(in metrics: InterfaceMetrics, fittedContentHeight: CGFloat? = nil) -> CGFloat {
        switch self {
        case .compactBar:
            return metrics.size.compactHeight
        case .compactWidgets:
            return metrics.widgetTopInset(includesHeader: true)
                + metrics.size.widgetRowHeight + metrics.spacing.md
        case .expanded:
            guard let fittedContentHeight else { return metrics.size.panelHeight }
            let chrome =
                metrics.size.headerHeight + metrics.size.headerPadding
                + metrics.size.bottomBarHeight
            let floor = chrome + metrics.scaled(Theme.Size.expandedMinContentHeight)
            return min(
                metrics.size.panelHeight,
                max(floor, (chrome + fittedContentHeight).rounded(.up)))
        }
    }

    func selectedWidget(_ selected: LauncherWidget?, in slots: [WidgetLayout.Slot]) -> LauncherWidget? {
        guard self != .compactBar else { return nil }
        if let selected, slots.contains(where: { $0.kind == selected }) { return selected }
        // Compact search has no selection until the user enters the row.
        return self == .expanded ? slots.first?.kind : nil
    }
}
