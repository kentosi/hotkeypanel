import SwiftUI
import AppKit

/// Standard system colors, so the panel looks like a normal light macOS
/// app and follows the system's own semantics. All in one place so
/// retheming later is a one-file change.
enum Theme {
    static let foreground = Color(NSColor.labelColor)
    static let muted = Color(NSColor.secondaryLabelColor)
    static let accent = Color(NSColor.controlAccentColor)
    static let keyBackground = Color(NSColor.controlBackgroundColor)
    static let keyBorder = Color(NSColor.separatorColor)
    static let cornerRadius: CGFloat = 14
}

/// Wraps NSVisualEffectView to give the panel a native translucent sidebar
/// backing behind the SwiftUI content, matching the look of a Finder/Mail
/// sidebar rather than a dark HUD.
struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .sidebar
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

/// A plain NSScrollView with both scrollers turned off. SwiftUI's own
/// `.scrollIndicators(.hidden)` doesn't reliably suppress the legacy
/// always-visible NSScroller once the ScrollView is hosted inside a
/// borderless NSPanel (notably when System Settings > Appearance >
/// "Show scroll bars" is set to Always), so this drops down to AppKit
/// directly. Mouse/trackpad scrolling is unaffected - only the visible
/// scroller chrome is removed.
struct NoScrollbarScrollView<Content: View>: NSViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.drawsBackground = false

        let hosting = NSHostingView(rootView: content)
        hosting.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = hosting

        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: scrollView.contentView.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: scrollView.contentView.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: scrollView.contentView.topAnchor),
            hosting.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor),
        ])

        context.coordinator.hostingView = hosting
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        context.coordinator.hostingView?.rootView = content
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var hostingView: NSHostingView<Content>?
    }
}

struct PanelView: View {
    @ObservedObject var store: ContentStore
    @ObservedObject var state: PanelState

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VisualEffectBackground()

            NoScrollbarScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if let error = store.lastError {
                        Text(error)
                            .font(.callout)
                            .foregroundColor(.red)
                            .padding(.bottom, 8)
                    }
                    ForEach(store.blocks) { block in
                        blockView(block)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .padding(.top, 30) // leaves room for the pin button overlay
            }

            pinButton
                .padding(10)
        }
        .contextMenu {
            Button("Reload Content") { store.reload() }
            Divider()
            Button("Quit HotkeyPanel") { NSApplication.shared.terminate(nil) }
        }
        .ignoresSafeArea()
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private var pinButton: some View {
        Button {
            state.isPinned.toggle()
        } label: {
            Image(systemName: state.isPinned ? "pin.fill" : "pin")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(state.isPinned ? Theme.accent : Theme.muted)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Theme.keyBackground))
                .overlay(Circle().strokeBorder(Theme.keyBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(state.isPinned ? "Unpin (behaves like a normal window)" : "Pin on top (floats above other windows)")
    }

    @ViewBuilder
    private func blockView(_ block: ContentBlock) -> some View {
        switch block {
        case .header(let level, let text):
            Text(text)
                .font(level == 1 ? .title2.bold() : .headline.bold())
                .foregroundColor(level == 1 ? Theme.foreground : Theme.accent)
                .padding(.top, level == 1 ? 4 : 10)

        case .keyLine(let key, let description):
            HStack(alignment: .top, spacing: 8) {
                Text(key)
                    .font(.system(.callout, design: .monospaced))
                    .foregroundColor(Theme.accent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Theme.keyBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(Theme.keyBorder, lineWidth: 1)
                            )
                    )
                    .fixedSize()

                Text(description)
                    .font(.callout)
                    .foregroundColor(Theme.foreground)
                    .fixedSize(horizontal: false, vertical: true)
            }

        case .paragraph(let text):
            Text(text)
                .font(.callout)
                .foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

        case .spacer:
            Spacer().frame(height: 6)
        }
    }
}
