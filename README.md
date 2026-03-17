# btlist

A clean, zero-dependency command-line utility for macOS that gives you a
human-readable summary of your Bluetooth environment — controller hardware,
connected devices with battery levels, and nearby devices with calibrated
signal-strength readings.

## Who it's for

Anyone who works at a desk surrounded by Bluetooth peripherals and occasionally
needs to answer questions like: *why is my keyboard lagging*, *is that device
actually nearby*, or *what's my mouse's battery at* — without opening System
Settings or decoding raw `system_profiler` output themselves.

It's also useful for quick diagnostics when pairing or troubleshooting: signal
strength is reported in dBm with plain-English labels grounded in real
RF engineering thresholds, not arbitrary "bars."

## macOS only

`btlist` is built around `system_profiler SPBluetoothDataType`, a macOS
system utility available on every Mac out of the box — no Homebrew, no
third-party dependencies, nothing to install beyond the script itself.
`system_profiler` has been present since Mac OS X 10.3 and produces consistent
structured output across all modern macOS versions.

## What makes it good

Most approaches to surfacing Bluetooth info on macOS require either a GUI or
manually reading dense `system_profiler` output. `btlist` does the following
well:

**Controller summary.** Chipset, firmware, transport, vendor, discoverable
state, and supported Bluetooth profiles — all decoded into plain terms
(e.g. `0x392039 < HFP AVRCP A2DP HID ... >` becomes
`Hands-Free, Media Controls, Stereo Audio, Keyboard/Mouse, ...`).

**Battery levels.** Shown for connected devices that report them (keyboards,
mice, and most Apple peripherals do).

**Calibrated signal strength.** RSSI values for nearby-but-disconnected devices
are translated to a label and description using standard RF engineering
thresholds — the same ones used when evaluating Bluetooth link quality in
practice:

| dBm        | Label     | Meaning                                    |
|------------|-----------|--------------------------------------------|
| ≥ −50      | Excellent | Same room, line-of-sight, max throughput   |
| ≥ −60      | Good      | Typical desktop or couch distance          |
| ≥ −70      | Fair      | Through walls; audio may glitch under load |
| ≥ −80      | Weak      | Edge of range; expect HID lag or dropouts  |
| &lt; −80   | Poor      | Packet loss likely; device may disconnect  |

**shellcheck-clean.** The script follows POSIX-compatible shell best practices
and passes `shellcheck` without warnings. It works in both `bash` and `zsh`.

## Example output

```
Bluetooth Controller

  Address:       88:66:5A:18:9A:E5
  State:         On
  Discoverable:  Off
  Chipset:       BCM_4364B0
  Firmware:      v122 c4438
  Transport:     UART
  Vendor:        0x004C (Apple)
  Services:      Hands-Free, Media Controls, Stereo Audio, Keyboard/Mouse,
                 Braille Display, LE Audio, Apple Audio, BLE, Serial

Connected Devices

  Magic Keyboard
    Address:     64:0B:D7:16:F8:CF
    Battery:     100%

  Magic Mouse 2
    Address:     A8:91:3D:42:17:85

Nearby (Not Connected)

  feather
    Address:     48:D7:05:B4:DF:60

  shadow
    Address:     C4:2A:D0:5E:B6:13
    Signal:      -37 dBm  (Excellent: same room, line-of-sight)

  sputnik
    Address:     5C:AD:CF:B1:5B:96
    Signal:      -47 dBm  (Excellent: same room, line-of-sight)
```

## Installation

Copy the script to `/usr/local/bin` and make it executable:

```sh
curl -o /usr/local/bin/btlist https://raw.githubusercontent.com/specious/btlist/main/btlist
chmod +x /usr/local/bin/btlist
```

Or, if you've cloned the repository:

```sh
install -m 755 btlist /usr/local/bin/btlist
```

You can then run it from any terminal session:

```sh
btlist
```

## Requirements

- macOS (any version with `system_profiler`, i.e. 10.3+)
- `bash` 3.2+ or `zsh` (both ship with macOS)
- No external dependencies

## License

This project is licensed under [ISC](https://en.wikipedia.org/wiki/ISC_license), a minimal permissive license functionally equivalent to MIT.
