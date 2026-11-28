#!/bin/bash
# Dựng ứng dụng macOS "Trợ lý dịch phồn thể" vào mac/build/TroLyDich.app.
# Ứng dụng đọc từ điển và config.json trong thư mục tools/cad-assistant của repo này (ghi sẵn đường dẫn vào Info.plist),
# nên dựng lại sau khi chuyển repo sang chỗ khác. Dùng: tools/cad-assistant/mac/build.sh
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(cd .. && pwd)"
APP=build/TroLyDich.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -swift-version 5 -parse-as-library -O -o "$APP/Contents/MacOS/TroLyDich" Sources/Core.swift Sources/App.swift
ROOT_XML=$(printf '%s' "$ROOT" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>vn.hsk16.trolydich</string>
  <key>CFBundleName</key><string>TroLyDich</string>
  <key>CFBundleDisplayName</key><string>Trợ lý dịch phồn thể</string>
  <key>CFBundleExecutable</key><string>TroLyDich</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>CadAssistantRoot</key><string>$ROOT_XML</string>
</dict>
</plist>
EOF
# Ký tạm (ad-hoc) để macOS nhớ quyền Accessibility. Dựng lại thì có thể phải cấp quyền lại.
codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "Cảnh báo: không ký được ứng dụng (codesign)"
echo "Đã dựng $(pwd)/$APP (dữ liệu: $ROOT)"
