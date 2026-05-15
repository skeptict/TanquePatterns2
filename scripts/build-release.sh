#!/usr/bin/env bash
# build-release.sh — Archive, export, and package TanquePatterns 2
# for Developer ID distribution (universal binary, notarization-ready).
#
# Usage:
#   ./scripts/build-release.sh
#
# Prerequisites:
#   - Xcode 16+ installed
#   - TanquePatterns2.xcodeproj generated (run: xcodegen generate)
#   - Developer ID Application certificate installed in Keychain
#   - DEVELOPMENT_TEAM and CODE_SIGN_IDENTITY set in project.yml (already done)
#
# Output:
#   build/TanquePatterns2-<version>.zip   — ready for notarization + distribution

set -euo pipefail

# Use xcpretty if available, otherwise plain cat
if command -v xcpretty &>/dev/null; then
  XCPRETTY="xcpretty"
else
  XCPRETTY="cat"
fi

# ── Config ──────────────────────────────────────────────────────────────
SCHEME="TanquePatterns2"
PROJECT="TanquePatterns2.xcodeproj"
BUNDLE_ID="org.tanque.TanquePatterns2"
TEAM_ID="AKR62MZF3K"

# Read version from Info.plist
VERSION=$(defaults read "$(pwd)/Sources/TanquePatterns2/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "0.1.0")
BUILD=$(defaults read "$(pwd)/Sources/TanquePatterns2/Info.plist" CFBundleVersion 2>/dev/null || echo "1")

BUILD_DIR="$(pwd)/build"
ARCHIVE_PATH="$BUILD_DIR/$SCHEME.xcarchive"
EXPORT_PATH="$BUILD_DIR/export"
# Auto-detect the .app name (PRODUCT_NAME may differ from SCHEME, e.g. "TanquePatterns 2.app")
APP_PATH=""  # resolved after export
ZIP_PATH="$BUILD_DIR/TanquePatterns2-$VERSION.zip"

echo "▶ TanquePatterns 2 — Release Build"
echo "  Version : $VERSION ($BUILD)"
echo "  Scheme  : $SCHEME"
echo "  Output  : $BUILD_DIR"
echo ""

# ── Clean ────────────────────────────────────────────────────────────────
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# ── Archive ──────────────────────────────────────────────────────────────
echo "▶ Archiving…"
xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath "$ARCHIVE_PATH" \
  -destination "generic/platform=macOS" \
  ONLY_ACTIVE_ARCH=NO \
  ARCHS="arm64 x86_64" \
  | $XCPRETTY || true

echo "  Archive: $ARCHIVE_PATH"

# ── Export (Developer ID) ────────────────────────────────────────────────
echo "▶ Exporting with Developer ID…"

EXPORT_OPTIONS_PLIST="$BUILD_DIR/ExportOptions.plist"
cat > "$EXPORT_OPTIONS_PLIST" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>$TEAM_ID</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>stripSwiftSymbols</key>
    <true/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "$EXPORT_OPTIONS_PLIST" \
  | $XCPRETTY || true

# ── Resolve actual .app path (product name may contain spaces) ────────────
APP_PATH=$(find "$EXPORT_PATH" -maxdepth 1 -name "*.app" -print -quit)
if [ -z "$APP_PATH" ]; then
  echo "ERROR: No .app bundle found in $EXPORT_PATH"
  ls -la "$EXPORT_PATH"
  exit 1
fi
echo "  App bundle: $APP_PATH"

# ── Verify universal binary ───────────────────────────────────────────────
echo "▶ Verifying universal binary…"
# Executable name inside the bundle matches the bundle name (minus .app)
APP_NAME=$(basename "$APP_PATH" .app)
EXEC_PATH="$APP_PATH/Contents/MacOS/$APP_NAME"
if [ -f "$EXEC_PATH" ]; then
  lipo -info "$EXEC_PATH"
  file "$EXEC_PATH"
else
  echo "  WARNING: Executable not found at $EXEC_PATH — check export path"
fi

# ── Verify code signature ─────────────────────────────────────────────────
echo "▶ Verifying code signature…"
codesign --verify --deep --strict --verbose=2 "$APP_PATH" || true
spctl --assess --type exec "$APP_PATH" || echo "  (spctl will show 'accepted' after notarization)"

# ── Zip for notarization ──────────────────────────────────────────────────
echo "▶ Creating zip for notarization…"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

echo ""
echo "✓ Build complete"
echo "  App    : $APP_PATH"
echo "  Zip    : $ZIP_PATH"
echo ""
echo "  Next step: run ./scripts/notarize.sh to submit to Apple notary service"
