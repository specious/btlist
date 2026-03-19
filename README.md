# btlist

A clean, zero-dependency Bluetooth summary tool for macOS.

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

Nearby Devices

  feather
    Address:     48:D7:05:B4:DF:60
    Signal:      -49 dBm  (Excellent: same room, line-of-sight)

  shadow
    Address:     C4:2A:D0:5E:B6:13
    Signal:      -41 dBm  (Excellent: same room, line-of-sight)

Out of Range (Known) Devices

  Help's MacBook Pro
    Address:     80:E6:50:22:C6:ED
```

---

## Why

`system_profiler SPBluetoothDataType` is the only built-in way to inspect
Bluetooth state on macOS from the terminal. Its output is thorough but dense —
hex service bitmasks, raw RSSI integers, dash-separated addresses, and no
distinction between a device that's nearby and one that's simply been paired
before. `btlist` is a thin, readable layer over that output.

**It answers the questions you actually ask:**

- *Why is my keyboard lagging?* — check signal strength
- *What's my mouse's battery level?* — shown if the device reports it
- *Is that device actually in range, or just paired?* — Nearby vs. Out of Range
- *What Bluetooth profiles does my Mac support?* — decoded from hex tokens into plain English

## What it shows

**Controller** — chipset, firmware, transport, vendor, discoverable state, and
supported profiles decoded from raw hex service tokens into plain terms:
`0x392039 < HFP AVRCP A2DP HID ... >` → `Hands-Free, Media Controls, Stereo Audio, Keyboard/Mouse, ...`

**Connected Devices** — currently active connections with battery level where
reported (keyboards, mice, and most Apple peripherals report it).

**Nearby Devices** — paired devices with a live RSSI reading, meaning the
controller can currently hear them. Signal strength is translated to a
human label using standard RF engineering thresholds:

| dBm      | Label     | Real-world meaning                         |
|----------|-----------|--------------------------------------------|
| ≥ −50    | Excellent | Same room, line-of-sight, max throughput   |
| ≥ −60    | Good      | Typical desktop or couch distance          |
| ≥ −70    | Fair      | Through walls; audio may glitch under load |
| ≥ −80    | Weak      | Edge of range; expect HID lag or dropouts  |
| < −80    | Poor      | Packet loss likely; device may disconnect  |

**Out of Range (Known) Devices** — paired devices with no RSSI reading. They
are in the system's pairing database but are currently off, out of range, or
not broadcasting. This distinction matters: a device in this section isn't
"nearby but not connected" — it isn't detectable at all right now.

## macOS support

`btlist` handles two distinct output schemas that `system_profiler` has used
across macOS versions:

| macOS versions | Schema |
|---|---|
| Monterey (12) and later | Modern — `Bluetooth Controller:` section |
| Big Sur (11) and earlier, back to Lion (10.7) | Legacy — `Hardware, Features, and Settings:` section |

The schema is detected automatically. On legacy systems, `btlist` additionally
surfaces each paired device's Bluetooth profiles and the host's sharing
services (file sharing, internet sharing) with their enabled/disabled state.

Example on macOS Big Sur with a paired Bluetooth speaker:

```
Bluetooth Controller

  Name:          feather
  Address:       48:D7:05:B4:DF:60
  State:         On
  Discoverable:  On
  Chipset:       20702B0
  Firmware:      v150 c9318
  Transport:     USB
  Manufacturer:  Broadcom
  Vendor:        0x05AC
  BT Spec:       4.0 (0x6)
  Sharing:       File Sharing (browse) (off), File Sharing (receive) (off), Internet Sharing (off)

Connected Devices

  OontZ Angle solo 0D4
    Address:     0C:B5:7F:3D:30:D4
    Signal:      -53 dBm  (Good: desktop/couch distance)
    Services:    Stereo Audio, Serial, Hands-Free

Nearby Devices

  None

Out of Range (Known) Devices

  None
```

## Installation

```sh
curl -o /usr/local/bin/btlist https://raw.githubusercontent.com/specious/btlist/main/btlist
chmod +x /usr/local/bin/btlist
```

Or from a local clone:

```sh
install -m 755 btlist /usr/local/bin/btlist
```

### Requirements

- macOS with `system_profiler` — available on every Mac, no installation needed
- `bash` 3.2+ or `zsh` — both ship with macOS
- No external dependencies

## License

This project is licensed under [ISC](https://en.wikipedia.org/wiki/ISC_license),
a minimal permissive license functionally equivalent to MIT.
