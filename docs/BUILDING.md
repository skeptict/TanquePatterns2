# Building TanquePatterns 2

## Requirements

| Tool | Version | Install |
|------|---------|---------|
| macOS | 14.0+ (Sonoma) | — |
| Xcode | 16.0+ | App Store |
| Swift | 6.0+ | bundled with Xcode |
| XcodeGen | latest | `brew install xcodegen` |
| xcpretty | optional | `gem install xcpretty` |

---

## Quick start

```bash
# 1. Install xcodegen and generate the Xcode project
make setup

# 2. Open in Xcode
open TanquePatterns2.xcodeproj

# 3. Press ⌘R to run
```

The Xcode project (`TanquePatterns2.xcodeproj`) is **not committed to git** — it is generated from `project.yml` by XcodeGen. If you edit `project.yml`, regenerate with:

```bash
make generate
# or: xcodegen generate
```

---

## SPM builds (no Xcode needed)

For quick development iteration you can build and test via Swift Package Manager directly:

```bash
swift build        # or: make swift-build
swift test         # or: make swift-test
```

Note: SPM produces a Mach-O binary, not an `.app` bundle. Use XcodeGen + Xcode for app bundle builds.

---

## Release build (universal binary)

The release pipeline produces a universal `.app` (arm64 + x86_64) signed with your Developer ID certificate and packaged for notarization.

```bash
make build
```

This runs `scripts/build-release.sh` which:
1. Archives via `xcodebuild archive -configuration Release`
2. Exports with `method: developer-id` using Team ID `AKR62MZF3K`
3. Verifies the universal binary with `lipo -info`
4. Zips the `.app` into `build/TanquePatterns2-<version>.zip`

---

## Notarization

Before you can distribute, Apple requires the app to be notarized. This is a one-time setup and then a single command per release.

### One-time: store credentials in Keychain

Generate an **app-specific password** at [appleid.apple.com](https://appleid.apple.com) → Sign-In and Security → App-Specific Passwords, then run:

```bash
xcrun notarytool store-credentials "TanquePatterns2-notarytool" \
  --apple-id "your@apple.id" \
  --team-id "AKR62MZF3K" \
  --password "xxxx-xxxx-xxxx-xxxx"
```

This stores credentials securely in your macOS Keychain so you never need to enter them again.

### Per-release: submit, wait, staple

```bash
make notarize
# or run the full pipeline:
make release   # build + notarize in one step
```

This runs `scripts/notarize.sh` which:
1. Submits the zip to Apple's notary service
2. Waits for Apple's response (typically 2–5 minutes)
3. On success, staples the notarization ticket to the `.app`
4. Re-zips the stapled app as `TanquePatterns2-<version>-notarized.zip`

The final zip is Gatekeeper-approved and ready to distribute on any Mac running macOS 14+.

---

## Code signing details

| Setting | Value |
|---------|-------|
| Bundle ID | `org.tanque.TanquePatterns2` |
| Team ID | `AKR62MZF3K` |
| Certificate (Release) | Developer ID Application |
| Certificate (Debug) | Ad-hoc (`-`) |
| Hardened Runtime | Enabled (required for notarization) |
| App Sandbox | Disabled (Developer ID distribution) |
| Architectures | `arm64 x86_64` (universal) |
| Min macOS | 14.0 (Sonoma) |

---

## Project structure

```
TanquePatterns2/
├── project.yml                     ← XcodeGen spec (source of truth for xcodeproj)
├── Package.swift                   ← SPM manifest (for command-line builds + CI)
├── Makefile                        ← Convenience targets
├── Sources/
│   ├── GeometryKernel/             ← Pure math (points, lines, intersections)
│   ├── ConstructionKit/            ← Step-based construction engine + pattern library
│   ├── RenderingKit/               ← SwiftUI canvas, theme, SVG export
│   ├── TanquePatternsStudio/       ← MVVM studio UI + session persistence
│   │   ├── App/
│   │   ├── Services/
│   │   └── Studio/
│   └── TanquePatterns2/            ← @main entry point + Info.plist
├── Resources/                      ← App icon, assets (add AppIcon.xcassets here)
├── Tests/                          ← Unit tests per module
├── scripts/
│   ├── build-release.sh            ← Archive + export universal .app
│   └── notarize.sh                 ← Submit to notary + staple
└── docs/
    ├── ARCHITECTURE.md
    └── BUILDING.md                 ← This file
```

---

## Bumping the version

Edit `Sources/TanquePatterns2/Info.plist`:

```xml
<key>CFBundleShortVersionString</key>
<string>0.2.0</string>          <!-- Marketing version, e.g. 0.2.0 -->
<key>CFBundleVersion</key>
<string>2</string>              <!-- Build number, increment each release -->
```

The build script reads these values automatically to name the output zip.
