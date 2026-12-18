#!/usr/bin/env bash
set -euo pipefail

APPLET_ID="local.dell.monitor.control"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Error: kpackagetool6 not found. This widget requires KDE Plasma 6." >&2
    exit 1
fi

if [[ "${1:-}" == "--uninstall" || "${1:-}" == "uninstall" ]]; then
    echo "Removing $APPLET_ID..."
    kpackagetool6 --type Plasma/Applet --remove "$APPLET_ID"
    exit 0
fi

chmod +x "$SCRIPT_DIR/contents/code/helper.sh"

# Stage only plasmoid package files so repo metadata (.git, README, etc.) stays clean
stage_dir="$(mktemp -d)"
trap 'rm -rf "$stage_dir"' EXIT
cp -r "$SCRIPT_DIR/metadata.json" "$SCRIPT_DIR/contents" "$stage_dir/"

if kpackagetool6 --type Plasma/Applet --show "$APPLET_ID" >/dev/null 2>&1; then
    echo "Upgrading $APPLET_ID..."
    kpackagetool6 --type Plasma/Applet --upgrade "$stage_dir"
else
    echo "Installing $APPLET_ID..."
    kpackagetool6 --type Plasma/Applet --install "$stage_dir"
fi

echo ""
echo "Done! To reload Plasma Shell so changes take effect:"
echo "  kquitapp6 plasmashell && kstart plasmashell"
