#!/usr/bin/env bash
#
# tetherd installer.
#
# Installs the `tetherd` executable onto your PATH and seeds a config file.
# Usage:
#   ./install.sh                # install to /usr/local/bin (falls back to ~/.local/bin)
#   PREFIX=~/.local ./install.sh  # install under a custom prefix
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROGNAME="tetherd"

# --- macOS guard ------------------------------------------------------------
if [ "$(uname -s)" != "Darwin" ]; then
    echo "Error: $PROGNAME only runs on macOS." >&2
    exit 1
fi

# --- Choose an install location ---------------------------------------------
# Prefer $PREFIX/bin; otherwise /usr/local/bin (with sudo if needed);
# fall back to ~/.local/bin when /usr/local is not writable.
choose_bindir() {
    if [ -n "${PREFIX:-}" ]; then
        echo "$PREFIX/bin"; return
    fi
    if [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
        echo /usr/local/bin; return
    fi
    if [ -w /usr/local ] || command -v sudo >/dev/null 2>&1; then
        echo /usr/local/bin; return
    fi
    echo "$HOME/.local/bin"
}

# Closest directory that already exists (BINDIR itself, or the ancestor that
# `mkdir -p` would create it under).
nearest_existing_dir() {
    local d="$1"
    while [ ! -d "$d" ]; do d="$(dirname "$d")"; done
    printf '%s\n' "$d"
}

BINDIR="$(choose_bindir)"
SUDO=""
# Only escalate when we genuinely cannot write there; a not-yet-created
# ~/.local/bin must be created as the user, not as root.
if [ ! -w "$(nearest_existing_dir "$BINDIR")" ]; then
    SUDO="sudo"
fi

echo "Installing $PROGNAME to $BINDIR ..."
$SUDO mkdir -p "$BINDIR"
$SUDO install -m 0755 "$REPO_DIR/bin/$PROGNAME" "$BINDIR/$PROGNAME"

# --- Seed the config --------------------------------------------------------
CONFDIR="$HOME/.config/$PROGNAME"
CONFIG="$CONFDIR/config"
mkdir -p "$CONFDIR"
if [ ! -f "$CONFIG" ]; then
    install -m 0600 "$REPO_DIR/$PROGNAME.conf.example" "$CONFIG"
    echo "Created config: $CONFIG"
else
    echo "Config already exists: $CONFIG (left untouched)"
fi

echo
echo "Done. '$PROGNAME' installed at $BINDIR/$PROGNAME"
case ":$PATH:" in
    *":$BINDIR:"*) ;;
    *) echo "NOTE: $BINDIR is not on your PATH. Add this to your shell profile:"
       echo "      export PATH=\"$BINDIR:\$PATH\"" ;;
esac
echo
echo "Next steps:"
echo "  1. Edit your hotspot name:   \$EDITOR $CONFIG"
echo "  2. Store the password:       $PROGNAME set-password"
echo "  3. Try it:                   $PROGNAME run"
echo "  4. Run at login (optional):  $PROGNAME install"
