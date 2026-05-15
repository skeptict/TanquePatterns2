# Makefile — TanquePatterns 2
# Convenience targets for common developer tasks.
#
# Quick start:
#   make setup    — install xcodegen, generate xcodeproj
#   make build    — archive + export universal .app
#   make notarize — submit to Apple notary + staple

.PHONY: all setup generate build test notarize clean help

# ── Setup ──────────────────────────────────────────────────────────────────
setup:
	@echo "▶ Installing xcodegen..."
	@brew install xcodegen || brew upgrade xcodegen
	@$(MAKE) generate

generate:
	@echo "▶ Generating TanquePatterns2.xcodeproj from project.yml..."
	@xcodegen generate
	@echo "✓ TanquePatterns2.xcodeproj created — open in Xcode or run 'make build'"

# ── Build (SPM, for quick dev verification) ────────────────────────────────
swift-build:
	@echo "▶ Swift Package build..."
	@swift build

swift-test:
	@echo "▶ Swift Package tests..."
	@swift test

# ── Xcode build + test ────────────────────────────────────────────────────
test:
	@echo "▶ Running tests via xcodebuild..."
	@xcodebuild test \
	  -project TanquePatterns2.xcodeproj \
	  -scheme TanquePatterns2 \
	  -configuration Debug \
	  -destination "platform=macOS" \
	  | xcpretty

# ── Release ────────────────────────────────────────────────────────────────
build:
	@chmod +x scripts/build-release.sh
	@./scripts/build-release.sh

notarize:
	@chmod +x scripts/notarize.sh
	@./scripts/notarize.sh

# Full pipeline: build then notarize
release: build notarize

# ── Clean ──────────────────────────────────────────────────────────────────
clean:
	@rm -rf build/ .build/ DerivedData/
	@echo "✓ Cleaned"

# ── Help ───────────────────────────────────────────────────────────────────
help:
	@echo ""
	@echo "TanquePatterns 2 — Makefile targets"
	@echo ""
	@echo "  make setup        Install xcodegen and generate xcodeproj"
	@echo "  make generate     Regenerate xcodeproj from project.yml"
	@echo "  make swift-build  Quick SPM build (no Xcode needed)"
	@echo "  make swift-test   Run tests via SPM"
	@echo "  make test         Run tests via xcodebuild"
	@echo "  make build        Archive + export universal .app (Release)"
	@echo "  make notarize     Submit to Apple notary service + staple"
	@echo "  make release      build + notarize in one step"
	@echo "  make clean        Remove build artifacts"
	@echo ""
