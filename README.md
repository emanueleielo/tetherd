# tetherd

**Keep your Mac latched onto your iPhone Personal Hotspot — relentless auto-reconnect that never gives up.**

![platform](https://img.shields.io/badge/platform-macOS-black)
![language](https://img.shields.io/badge/language-bash-4EAA25)
![license](https://img.shields.io/badge/license-MIT-blue)

`tetherd` is a tiny background watchdog for macOS. When your Mac drops off your
iPhone's Personal Hotspot — because the phone briefly lost cellular signal, or
because iOS put the hotspot to sleep once the last device disconnected — tetherd
notices within seconds and reconnects on its own. It keeps retrying until you're
back online, so you don't have to babysit the Wi-Fi menu.

---

## Why?

When you tether a Mac to an iPhone hotspot, two annoying things happen:

1. **The phone loses signal for a moment** (a tunnel, an elevator, a dead spot)
   and the Mac falls off the network.
2. **iOS puts the hotspot to sleep.** Once the last client leaves, the iPhone
   stops broadcasting the hotspot Wi-Fi to save battery — so the network simply
   *disappears* and a normal "rejoin" can't find it.

macOS doesn't always recover from this gracefully, leaving you disconnected
"forever" until you manually toggle Wi-Fi or re-open the hotspot on the phone.
`tetherd` automates the whole dance.

## How it works

tetherd runs a simple loop:

1. **Probe** real connectivity with a quick ICMP ping (association alone isn't
   enough — the phone can be connected but have no cellular data).
2. If the internet is reachable, do nothing and check again shortly.
3. If it's down, recover in two stages:
   - **Direct re-association** to the hotspot (fast path, for when it's still
     broadcasting).
   - **Instant Hotspot wake** — cycle Wi-Fi power so macOS re-contacts the
     iPhone over Bluetooth and wakes a *sleeping* hotspot.
4. If the Mac is associated to the hotspot but still has no internet, that means
   the **iPhone has no cellular signal** — tetherd waits quietly instead of
   thrashing the radio, and reconnects the instant signal returns.

## Requirements

- macOS (tested on macOS 26).
- An iPhone Personal Hotspot.
- For the Instant Hotspot wake to work:
  - **Bluetooth on** on both the Mac and the iPhone.
  - The **same Apple ID** signed in on both devices.
  - **System Settings → Wi-Fi → "Ask to join hotspots" set to _Automatic_.**

No third-party dependencies — tetherd only uses tools that ship with macOS
(`networksetup`, `ping`, `ifconfig`, `ipconfig`, `security`, `launchctl`).

## Install

```sh
git clone https://github.com/emanueleielo/tetherd.git
cd tetherd
./install.sh
```

This installs the `tetherd` command (to `/usr/local/bin`, falling back to
`~/.local/bin`) and creates a starter config at `~/.config/tetherd/config`.

> Prefer `make`? Run `make install` (honors `PREFIX`).

## Quick start

```sh
# 1. Set your hotspot name
$EDITOR ~/.config/tetherd/config        # set SSID="My iPhone"

# 2. Store the hotspot password securely in the Keychain
tetherd set-password

# 3. Run it (Ctrl-C to stop)
tetherd run
```

Want it to run automatically and survive reboots?

```sh
tetherd install     # registers a LaunchAgent that starts at login
tetherd status      # check it's loaded and online
```

## Configuration

Settings are resolved in this order (later wins): **defaults → config file →
environment → CLI flags.**

### Config file

Plain shell assignments. Searched in `~/.config/tetherd/config`, then
`/usr/local/etc/tetherd/config`, then `/opt/homebrew/etc/tetherd/config`.

The file is sourced as shell code, so tetherd ignores it (with a warning) unless
it is owned by you and not group- or world-writable — `chmod 600` it.

```sh
SSID="My iPhone"   # required: your hotspot's name
#PASSWORD=""                # optional: prefer `tetherd set-password` instead
#INTERFACE="en0"            # Wi-Fi interface
#INTERVAL="5"               # seconds between checks while online
#PING_HOST="1.1.1.1"        # connectivity probe target
#PING_TIMEOUT="2"           # seconds before a probe fails
#FAIL_THRESHOLD="3"     # consecutive failed probes before reconnecting (default: 3)
```

See [`tetherd.conf.example`](tetherd.conf.example) for the annotated template.

### Environment variables

All settings can also be passed as environment variables. They take precedence over
the config file and are overridden by CLI flags.

| Variable | Default | Description |
|---|---|---|
| `TETHERD_SSID` | — | Hotspot network name |
| `TETHERD_PASSWORD` | — | Hotspot password |
| `TETHERD_INTERFACE` | `en0` | Wi-Fi interface |
| `TETHERD_INTERVAL` | `5` | Seconds between checks while online |
| `TETHERD_PING_HOST` | `1.1.1.1` | Connectivity probe target |
| `TETHERD_PING_TIMEOUT` | `2` | Seconds before a probe fails |
| `TETHERD_FAIL_THRESHOLD` | `3` | Consecutive failed probes before reconnecting |

### Password handling

You have three options, from most to least secure:

1. **Keychain (recommended):** `tetherd set-password` stores it in your login
   Keychain (macOS's `security` tool prompts for it, so it never appears on a
   command line). Nothing sensitive is ever written to disk in plain text.
2. **Config file:** set `PASSWORD="..."` in `~/.config/tetherd/config` and
   `chmod 600` the file.
3. **CLI flag:** `--password "..."` (visible in your shell history and process
   list — avoid for anything but a quick test).

> Note: whichever option you use, macOS's `networksetup` only accepts the Wi-Fi
> password as a command-line argument, so while tetherd is re-joining the
> hotspot the password is briefly visible in the process list (`ps`) to other
> users of the same Mac.

### CLI flags

```
--ssid <name>        --interface <dev>       --config <file>
--password <pass>    --interval <secs>       --quiet
--ping-host <host>   --ping-timeout <secs>   --fail-threshold <n>
```

`INTERVAL`, `PING_TIMEOUT` and `FAIL_THRESHOLD` must be integers >= 1.

## Commands

| Command | Description |
|---|---|
| `tetherd run` | Watch the connection and reconnect when it drops (default). |
| `tetherd status` | Show config and current connection state. |
| `tetherd set-password` | Store the hotspot password in the Keychain. |
| `tetherd install` | Install a LaunchAgent so tetherd runs at login. |
| `tetherd uninstall` | Remove the LaunchAgent. |
| `tetherd version` | Print the version. |
| `tetherd help` | Show usage. |

## Running at login (LaunchAgent)

`tetherd install` generates `~/Library/LaunchAgents/com.tetherd.agent.plist`,
pointed at your config, with `RunAtLoad` and `KeepAlive` enabled (it restarts
itself if it ever crashes). Logs go to `~/Library/Logs/tetherd.log`.

```sh
tetherd install                 # start now + at every login
tail -f ~/Library/Logs/tetherd.log
tetherd uninstall               # stop and remove
```

## Limitations (please read)

tetherd is honest about what it can and can't do:

- ✅ **Phone briefly loses signal, hotspot stays on** — fully handled. This is
  the common case and the reason tetherd exists.
- ✅ **iOS put the hotspot to sleep** (no clients) — woken via Instant Hotspot.
- ⚠️ **You manually switch the hotspot _off_ on the iPhone** — iOS often refuses
  to let a Mac re-enable a hotspot you deliberately turned off, especially in
  Low Power Mode or while the phone is locked. This is an iOS restriction, not
  something a script can reliably override. Keep the hotspot **on** on the phone.
- ❌ **iPhone in Airplane Mode, or Bluetooth/Wi-Fi off on the phone** — Instant
  Hotspot can't reach it; nothing can reconnect until that's undone.
- ❌ **No cellular data at all** — there's simply no internet to share; tetherd
  reconnects automatically once signal returns.

## Troubleshooting

- **It never wakes a sleeping hotspot.** Confirm Bluetooth is on (both devices),
  the same Apple ID is used, and **Wi-Fi → "Ask to join hotspots" = Automatic**.
- **Wrong interface.** Find yours with `networksetup -listallhardwareports` and
  set `INTERFACE` accordingly.
- **It says "Associated but no internet" repeatedly.** The phone has no cellular
  signal; that's expected — it'll recover when signal returns.
- **Check what it's doing.** `tetherd status`, or tail the log when run as a
  service: `tail -f ~/Library/Logs/tetherd.log`.

## Uninstall

```sh
./uninstall.sh            # removes the binary and LaunchAgent, keeps config
./uninstall.sh --purge    # also remove config, logs and the Keychain password
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). In short: keep it dependency-free,
run `make check`, `make lint` and `make test`, and update the docs.

## License

[MIT](LICENSE) © 2026 Emanuele Ielo
