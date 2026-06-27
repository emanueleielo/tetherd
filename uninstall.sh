#!/usr/bin/env bash
#
# tetherd uninstaller.
#
# Removes the LaunchAgent (if installed) and the `tetherd` executable.
# Your config file (~/.config/tetherd/config) is left in place unless you
# pass --purge.
#
set -euo pipefail

PROGNAME="tetherd"
PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

# Stop and remove the LaunchAgent service, if present.
if command -v "$PROGNAME" >/dev/null 2>&1; then
    "$PROGNAME" uninstall || true
fi

# Remove the executable from common install locations.
for dir in /usr/local/bin "$HOME/.local/bin" /opt/homebrew/bin; do
    target="$dir/$PROGNAME"
    if [ -e "$target" ]; then
        if [ -w "$dir" ]; then rm -f "$target"; else sudo rm -f "$target"; fi
        echo "Removed $target"
    fi
done

if [ "$PURGE" -eq 1 ]; then
    rm -rf "$HOME/.config/$PROGNAME"
    rm -f "$HOME/Library/Logs/$PROGNAME.log"
    echo "Purged config and logs."
else
    echo "Config kept at ~/.config/$PROGNAME (use --purge to remove)."
fi

echo "Uninstall complete."
