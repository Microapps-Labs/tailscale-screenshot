SHELL := /bin/bash

TARGET      ?= aarch64-unknown-linux-musl
SERVICE     := tailscale-screenshot
RELEASE_BIN := server/target/$(TARGET)/release/$(SERVICE)
RELEASE_DIR := server/target/aquifer-release
EXT_DIR     := extension

export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER ?= rust-lld

.PHONY: all build release dev clean help \
        ext-build ext-build-chrome ext-build-firefox \
        ext-unpacked ext-unpacked-chrome ext-unpacked-firefox \
        ext-watch ext-watch-xpi \
        ext-package ext-package-chrome ext-package-firefox ext-clean

all: build

help:
	@echo "Server targets:"
	@echo "  build      — build release binary ($(TARGET))"
	@echo "  dev        — cargo run for local testing (host target)"
	@echo "  release    — stage the release binary for Aquifer"
	@echo "  clean      — cargo clean"
	@echo ""
	@echo "Extension targets:"
	@echo "  ext-build          — unpacked dirs + packages: .xpi (firefox) and .zip (chrome)"
	@echo "  ext-build-firefox  — unpacked firefox + $(EXT_DIR)/dist/tailscale-screenshot.xpi"
	@echo "  ext-build-chrome   — unpacked chrome + $(EXT_DIR)/dist/tailscale-screenshot-chrome.zip"
	@echo "  ext-unpacked       — only the unpacked dirs (fast; skips web-ext packaging)"
	@echo "  ext-watch          — run in Firefox Developer Edition, live-reload on save"
	@echo "  ext-watch-xpi      — rebuild the .xpi on every source change"
	@echo "  ext-package*       — aliases for ext-build* (packaging is the same step)"
	@echo "  ext-clean          — remove generated extension build/ and dist/"

build:
	@rustup target add $(TARGET) >/dev/null
	cd server && cargo build --release --target $(TARGET)
	@ls -lh $(RELEASE_BIN)

dev:
	cd server && cargo run

release: build
	mkdir -p $(RELEASE_DIR)
	install -m 755 $(RELEASE_BIN) $(RELEASE_DIR)/$(SERVICE)

clean:
	cd server && cargo clean

# ---- Extension (cross-browser) -------------------------------------------
# A "build" produces both the unpacked dir (build/<browser>/, for load-unpacked
# and web-ext) and the installable package (dist/*.xpi, *-chrome.zip). The
# package.sh step assembles the unpacked dir first, so both fall out together.

ext-build: ext-build-chrome ext-build-firefox

ext-build-chrome:
	$(EXT_DIR)/scripts/package.sh chrome

ext-build-firefox:
	$(EXT_DIR)/scripts/package.sh firefox

# Assemble only the unpacked dirs, skipping the (slower) web-ext packaging.
ext-unpacked: ext-unpacked-chrome ext-unpacked-firefox

ext-unpacked-chrome:
	$(EXT_DIR)/scripts/build.sh chrome

ext-unpacked-firefox:
	$(EXT_DIR)/scripts/build.sh firefox

# Launch in Firefox Developer Edition with automatic reload on source changes.
# Override the binary with FIREFOX_BIN=... if it lives elsewhere.
ext-watch:
	$(EXT_DIR)/scripts/dev-firefox.sh

# Regenerate the installable .xpi automatically whenever a source file changes.
ext-watch-xpi:
	node $(EXT_DIR)/scripts/watch-xpi.js

# Aliases for ext-build (packaging is the same step).
ext-package: ext-build
ext-package-firefox: ext-build-firefox
ext-package-chrome: ext-build-chrome

ext-clean:
	rm -rf $(EXT_DIR)/build $(EXT_DIR)/dist $(EXT_DIR)/src/manifest.json $(EXT_DIR)/web-ext-artifacts
