# Contributing to tetherd

Thanks for your interest in improving tetherd! Contributions of all kinds are
welcome — bug reports, documentation fixes, and code.

## Development

tetherd is a single POSIX-friendly Bash script (`bin/tetherd`) plus installer
scripts. There is no build step.

Before opening a pull request:

```sh
make check   # bash -n syntax check on all scripts
make lint    # shellcheck (install with: brew install shellcheck)
make test    # offline test suite (macOS; never touches Wi-Fi)
```

## Guidelines

- Keep it dependency-free: rely only on tools shipped with macOS
  (`networksetup`, `ping`, `ifconfig`, `ipconfig`, `security`, `launchctl`).
- Tests must stay offline: stub `security`, `launchctl` and `sudo` via `PATH`,
  call helpers by sourcing `bin/tetherd`, and never reach `cmd_run`'s loop.
- Match the existing style: clear function names, comments that explain *why*,
  and `log`/`warn`/`err`/`die` for all output.
- Update `README.md` and `CHANGELOG.md` when behavior changes.
- One logical change per pull request.

## Reporting bugs

Please include:

- macOS version (`sw_vers`)
- the output of `tetherd status`
- relevant lines from the log (`~/Library/Logs/tetherd.log` when run as a
  service), with any password redacted.
