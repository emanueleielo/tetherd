# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- Config files that are group-writable are now refused (only world-writable
  ones were), as the sourcing policy intended.
- `set-password` lets `security` prompt for the password instead of passing
  it on the command line.
- `install --config <relative path>` now writes an absolute path into the
  LaunchAgent, so the service finds its config at login.
- `INTERVAL`, `PING_TIMEOUT` and `FAIL_THRESHOLD` must be >= 1 (0 caused a
  busy loop or permanently failing probes); invalid values are reported
  instead of being silently replaced.
- Association and service checks no longer race with `grep -q` under
  `pipefail`.
- `install.sh` no longer uses sudo to create a missing, user-writable
  install directory.
- `uninstall.sh --purge` also deletes the Keychain password.

### Added
- Offline test suite (`make test`) and CI (ShellCheck + tests).

## [1.0.0] - 2026-06-25

### Added
- Initial release.
- `run` command: watches real connectivity (ICMP probe) and reconnects to the
  iPhone Personal Hotspot when it drops.
- Two-stage recovery: fast direct re-association, then an Instant Hotspot wake
  (Wi-Fi power cycle) to bring a sleeping hotspot back over Bluetooth.
- Detects "associated but no internet" (iPhone out of cellular range) and waits
  instead of thrashing the radio.
- `status` command for a quick connection/configuration overview.
- `set-password` command to store the hotspot password in the macOS Keychain.
- `install` / `uninstall` commands to manage a LaunchAgent (run at login).
- Config file support, environment variables, and CLI flags.
- `install.sh`, `uninstall.sh`, and a `Makefile` for easy setup.

[Unreleased]: https://github.com/emanueleielo/tetherd/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/emanueleielo/tetherd/releases/tag/v1.0.0
