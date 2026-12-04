#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$HOME/.local/share/agy-stats-bar"
PLIST_PATH="$HOME/Library/LaunchAgents/com.agy.statsbar.plist"

mkdir -p "$INSTALL_DIR" "$HOME/Library/LaunchAgents"

cp "$SCRIPT_DIR/collect.rb" "$SCRIPT_DIR/index.html" "$SCRIPT_DIR/app.js" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/collect.rb"

/usr/bin/ruby "$INSTALL_DIR/collect.rb" > /dev/null

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.agy.statsbar</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/osascript</string>
    <string>-l</string>
    <string>JavaScript</string>
    <string>$INSTALL_DIR/app.js</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>/tmp/agy-stats-bar.out.log</string>
  <key>StandardErrorPath</key>
  <string>/tmp/agy-stats-bar.err.log</string>
</dict>
</plist>
EOF

launchctl unload "$PLIST_PATH" 2>/dev/null || true
launchctl load "$PLIST_PATH"

echo "✅ AGY Stats Bar 安装并启动成功！"
