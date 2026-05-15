#!/usr/bin/env bash
# notarize.sh — Submit TanquePatterns 2 to Apple Notary Service,
# wait for approval, and staple the ticket to the app.
#
# Usage:
#   ./scripts/notarize.sh [path/to/TanquePatterns2-x.x.x.zip]
#
# If no zip path is given, the script finds the most recent one in build/.
#
# Prerequisites:
#   - Apple ID with app-specific password stored in Keychain:
#       xcrun notarytool store-credentials "TanquePatterns2-notarytool" \
#         --apple-id "your@apple.id" \
#         --team-id "AKR62MZF3K" \
#         --password "xxxx-xxxx-xxxx-xxxx"   # app-specific password
#   - build-release.sh already run successfully

set -euo pipefail

TEAM_ID="AKR62MZF3K"
KEYCHAIN_PROFILE="TanquePatterns2-notarytool"
BUILD_DIR="$(pwd)/build"
EXPORT_PATH="$BUILD_DIR/export"
# Auto-detect the .app bundle (PRODUCT_NAME may differ from scheme name)
APP_PATH=$(find "$EXPORT_PATH" -maxdepth 1 -name "*.app" -print -quit 2>/dev/null || true)

# ── Find the zip ──────────────────────────────────────────────────────────
if [ $# -ge 1 ]; then
  ZIP_PATH="$1"
else
  ZIP_PATH=$(ls -t "$BUILD_DIR"/TanquePatterns2-*.zip 2>/dev/null | head -1)
  if [ -z "$ZIP_PATH" ]; then
    echo "✗ No zip found in $BUILD_DIR — run ./scripts/build-release.sh first"
    exit 1
  fi
fi

if [ -z "$APP_PATH" ]; then
  echo "✗ No .app bundle found in $EXPORT_PATH — run ./scripts/build-release.sh first"
  exit 1
fi

echo "▶ TanquePatterns 2 — Notarization"
echo "  App    : $APP_PATH"
echo "  Zip    : $ZIP_PATH"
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

# ── Submit ────────────────────────────────────────────────────────────────
echo "▶ Submitting to Apple Notary Service…"
SUBMISSION_OUTPUT=$(xcrun notarytool submit "$ZIP_PATH" \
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
  # Extract submission ID for log retrieval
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
echo "▶ Stapling notarization ticket to app…"
xcrun stapler staple "$APP_PATH"

echo "▶ Verifying staple…"
xcrun stapler validate "$APP_PATH"

# ── Re-zip for distribution ───────────────────────────────────────────────
echo "▶ Packaging stapled app for distribution…"
FINAL_ZIP="${ZIP_PATH%.zip}-notarized.zip"
ditto -c -k --keepParent "$APP_PATH" "$FINAL_ZIP"

echo ""
echo "✓ Notarization complete"
echo "  Stapled app : $APP_PATH"
echo "  Final zip   : $FINAL_ZIP"
echo ""
echo "  This zip is ready to distribute — Gatekeeper will accept it on any Mac."
