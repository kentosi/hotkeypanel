import AppKit
import SwiftUI
import Combine

/// A borderless, non-activating panel that hosts the SwiftUI content and can
/// toggle between floating-above-everything and a normal window. The pin
/// toggle lives in the SwiftUI content itself (PanelState is the shared
/// source of truth); this class just applies it to the actual window.
final class PanelWindow: NSPanel {
    private static let autosaveName = "HotkeyPanelWindow"
    private static let defaultWidth: CGFloat = 340
    private static let screenMargin: CGFloat = 12

    private var cancellables = Set<AnyCancellable>()

    init(store: ContentStore, state: PanelState) {
        let defaultFrame = Self.defaultFrame()

        super.init(
            contentRect: defaultFrame,
            styleMask: [.nonactivatingPanel, .borderless, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .normal
        collectionBehavior = [.fullScreenAuxiliary]
        // Always light/"daytime" colors, regardless of system appearance.
        appearance = NSAppearance(named: .aqua)

        contentView = NSHostingView(rootView: PanelView(store: store, state: state))

        // Restores a previously dragged/resized frame if one was saved;
        // falls back to the docked-right default computed above otherwise.
        setFrameUsingName(Self.autosaveName)
        setFrameAutosaveName(Self.autosaveName)

        state.$isPinned
            .sink { [weak self] pinned in self?.applyPinned(pinned) }
            .store(in: &cancellables)
    }

    /// Docks a tall, narrow rect against the right edge of the main screen.
    private static func defaultFrame() -> NSRect {
        guard let screen = NSScreen.main else {
            return NSRect(x: 0, y: 0, width: defaultWidth, height: 700)
        }
        let visible = screen.visibleFrame
        let height = visible.height - screenMargin * 2
        let x = visible.maxX - defaultWidth - screenMargin
        let y = visible.minY + screenMargin
        return NSRect(x: x, y: y, width: defaultWidth, height: height)
    }

    private func applyPinned(_ pinned: Bool) {
        level = pinned ? .floating : .normal
        collectionBehavior = pinned
            ? [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
            : [.fullScreenAuxiliary]
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
