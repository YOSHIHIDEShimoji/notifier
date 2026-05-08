#!/bin/bash
# 使い方: bash build.sh <icon_path> [AppName]
# AppName 省略時はプロジェクトディレクトリ名を使用
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"

ICON_SRC="${1:?アイコンパスを指定してください}"
APP_NAME="${2:-$(basename "$(dirname "$DIR")")}"
BUNDLE_ID="com.yoshihide.$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')"

APP="$HOME/Applications/Notifiers/$APP_NAME.app"
MACOS="$APP/Contents/MacOS"
RESOURCES="$APP/Contents/Resources"

mkdir -p "$MACOS" "$RESOURCES"

# Swift コンパイル
swiftc "$DIR/main.swift" -o "$MACOS/$APP_NAME" \
    -framework AppKit -framework UserNotifications

# Info.plist 生成
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

# アイコン埋め込み（icns はそのままコピー、png/jpg は iconutil で変換）
EXT="${ICON_SRC##*.}"
if [[ "$EXT" == "icns" ]]; then
    cp "$ICON_SRC" "$RESOURCES/AppIcon.icns"
else
    TMPDIR_ICON=$(mktemp -d)
    ICONSET="$TMPDIR_ICON/icon.iconset"
    mkdir -p "$ICONSET"
    for size in 16 32 128 256 512; do
        sips -z $size $size "$ICON_SRC" --out "$ICONSET/icon_${size}x${size}.png" > /dev/null
    done
    sips -z 32   32   "$ICON_SRC" --out "$ICONSET/icon_16x16@2x.png"   > /dev/null
    sips -z 64   64   "$ICON_SRC" --out "$ICONSET/icon_32x32@2x.png"   > /dev/null
    sips -z 256  256  "$ICON_SRC" --out "$ICONSET/icon_128x128@2x.png" > /dev/null
    sips -z 512  512  "$ICON_SRC" --out "$ICONSET/icon_256x256@2x.png" > /dev/null
    sips -z 1024 1024 "$ICON_SRC" --out "$ICONSET/icon_512x512@2x.png" > /dev/null
    iconutil -c icns "$ICONSET" -o "$RESOURCES/AppIcon.icns"
    rm -rf "$TMPDIR_ICON"
fi

# 署名
codesign --sign - --force "$APP"
xattr -rd com.apple.quarantine "$APP" 2>/dev/null || true

echo "Built: $APP"
