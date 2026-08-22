import Foundation
import Combine

/// One renderable unit of the reference sheet.
enum ContentBlock: Identifiable {
    case header(level: Int, text: String)
    case keyLine(key: String, description: String)
    case paragraph(text: String)
    case spacer

    var id: String {
        switch self {
        case .header(let level, let text): return "h\(level)-\(text)"
        case .keyLine(let key, let description): return "k-\(key)-\(description)"
        case .paragraph(let text): return "p-\(text)"
        case .spacer: return UUID().uuidString
        }
    }
}

/// Loads the reference Markdown file, parses it into blocks, and watches it
/// for changes so the panel updates live when the file is edited elsewhere.
final class ContentStore: ObservableObject {
    @Published private(set) var blocks: [ContentBlock] = []
    @Published private(set) var lastError: String?

    private let fileURL: URL
    private var fileSource: DispatchSourceFileSystemObject?
    private var watchedFD: Int32 = -1
    private var reloadWorkItem: DispatchWorkItem?

    init(fileURL: URL) {
        self.fileURL = fileURL
        reload()
        armWatcher()
    }

    deinit {
        fileSource?.cancel()
    }

    func reload() {
        do {
            let raw = try String(contentsOf: fileURL, encoding: .utf8)
            blocks = Self.parse(raw)
            lastError = nil
        } catch {
            lastError = "Couldn't read \(fileURL.lastPathComponent): \(error.localizedDescription)"
        }
    }

    /// Watches the file itself, covering both common save patterns:
    /// - in-place writes (truncate + write to the same inode) fire `.write`
    ///   directly on the watched descriptor.
    /// - atomic saves (write a temp file, then rename it over the original -
    ///   what nvim and most editors do by default) drop the original inode's
    ///   link, which fires `.delete`/`.rename` on the watched descriptor; we
    ///   reopen the path fresh and re-arm so the new inode is watched too.
    private func armWatcher() {
        // Cancelling schedules the previous source's cancel handler (below)
        // to close its own fd asynchronously - don't close it here too, or
        // a reused fd number from the new open() below could get closed out
        // from under the new watcher.
        fileSource?.cancel()
        fileSource = nil

        let fd = open(fileURL.path, O_EVTONLY)
        guard fd >= 0 else { return }
        watchedFD = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .extend, .delete, .rename, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            guard let self else { return }
            self.scheduleDebouncedReload()
            let flags = source.data
            if flags.contains(.delete) || flags.contains(.rename) {
                // The path now points at a different (or no) inode - reopen
                // it so future saves are still observed.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                    self?.armWatcher()
                }
            }
        }
        source.setCancelHandler {
            close(fd)
        }
        source.resume()
        fileSource = source
    }

    private func scheduleDebouncedReload() {
        reloadWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.reload() }
        reloadWorkItem = item
        // Small debounce so a burst of write events (common with atomic saves)
        // collapses into a single reload once the file has settled.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: item)
    }

    // MARK: - Parsing

    /// Convention:
    ///   "# Title"                    -> level-1 header
    ///   "## Section"                 -> level-2 header
    ///   "`key combo` - description"  -> a key badge + description line
    ///   "-- anything"                -> comment; skipped entirely
    ///   blank line                   -> small vertical spacer
    ///   anything else                -> wrapped paragraph text
    static func parse(_ raw: String) -> [ContentBlock] {
        var result: [ContentBlock] = []
        var previousWasBlank = false

        for rawLine in raw.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(rawLine)
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("--") {
                // Comment line - drop it entirely, and don't let it affect
                // blank-line collapsing around it.
                continue
            }

            if trimmed.isEmpty {
                if !previousWasBlank {
                    result.append(.spacer)
                }
                previousWasBlank = true
                continue
            }
            previousWasBlank = false

            if trimmed.hasPrefix("## ") {
                result.append(.header(level: 2, text: String(trimmed.dropFirst(3))))
            } else if trimmed.hasPrefix("# ") {
                result.append(.header(level: 1, text: String(trimmed.dropFirst(2))))
            } else if let (key, description) = parseKeyLine(trimmed) {
                result.append(.keyLine(key: key, description: description))
            } else {
                result.append(.paragraph(text: trimmed))
            }
        }

        return result
    }

    /// Parses a "`key combo` - description" line. The separator after the
    /// closing backtick may be "-", "- ", or just whitespace.
    private static func parseKeyLine(_ line: String) -> (key: String, description: String)? {
        guard line.hasPrefix("`") else { return nil }
        let afterOpen = line.dropFirst()
        guard let closeIndex = afterOpen.firstIndex(of: "`") else { return nil }

        let key = String(afterOpen[afterOpen.startIndex..<closeIndex])
        var remainder = afterOpen[afterOpen.index(after: closeIndex)...]
        remainder = remainder.drop(while: { $0 == " " })
        if remainder.hasPrefix("-") {
            remainder = remainder.dropFirst()
        }
        let description = remainder.trimmingCharacters(in: .whitespaces)
        return (key, description)
    }
}
