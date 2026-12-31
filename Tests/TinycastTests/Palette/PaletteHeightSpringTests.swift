import CoreGraphics
import Foundation
import Testing

@testable import Tinycast

extension PaletteSuite {
    @Suite("Height Spring")
    struct PaletteHeightSpringTests {
        @Test func expandingSpringStartsAtCompactOvershootsSlightlyAndSettlesAtTarget() {
            let compact = InterfaceMetrics.standard.size.compactHeight
            let expanded = InterfaceMetrics.standard.size.panelHeight
            let spring = PaletteHeightSpring(
                from: compact, to: expanded, at: 0,
                response: Theme.PaletteMotion.expandResponse,
                dampingFraction: Theme.PaletteMotion.expandDamping)

            let start = spring.sample(at: 0)
            #expect(abs(start.value - compact) < 0.001)
            #expect(!start.isSettled)

            var peak = compact
            var settledTime: TimeInterval?
            for step in 1...120 {
                let time = Double(step) / 120.0
                let sample = spring.sample(at: time)
                peak = max(peak, sample.value)
                if sample.isSettled, settledTime == nil {
                    settledTime = time
                    #expect(sample.value == expanded)
                    #expect(sample.velocity == 0)
                }
            }

            // Slightly bouncy: genuine overshoot past expanded height, kept tight so it never feels loose.
            #expect(peak > expanded + 2)
            #expect(peak < expanded + 16)
            #expect(settledTime != nil)
            #expect((settledTime ?? 1) < 0.5)
        }

        @Test func collapsingSpringSettlesQuicklyAtCompactWidgetsHeight() {
            let expanded = InterfaceMetrics.standard.size.panelHeight
            let widgets = PalettePresentation.compactWidgets.height(in: .standard)
            let spring = PaletteHeightSpring(
                from: expanded, to: widgets, at: 0,
                response: Theme.PaletteMotion.collapseResponse,
                dampingFraction: Theme.PaletteMotion.collapseDamping)

            var minimum = expanded
            var settledTime: TimeInterval?
            for step in 1...120 {
                let time = Double(step) / 120.0
                let sample = spring.sample(at: time)
                minimum = min(minimum, sample.value)
                if sample.isSettled, settledTime == nil {
                    settledTime = time
                }
            }

            #expect(minimum >= widgets - 4)
            #expect(settledTime != nil)
            #expect((settledTime ?? 1) < 0.5)
        }

        @Test func shrinkingToFitFewerEntriesUsesSameSlightlyBouncySpring() {
            let expanded = InterfaceMetrics.standard.size.panelHeight
            let fitted: CGFloat = 240
            let spring = PaletteHeightSpring(
                from: expanded, to: fitted, at: 0,
                response: Theme.PaletteMotion.expandResponse,
                dampingFraction: Theme.PaletteMotion.expandDamping)

            var trough = expanded
            var settledTime: TimeInterval?
            for step in 1...120 {
                let time = Double(step) / 120.0
                let sample = spring.sample(at: time)
                trough = min(trough, sample.value)
                if sample.isSettled, settledTime == nil {
                    settledTime = time
                    #expect(sample.value == fitted)
                }
            }

            #expect(trough < fitted - 2)
            #expect(trough > fitted - 12)
            #expect(settledTime != nil)
            #expect((settledTime ?? 1) < 0.5)
        }

        @Test func retargetingMidFlightPreservesPositionAndVelocityContinuously() {
            let compact = InterfaceMetrics.standard.size.compactHeight
            let expanded = InterfaceMetrics.standard.size.panelHeight
            let widgets = PalettePresentation.compactWidgets.height(in: .standard)
            let expand = PaletteHeightSpring(
                from: compact, to: expanded, at: 10.0,
                response: Theme.PaletteMotion.expandResponse,
                dampingFraction: Theme.PaletteMotion.expandDamping)

            let interruptAt = 10.08
            let before = expand.sample(at: interruptAt)
            let reversed = expand.retargeted(
                to: widgets, at: interruptAt,
                response: Theme.PaletteMotion.collapseResponse,
                dampingFraction: Theme.PaletteMotion.collapseDamping)
            let after = reversed.sample(at: interruptAt)

            #expect(abs(after.value - before.value) < 0.001)
            #expect(abs(after.velocity - before.velocity) < 0.001)
            #expect(reversed.sample(at: interruptAt + 0.6).isSettled)
            #expect(reversed.sample(at: interruptAt + 0.6).value == widgets)
        }

        @Test(arguments: [0.5, 1.0, 1.5])
        func allDampingRegimesRemainFiniteAndSettle(_ damping: Double) {
            let spring = PaletteHeightSpring(
                from: 56, to: 475, at: 0, response: 0.25, dampingFraction: damping)
            for step in 0...60 {
                let sample = spring.sample(at: Double(step) / 60.0)
                #expect(sample.value.isFinite)
                #expect(sample.velocity.isFinite)
            }
            let end = spring.sample(at: 2.0)
            #expect(end.isSettled)
            #expect(end.value == 475)
        }

        @MainActor
        @Test func liveUpdateStaggersMovedAndNewRowsWhileLeavingStationaryRowsStill() {
            let previous = ["header", "safari", "slack", "spotify"]
            // "header" stays at 0, "spotify" moves up (3 -> 1), "safari" moves down (1 -> 2), "xcode" is new.
            let next = ["header", "spotify", "safari", "xcode"]
            let staggers = LauncherList.updateStaggers(from: previous, to: next)

            #expect(staggers["header"] == nil)
            #expect(staggers["spotify"] == 0)
            #expect(staggers["safari"] == 1)
            #expect(staggers["xcode"] == 2)
        }
    }
}
