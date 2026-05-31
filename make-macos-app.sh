#!/bin/bash
# Build a self-contained, double-clickable Alhambra.app for macOS.
# Re-run after rebuilding the source to refresh the bundle.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
QT="$(brew --prefix qt@5)"
BUILD="$ROOT/build"
APP="$ROOT/Alhambra.app"
BIN="$BUILD/Alhambra/Alhambra"

echo "==> Building Alhambra (app target only)…"
cmake --build "$BUILD" --target Alhambra -j >/dev/null

echo "==> Assembling $APP…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Best-effort icon from the Windows .ico (build a proper .icns via iconutil)
ICON_KEY=""
ICONSET="$(mktemp -d)/Alhambra.iconset"
mkdir -p "$ICONSET"
if sips -s format png "$ROOT/Alhambra/resources/Icon.ico" --out "$ICONSET/base.png" >/dev/null 2>&1; then
   for entry in 16x16:16 16x16@2x:32 32x32:32 32x32@2x:64 128x128:128 128x128@2x:256 256x256:256 256x256@2x:512 512x512:512 512x512@2x:1024; do
      sips -z "${entry##*:}" "${entry##*:}" "$ICONSET/base.png" --out "$ICONSET/icon_${entry%%:*}.png" >/dev/null 2>&1 || true
   done
   rm -f "$ICONSET/base.png"
   if iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Alhambra.icns" >/dev/null 2>&1; then
      ICON_KEY='   <key>CFBundleIconFile</key><string>Alhambra</string>'
   fi
fi

cp "$BIN" "$APP/Contents/MacOS/Alhambra"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
   <key>CFBundleName</key><string>Alhambra</string>
   <key>CFBundleDisplayName</key><string>Alhambra</string>
   <key>CFBundleExecutable</key><string>Alhambra</string>
   <key>CFBundleIdentifier</key><string>com.pierrebai.alhambra</string>
   <key>CFBundleVersion</key><string>1.6.6</string>
   <key>CFBundleShortVersionString</key><string>1.6.6</string>
   <key>CFBundlePackageType</key><string>APPL</string>
   <key>NSHighResolutionCapable</key><true/>
   <key>LSMinimumSystemVersion</key><string>11.0</string>
$ICON_KEY
</dict>
</plist>
PLIST

# Bundle the built-in tiling/mosaic library (the app loads ./tilings and ./mosaics)
cp -R "$BUILD/Alhambra/tilings" "$APP/Contents/Resources/tilings"
cp -R "$BUILD/Alhambra/mosaics" "$APP/Contents/Resources/mosaics"

echo "==> Bundling Qt frameworks (macdeployqt)…"
"$QT/bin/macdeployqt" "$APP" >/dev/null

echo "==> Ad-hoc code-signing (required on Apple Silicon)…"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1

echo "==> Verifying signature…"
codesign --verify --deep --strict "$APP" && echo "    signature OK"
echo "Done → $APP"
