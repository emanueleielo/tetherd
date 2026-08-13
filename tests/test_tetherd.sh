#!/usr/bin/env bash
#
# Offline test suite for tetherd. Never touches Wi-Fi: it only sources the
# script to call pure helpers, or runs commands that exit before any network
# action. macOS only (tetherd refuses to run elsewhere).
#
# Usage: tests/test_tetherd.sh   (or: make test)
#
# Snippets passed to in_tetherd are single-quoted on purpose: they expand
# inside the sourced tetherd shell, not here.
# shellcheck disable=SC2016

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BIN="$ROOT/bin/tetherd"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/tetherd-test.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT

PASS=0
FAIL=0

ok()   { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; }

# assert_status <expected-exit-code> <description> <command...>
assert_status() {
    local expected="$1" desc="$2" status
    shift 2
    "$@" >/dev/null 2>&1
    status=$?
    if [ "$status" -eq "$expected" ]; then ok "$desc"; else fail "$desc (exit $status, want $expected)"; fi
}

# assert_output_contains <needle> <description> <command...>
assert_output_contains() {
    local needle="$1" desc="$2" out
    shift 2
    out="$("$@" 2>&1)"
    case "$out" in
        *"$needle"*) ok "$desc" ;;
        *) fail "$desc (output: $out)" ;;
    esac
}

# Run tetherd with an isolated HOME so no real config/LaunchAgent is used.
tetherd() { HOME="$SCRATCH/home" "$BIN" "$@"; }
mkdir -p "$SCRATCH/home"

# Source the script in a subshell to call one of its functions.
# usage: in_tetherd '<bash code using tetherd functions>'
in_tetherd() {
    HOME="$SCRATCH/home" bash -c '. "$1"; shift; eval "$1"' _ "$BIN" "$1"
}

if [ "$(uname -s)" != "Darwin" ]; then
    echo "skip: tetherd tests require macOS"
    exit 0
fi

# --- CLI basics -------------------------------------------------------------
assert_output_contains "tetherd " "version prints the version" tetherd version
assert_output_contains "USAGE:" "help prints usage" tetherd help
assert_status 1 "unknown option is rejected" tetherd --bogus
assert_status 1 "unknown command is rejected" tetherd frobnicate
assert_status 0 "sourcing the script does not run main" in_tetherd 'true'

# --- Argument parsing -------------------------------------------------------
assert_output_contains "SSID=My iPhone|INTERVAL=7" "--flag=value and --flag value both parse" \
    in_tetherd 'n=(); while IFS= read -r l; do n+=("$l"); done < <(normalize_args --ssid="My iPhone" --interval 7 status)
                parse_args "${n[@]}"; echo "SSID=$SSID|INTERVAL=$INTERVAL"'
assert_output_contains "COMMAND=run" "command defaults to run" \
    in_tetherd 'parse_args; echo "COMMAND=$COMMAND"'

# --- Config validation (exits before any network action) -------------------
assert_status 1 "run without SSID fails" tetherd run
# validate_config is called directly so a regression can never reach the run loop.
for setting in INTERVAL=0 INTERVAL=abc INTERVAL= PING_TIMEOUT=0 FAIL_THRESHOLD=0 FAIL_THRESHOLD=abc; do
    assert_status 1 "validate_config rejects $setting" in_tetherd "$setting; validate_config"
done
assert_status 0 "validate_config accepts defaults" in_tetherd "validate_config"
assert_status 0 "validate_config accepts INTERVAL=10" in_tetherd "INTERVAL=10; validate_config"

# --- Config file permission policy ----------------------------------------
CONF="$SCRATCH/conf"
printf 'SSID="from-config"\n' >"$CONF"
for mode in 600 644 640 400; do
    chmod "$mode" "$CONF"
    assert_status 0 "config with mode $mode is sourced" in_tetherd "_safe_to_source '$CONF'"
done
for mode in 660 664 620 602 606 666 777; do
    chmod "$mode" "$CONF"
    assert_status 1 "config with mode $mode is refused" in_tetherd "_safe_to_source '$CONF'"
done
chmod 664 "$CONF"
assert_output_contains "SSID=[]" "group-writable --config is not loaded" \
    in_tetherd "CONFIG_FILE='$CONF'; load_config 2>/dev/null; echo \"SSID=[\$SSID]\""
chmod 600 "$CONF"
assert_output_contains "SSID=[from-config]" "private --config is loaded" \
    in_tetherd "CONFIG_FILE='$CONF'; load_config; echo \"SSID=[\$SSID]\""

# --- set-password never puts the secret in argv ----------------------------
STUB="$SCRATCH/stub"
mkdir -p "$STUB"
cat >"$STUB/security" <<'STUBEOF'
#!/bin/sh
# Records its arguments instead of touching the real Keychain.
printf '%s\n' "$@" >"$SECURITY_ARGS"
cat >/dev/null
STUBEOF
chmod +x "$STUB/security"
export SECURITY_ARGS="$SCRATCH/security.args"
printf 's3cret-hotspot-pw\n' | PATH="$STUB:$PATH" HOME="$SCRATCH/home" \
    "$BIN" set-password --ssid "My iPhone" >/dev/null 2>&1
if [ -f "$SECURITY_ARGS" ] && ! grep -q 's3cret-hotspot-pw' "$SECURITY_ARGS" \
    && [ "$(tail -n 1 "$SECURITY_ARGS")" = "-w" ]; then
    ok "set-password lets security prompt (password not in argv)"
else
    fail "set-password lets security prompt (password not in argv)"
fi

# --- install writes a LaunchAgent with absolute paths ----------------------
cat >"$STUB/launchctl" <<'STUBEOF'
#!/bin/sh
exit 0
STUBEOF
chmod +x "$STUB/launchctl"
mkdir -p "$SCRATCH/work"
printf 'SSID="x"\n' >"$SCRATCH/work/my.conf"
chmod 600 "$SCRATCH/work/my.conf"
PLIST="$SCRATCH/home/Library/LaunchAgents/com.tetherd.agent.plist"
(cd "$SCRATCH/work" && PATH="$STUB:$PATH" HOME="$SCRATCH/home" "$BIN" install --config my.conf >/dev/null 2>&1)
WORK_REAL="$(cd "$SCRATCH/work" && pwd -P)"
if [ -f "$PLIST" ] && grep -q "<string>$WORK_REAL/my.conf</string>" "$PLIST"; then
    ok "install stores an absolute --config path"
else
    fail "install stores an absolute --config path"
fi
if [ -f "$PLIST" ] && plutil -lint "$PLIST" >/dev/null 2>&1; then
    ok "generated LaunchAgent plist is valid"
else
    fail "generated LaunchAgent plist is valid"
fi

# --- install.sh does not use sudo for a user-writable, missing BINDIR -------
cat >"$STUB/sudo" <<'STUBEOF'
#!/bin/sh
echo "sudo was called" >&2
exit 1
STUBEOF
chmod +x "$STUB/sudo"
mkdir -p "$SCRATCH/home2"
if PATH="$STUB:$PATH" HOME="$SCRATCH/home2" PREFIX="$SCRATCH/prefix" \
    "$ROOT/install.sh" >/dev/null 2>&1 && [ -x "$SCRATCH/prefix/bin/tetherd" ]; then
    ok "install.sh creates a missing user-writable BINDIR without sudo"
else
    fail "install.sh creates a missing user-writable BINDIR without sudo"
fi
if [ "$(stat -f '%Lp' "$SCRATCH/home2/.config/tetherd/config" 2>/dev/null)" = "600" ]; then
    ok "install.sh seeds a private (0600) config"
else
    fail "install.sh seeds a private (0600) config"
fi

printf 'Tests: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
