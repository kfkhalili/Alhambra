#!/bin/bash
# Build a distributable Alhambra .dmg (drag-to-Applications installer).
# Run ./make-macos-app.sh first to (re)build Alhambra.app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/Alhambra.app"
VERSION="1.6.6"
DMG="$ROOT/Alhambra-${VERSION}-macos-arm64.dmg"

[ -d "$APP" ] || { echo "Alhambra.app not found — run ./make-macos-app.sh first." >&2; exit 1; }

echo "==> Staging disk-image contents…"
STAGE="$(mktemp -d)/dmg"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Alhambra.app"          # ditto preserves the code signature
ln -s /Applications "$STAGE/Applications"     # drag-to-install target

# First-launch instructions (the app is ad-hoc signed, not notarized)
cat > "$STAGE/How to open Alhambra.txt" <<'TXT'
Installing Alhambra
===================

1. Drag Alhambra onto the Applications folder.

2. The FIRST time you open it, macOS may say Alhambra "cannot be opened
   because Apple cannot check it for malicious software." This is expected:
   the app is a free, un-notarized build, not malware.

   Open it one of these ways:
     - Applications -> right-click (Control-click) Alhambra -> Open -> Open.
     - If still blocked: System Settings -> Privacy & Security -> scroll down
       -> "Open Anyway" next to Alhambra, then confirm.
     - Or in Terminal:
         xattr -dr com.apple.quarantine /Applications/Alhambra.app

After the first launch, Alhambra opens normally like any other app.

Note: this build runs on Apple Silicon (arm64) Macs only.
TXT

echo "==> Building $DMG…"
rm -f "$DMG"
hdiutil create -volname "Alhambra" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

echo "==> Verifying image…"
hdiutil verify "$DMG" >/dev/null && echo "    image OK"
echo "Done → $DMG ($(du -h "$DMG" | cut -f1))"
