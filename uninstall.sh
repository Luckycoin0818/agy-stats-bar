#!/usr/bin/env bash
set -euo pipefail

PLIST_PATH="$HOME/Library/LaunchAgents/com.agy.statsbar.plist"
INSTALL_DIR="$HOME/.local/share/agy-stats-bar"

launchctl unload "$PLIST_PATH" 2>/dev/null || true
rm -f "$PLIST_PATH"
rm -rf "$INSTALL_DIR"

echo "✅ AGY Stats Bar 已停止并卸载。"
