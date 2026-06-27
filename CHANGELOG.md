# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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

[1.0.0]: https://github.com/emanuele-ielo/tetherd/releases/tag/v1.0.0
