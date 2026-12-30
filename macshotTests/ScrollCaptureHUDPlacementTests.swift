import Cocoa
import XCTest

/// The scroll-capture HUD carries the Auto Scroll and Stop buttons. If it lands
/// under the notch or off screen, the session can't be stopped from the HUD at
/// all — which is what users reported on notched MacBooks (issue #153).
nonisolated final class ScrollCaptureHUDPlacementTests: MainActorTestCase, @unchecked Sendable {

    /// A 16" MacBook Pro: notch, menu bar, and a Dock at the bottom.
    @MainActor private let notchedScreen = NSRect(x: 0, y: 0, width: 1728, height: 1117)
    @MainActor private let notchedVisible = NSRect(x: 0, y: 76, width: 1728, height: 1004)
    @MainActor private let notchInset: CGFloat = 37

    /// An external display: no notch, menu bar only.
    @MainActor private let plainScreen = NSRect(x: 1728, y: 0, width: 2560, height: 1440)
    @MainActor private let plainVisible = NSRect(x: 1728, y: 0, width: 2560, height: 1415)

    @MainActor private let hudSize = NSSize(width: 260, height: 44)

    @MainActor private func frame(selection: NSRect, notched: Bool = true) -> NSRect {
        ScrollCaptureHUDPanel.hudFrame(
            size: hudSize,
            selectionScreenRect: selection,
            screenFrame: notched ? notchedScreen : plainScreen,
            visibleFrame: notched ? notchedVisible : plainVisible,
            topInset: notched ? notchInset : 0)
    }

    @MainActor private var notchBandBottom: CGFloat { notchedScreen.maxY - notchInset }

    // MARK: - Ordinary placement

    @MainActor func testTheHUDSitsBelowTheSelectionWhenThereIsRoom() {
        let selection = NSRect(x: 400, y: 400, width: 600, height: 300)
        let hud = frame(selection: selection)
        XCTAssertLessThan(hud.maxY, selection.minY, "expected the HUD below the selection")
        XCTAssertEqual(hud.midX, selection.midX, accuracy: 1, "and centred on it")
    }

    @MainActor func testTheHUDMovesAboveWhenThereIsNoRoomBelow() {
        let selection = NSRect(x: 400, y: 90, width: 600, height: 500)
        let hud = frame(selection: selection)
        XCTAssertGreaterThan(hud.minY, selection.minY, "expected the HUD above the selection")
    }

    // MARK: - The notch

    @MainActor func testAFullHeightSelectionKeepsTheHUDClearOfTheNotch() {
        // Scroll capture is usually a tall selection, which is exactly the case
        // that used to put the HUD under the camera housing.
        let selection = NSRect(x: 300, y: 0, width: 900, height: 1117)
        let hud = frame(selection: selection)
        XCTAssertLessThanOrEqual(hud.maxY, notchBandBottom,
                                 "the Stop button ended up under the notch")
        XCTAssertGreaterThanOrEqual(hud.minY, notchedVisible.minY,
                                    "and must not fall off the bottom either")
    }

    @MainActor func testAFullScreenSelectionStillLeavesAClickableHUD() {
        let hud = frame(selection: notchedScreen)
        XCTAssertLessThanOrEqual(hud.maxY, notchBandBottom)
        XCTAssertTrue(notchedScreen.contains(hud), "the HUD must stay on the display")
    }

    @MainActor func testTheHUDIsNeverPlacedInTheNotchBandForAnySelection() {
        // Sweep selection heights and positions; none may push it into the band.
        for y in stride(from: CGFloat(0), through: 1000, by: 125) {
            for height in stride(from: CGFloat(50), through: 1100, by: 175) {
                let selection = NSRect(x: 200, y: y, width: 800, height: height)
                let hud = frame(selection: selection)
                XCTAssertLessThanOrEqual(hud.maxY, notchBandBottom,
                                         "selection y=\(y) h=\(height) put the HUD at \(hud)")
            }
        }
    }

    // MARK: - Displays without a notch

    @MainActor func testOnAPlainDisplayTheHUDStaysUnderTheMenuBar() {
        let selection = NSRect(x: 2000, y: 0, width: 800, height: 1440)
        let hud = frame(selection: selection, notched: false)
        XCTAssertLessThanOrEqual(hud.maxY, plainVisible.maxY, "the menu bar would cover it")
    }

    @MainActor func testTheHUDStaysOnASecondDisplay() {
        let selection = NSRect(x: 1800, y: 200, width: 600, height: 400)
        let hud = frame(selection: selection, notched: false)
        XCTAssertGreaterThanOrEqual(hud.minX, plainVisible.minX,
                                    "a display with a non-zero origin must still hold the HUD")
        XCTAssertLessThanOrEqual(hud.maxX, plainVisible.maxX)
    }

    // MARK: - Edges

    @MainActor func testASelectionAtTheLeftEdgeKeepsTheHUDOnScreen() {
        let hud = frame(selection: NSRect(x: 0, y: 300, width: 120, height: 200))
        XCTAssertGreaterThanOrEqual(hud.minX, notchedVisible.minX)
        XCTAssertLessThanOrEqual(hud.maxX, notchedVisible.maxX)
    }

    @MainActor func testASelectionAtTheRightEdgeKeepsTheHUDOnScreen() {
        let hud = frame(selection: NSRect(x: 1600, y: 300, width: 128, height: 200))
        XCTAssertLessThanOrEqual(hud.maxX, notchedVisible.maxX)
    }

    @MainActor func testTheHUDKeepsItsSize() {
        let hud = frame(selection: NSRect(x: 100, y: 100, width: 400, height: 300))
        XCTAssertEqual(hud.size, hudSize)
    }

    @MainActor func testADegenerateSelectionDoesNotProduceAnOffscreenHUD() {
        for selection in [NSRect.zero,
                          NSRect(x: -500, y: -500, width: 10, height: 10),
                          NSRect(x: 5000, y: 5000, width: 10, height: 10)] {
            let hud = frame(selection: selection)
            XCTAssertGreaterThanOrEqual(hud.minX, notchedVisible.minX, "selection \(selection)")
            XCTAssertLessThanOrEqual(hud.maxX, notchedVisible.maxX, "selection \(selection)")
            XCTAssertGreaterThanOrEqual(hud.minY, notchedVisible.minY, "selection \(selection)")
            XCTAssertLessThanOrEqual(hud.maxY, notchBandBottom, "selection \(selection)")
        }
    }
}
