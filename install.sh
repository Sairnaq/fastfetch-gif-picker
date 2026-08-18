#!/usr/bin/env bash
# Fastfetch GIF Picker Installer for Omarchy

set -euo pipefail

TARGET_DIR="$HOME/.config/omarchy/plugins/fastfetch-gif-picker"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Installing Fastfetch GIF Picker Plugin ==="

mkdir -p "$TARGET_DIR"

cp -r "$SCRIPT_DIR"/* "$TARGET_DIR/"
chmod +x "$TARGET_DIR/ffgif-manager"

if command -v omarchy-shell >/dev/null 2>&1; then
    omarchy-shell shell restart >/dev/null 2>&1 || true
    echo "Omarchy shell refreshed!"
fi

echo "=== Installation Complete! ==="
