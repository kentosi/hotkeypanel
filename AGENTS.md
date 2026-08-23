# AGENTS.md

Guidance for AI coding agents working in this repository.

## What this is

A native macOS menu-bar-less utility panel (SwiftUI + AppKit) that docks to
the right edge of the screen and renders a Markdown-ish reference sheet
(`content.md`, Herdr hotkeys by default) that live-reloads when the file
changes on disk.

## Commands

```sh
swift run              # run in development
swift build -c release # release build only
make app                # release build + wrap into HotkeyPanel.app
make clean              # remove .build/ and HotkeyPanel.app/
```

There is no test target and no linter configured in this package.

## Architecture

Five files under `Sources/HotkeyPanel/`, each with a single responsibility:

- `main.swift` - app entry point. `resolveContentURL()` decides which
  `content.md` to read: it prefers `~/code/hotkeypanel/content.md` (the live
  checkout, so edits here always take effect) and falls back to the copy
  bundled into the `.app`'s `Resources/` (written by `make app`) for
  machines without this repo checked out. Sets `.accessory` activation
  policy (no Dock icon, no app menu bar).
- `ContentStore.swift` - owns the file-watching and parsing. Watches
  `content.md` via a `DispatchSource` on the raw fd (`O_EVTONLY`), handling
  both in-place writes and atomic saves (temp file + rename, what most
  editors including nvim do) by reopening and re-arming the watcher after a
  delete/rename event. Reloads are debounced 150ms. `parse(_:)` turns the
  raw text into `[ContentBlock]` (header/keyLine/paragraph/spacer) per the
  convention documented in README.md.
- `PanelState.swift` - one `@Published var isPinned` shared between the
  SwiftUI pin button and the AppKit window level, so either side can change
  it and both stay in sync.
- `PanelWindow.swift` - an `NSPanel` subclass: borderless, non-activating,
  floats or behaves as a normal window depending on `PanelState.isPinned`,
  docks itself to the right screen edge by default, and persists a
  dragged/resized frame via `setFrameAutosaveName`. Appearance is forced to
  `.aqua` (always light), independent of system dark mode.
- `PanelView.swift` - the SwiftUI content: a `NSVisualEffectView` sidebar
  background, a scrollable list of blocks, a pin toggle button, and a
  right-click context menu (Reload Content / Quit). Scrolling goes through
  `NoScrollbarScrollView`, a small `NSViewRepresentable` wrapping a plain
  `NSScrollView` with both scrollers off - SwiftUI's own
  `.scrollIndicators(.hidden)` doesn't reliably suppress the legacy
  always-visible `NSScroller` inside a borderless `NSPanel`. The whole view
  is clipped to a rounded rect (`Theme.cornerRadius`). `Theme` centralizes
  the system colors and corner radius used throughout.

Data flow: `main.swift` builds one `ContentStore` and one `PanelState` and
hands both into `PanelWindow` -> `PanelView`. `ContentStore` is the only
source of truth for content; `PanelState` is the only source of truth for
pin state. Neither owns UI directly - AppKit (`PanelWindow`) and SwiftUI
(`PanelView`) each observe and react independently.

## Content file convention (`content.md`)

```
# Title              -> big section header
## Section           -> section header
`key combo` - text   -> a monospace key badge + description
-- anything           -> comment, skipped entirely (not rendered)
blank line           -> small spacer
anything else        -> plain wrapped paragraph text
```

Deliberately simple - not a real Markdown parser (see `ContentStore.parse`).

## Known inconsistency

The README's "Menu bar controls" section describes a menu bar icon, but
the app currently has none (`main.swift` sets `.accessory` policy and the
comment in that file is explicit: "No menu bar icon on purpose"). Pin/
Reload/Quit actually live in the panel itself (pin button top-right,
right-click context menu). Worth reconciling if you touch either file.
