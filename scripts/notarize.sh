#!/usr/bin/env bash
# notarize.sh — Package TanquePatterns 2 as a DMG, submit to Apple Notary
# Service, wait for approval, and staple the ticket to the DMG.
#
# Usage:
#   ./scripts/notarize.sh
#
# Prerequisites:
#   - make build run successfully (produces build/export/*.app)
#   - Notarytool credentials stored in Keychain:
#       xcrun notarytool store-credentials "TanquePatterns2-notarytool" \
#         --apple-id "your@apple.id" \
#         --team-id "AKR62MZF3K" \
#         --password "xxxx-xxxx-xxxx-xxxx"   # app-specific password
#
# Output:
#   build/TanquePatterns2-<version>.dmg   — notarized, ready to distribute

set -euo pipefail

TEAM_ID="AKR62MZF3K"
KEYCHAIN_PROFILE="TanquePatterns2-notarytool"
BUILD_DIR="$(pwd)/build"
EXPORT_PATH="$BUILD_DIR/export"

# ── Find the exported app ─────────────────────────────────────────────────
APP_PATH=$(find "$EXPORT_PATH" -maxdepth 1 -name "*.app" -print -quit 2>/dev/null || true)
if [ -z "$APP_PATH" ]; then
  echo "✗ No .app bundle found in $EXPORT_PATH — run make build first"
  exit 1
fi

VERSION=$(defaults read "$(pwd)/Sources/TanquePatterns2/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "0.1.0")
APP_NAME=$(basename "$APP_PATH" .app)
DMG_PATH="$BUILD_DIR/TanquePatterns2-$VERSION.dmg"

echo "▶ TanquePatterns 2 — Notarization"
echo "  App    : $APP_PATH"
echo "  DMG    : $DMG_PATH"
echo "  Team   : $TEAM_ID"
echo "  Profile: $KEYCHAIN_PROFILE"
echo ""

# ── Check Keychain profile exists ─────────────────────────────────────────
if ! xcrun notarytool history \
  --keychain-profile "$KEYCHAIN_PROFILE" \
  --team-id "$TEAM_ID" &>/dev/null; then
  echo "✗ Keychain profile '$KEYCHAIN_PROFILE' not found."
  echo ""
  echo "  Store your credentials first:"
  echo "    xcrun notarytool store-credentials \"$KEYCHAIN_PROFILE\" \\"
  echo "      --apple-id \"your@apple.id\" \\"
  echo "      --team-id \"$TEAM_ID\" \\"
  echo "      --password \"xxxx-xxxx-xxxx-xxxx\""
  echo ""
  echo "  (Use an app-specific password from appleid.apple.com)"
  exit 1
fi

# ── Create DMG ────────────────────────────────────────────────────────────
# Submitting the DMG (not a zip) avoids CDHash mismatches that cause
# Error 73 when stapling. notarytool scans the app inside the DMG directly.
echo "▶ Creating DMG…"
STAGING_DIR=$(mktemp -d)
trap 'rm -rf "$STAGING_DIR"' EXIT

ditto "$APP_PATH" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "  Created: $DMG_PATH"

# ── Submit DMG ────────────────────────────────────────────────────────────
echo "▶ Submitting DMG to Apple Notary Service…"
SUBMISSION_OUTPUT=$(xcrun notarytool submit "$DMG_PATH" \
  --keychain-profile "$KEYCHAIN_PROFILE" \
  --team-id "$TEAM_ID" \
  --wait \
  --timeout 30m \
  2>&1)

echo "$SUBMISSION_OUTPUT"

# ── Check result ──────────────────────────────────────────────────────────
if echo "$SUBMISSION_OUTPUT" | grep -q "status: Accepted"; then
  echo ""
  echo "✓ Notarization accepted"
else
  SUBMISSION_ID=$(echo "$SUBMISSION_OUTPUT" | grep -oE 'id: [a-f0-9-]+' | head -1 | awk '{print $2}')
  if [ -n "$SUBMISSION_ID" ]; then
    echo ""
    echo "▶ Fetching notarization log for submission $SUBMISSION_ID…"
    xcrun notarytool log "$SUBMISSION_ID" \
      --keychain-profile "$KEYCHAIN_PROFILE" \
      --team-id "$TEAM_ID" \
      "$BUILD_DIR/notarization-log.json" || true
    echo "  Log saved to $BUILD_DIR/notarization-log.json"
  fi
  echo "✗ Notarization did not succeed — see log above"
  exit 1
fi

# ── Staple ────────────────────────────────────────────────────────────────
echo "▶ Stapling notarization ticket to DMG…"
xcrun stapler staple "$DMG_PATH"

echo "▶ Verifying staple…"
xcrun stapler validate "$DMG_PATH"

echo ""
echo "✓ Notarization complete"
echo "  DMG: $DMG_PATH"
echo ""
echo "  Upload this DMG to GitHub Releases."
echo "  Users mount it, drag the app to Applications — Gatekeeper will accept it."
