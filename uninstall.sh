#!/usr/bin/env bash
#
# tetherd uninstaller.
#
# Removes the LaunchAgent (if installed) and the `tetherd` executable.
# Your config file (~/.config/tetherd/config), logs and the Keychain password
# are left in place unless you pass --purge.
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
    # Also delete the hotspot password(s) saved by `tetherd set-password`
    # (Keychain service "tetherd", one item per SSID).
    if command -v security >/dev/null 2>&1; then
        removed=0
        while [ "$removed" -lt 100 ] \
            && security delete-generic-password -s "$PROGNAME" >/dev/null 2>&1; do
            removed=$((removed + 1))
        done
        [ "$removed" -eq 0 ] || echo "Removed $removed Keychain password(s)."
    fi
else
    echo "Config kept at ~/.config/$PROGNAME (use --purge to remove)."
fi

echo "Uninstall complete."
