APP_NAME := HotkeyPanel
BUILD_DIR := .build/release
APP_BUNDLE := $(APP_NAME).app

.PHONY: build app run clean

build:
	swift build -c release

# Wraps the release binary into a proper .app bundle (Dock-less menu bar
# utility, per Info.plist's LSUIElement) with a bundled fallback copy of
# content.md for machines without the dotfiles repo checked out.
app: build
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources
	cp $(BUILD_DIR)/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	cp Info.plist $(APP_BUNDLE)/Contents/Info.plist
	cp content.md $(APP_BUNDLE)/Contents/Resources/content.md
	@echo "Built $(APP_BUNDLE)"

run:
	swift run

clean:
	rm -rf .build $(APP_BUNDLE)
