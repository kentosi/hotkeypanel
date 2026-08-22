import Combine

/// Shared UI state for the panel, so the pin toggle button (SwiftUI) and the
/// window level (AppKit) stay in sync regardless of which side changes it.
final class PanelState: ObservableObject {
    @Published var isPinned = false
}
