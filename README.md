# HotkeyPanel

A small native macOS panel that docks to the right edge of your screen and
shows a reference sheet (Herdr hotkeys by default) rendered from a plain
text file. Rounded corners, translucent sidebar background, no scrollbar
chrome. No Dock icon, no menu bar icon - it's just the panel.

![HotkeyPanel docked to the right edge of the screen](docs/screenshot.png)

## Editing the content

Edit `content.md` in this directory - the running app watches it and
re-renders within about a second of saving, from any editor.

Convention:

```
# Title              -> big section header
## Section           -> section header
`key combo` - text   -> a monospace key badge + description
-- anything           -> comment, skipped entirely (not rendered)
blank line           -> small spacer
anything else        -> plain wrapped paragraph text
```

It's plain enough to also read fine with `glow` or on GitHub.

## Running during development

```sh
swift run
```

## Panel controls

All controls live on the panel itself - there's no menu bar icon:

- **Pin button** (top-right corner) - toggles between floating above every
  other window/Space and behaving like a normal window you park on one
  Space.
- **Right-click** anywhere on the panel for a context menu:
  - **Reload Content** - forces a re-read of `content.md` (normally
    automatic).
  - **Quit HotkeyPanel**

## Installing as a real app

```sh
make app
```

This builds a release binary and wraps it into `HotkeyPanel.app`. Then:

1. Drag `HotkeyPanel.app` to `/Applications`.
2. System Settings -> General -> Login Items -> add it to "Open at Login"
   if you want it to launch automatically.

The installed app still reads `content.md` from this checkout
(`~/code/hotkeypanel/content.md`) first, so editing it here keeps updating
the panel even after installing. A copy is bundled into the app's Resources
only as a fallback for machines without this repo checked out.
