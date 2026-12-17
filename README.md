# VoLTE Manager

A BlackBerry 10 (Cascades) app to manage the [bb10-volte](https://github.com/zsavajji/bb10-volte) addon: see whether VoLTE is
working, choose how outgoing calls are addressed, flip the addon's per-network settings,
install or remove the addon, and collect a debug report.

The app does no privileged work itself. The addon's root daemon does it; the app only
exchanges two small files with it (see [How it works](#how-it-works)). Install and clean up
are the exception: they run as root through AutoRoot.

## Requirements

- A BlackBerry 10 phone (10.3.x) with the bb10-volte addon, **2.36 or newer**. The status
  page's checks need **2.46** or newer; with an older addon they read "unknown".
- For the *Install or clean up* page only: AutoRoot v4 with root enabled
  (`/var/rootdata/use.root`). Without it the page says so and its buttons stay off.
- The app and the addon should be updated together: the request file location changed, and
  older daemons look for it elsewhere.

## Pages

Open the menu on the left to move between pages.

### Status
Whether mobile data is up, whether IMS (the VoLTE registration) is up, and the addon's state,
carrier, MCC/MNC and APNs. **Refresh** asks the daemon for a fresh reading.

### Domain mode
How outgoing calls are addressed:

| Option | Request URI |
|---|---|
| Automatic (recommended) | the daemon picks the format the network accepts, and moves to the next one if the network refuses a call |
| Phone number (`tel:`) | `tel:+<number>` |
| SIM domain (`sip:`) | `sip:<number>@ims.mnc…mcc….3gppnetwork.org;user=phone` |
| Operator domain (`sip:`) | `sip:<number>@<operator domain>;user=phone`, shown once the daemon has learned the domain |
| VoLTE off | calls use 2G/3G |

Choosing a format by hand rewrites the IMS config and restarts VoLTE for about a minute, so
not during a call. If registration then fails, the addon may cycle the radio (like airplane
mode) and retry; the app keeps polling until it settles.

**Troubleshooting** has *Restart IMS* and *Download carrier list* (needed when the SIM has
no VoLTE profile yet; requires Wi-Fi or mobile data).

### Install or clean up
- **Choose zip and install** — installs or updates the addon from its zip with AutoRoot's
  installer. Copy the zip to the phone first (e.g. Downloads).
- **Check (changes nothing)** / **Clean up** — runs the addon's `volte-cleanup.sh`, which
  removes the addon, conflicting VoLTE patches and their leftovers, and restores the stock
  IMS settings.

The full output is saved in Documents as `volte-install-result.txt` or
`volte-cleanup-result.txt`.

### Details
Everything the daemon reports, plus **Debug report**: the daemon runs `volte-debug.sh`,
scrubs personal data (IMSI, IMEI, numbers, keys, cell IDs, message text) and saves a zip in
Documents (`volte-debug-<date>.zip`) that you can send along with a bug report.

### Advanced
Per-network switches the daemon offers once the carrier is known, for example: force the
VoLTE voice flag, RTCP bandwidth, no 2G/3G fallback, automatic mobile data reconnect, VoLTE
with mobile data off, SMS over VoLTE, Wi-Fi calling (experimental), the IMS signalling flag,
and mobile DNS servers (carrier, Google, Cloudflare or manual).

## How it works

- `volte-domain.request` — written by the app in its own sandbox data folder
  (`QDir::homePath()`), which no other app can write. It holds `mode=…`, `refresh=1`,
  `knob=<name>:<value>`, `action=restart|fetch` or `debug=1`, plus `request=<ms>` so the daemon
  can tell a new request from an old one.
- `volte-domain.status` — written by the daemon in `/accounts/1000/shared/documents`: carrier,
  mode, domains, last call result, the knobs that can be flipped, and the status page fields
  (`mobile_data`, `ims`, `ims_rrm`, `mcc`, `mnc`, `ims_apn`, `internet_apn`).

The app reads the status when it opens and while a request is pending; the daemon scans the
IMS log only when it sees a new request, never periodically.

Install and clean up cannot go through the daemon (a first install has no daemon, and the
cleanup removes it). The app runs AutoRoot's `/base/bin/__root` (or `/base/bin/u_root`),
which starts a root shell reading commands from stdin. Paths travel in environment variables,
never in the command text. The commands start through the bundled `volte-newapp` helper as a
new application (`POSIX_SPAWN_NEWAPP`), because BB10 kills every process carrying an app's id
when that app closes, and the installer starts the daemon from there. The helper always exits
0, so the app judges the result by a marker line in the output.

## Build

Needs Docker; the build runs in the BB10 10.3.1 Native SDK image
(`yamsergey/bb10-ndk:0.6`, override with `BB10_NDK_IMAGE`).

```sh
./scripts/build-app.sh
# -> build/volte-manager.bar and build/volte-manager-<version>.bar (armle-v7, unsigned)
```

The script checks the QML with Qt 4.8's parser, builds with
`qmake -spec blackberry-armv7le-qcc` (gcc 4.8.3), compiles `volte-newapp`, and packages with
`blackberry-nativepackager`. The build number comes from `build/app-buildid.txt`, appended to
`0.1.0`. If [bb10-volte](https://github.com/zsavajji/bb10-volte) is cloned in the same parent
folder as this repo, its `volte-cleanup.sh` and `volte-debug.sh` are copied into `app/assets`
first, so the app ships the addon's current scripts.

## Install

The bar is unsigned. Sideload it with Sachesi or DDPB (Development Mode and a debug token may
be needed).

## Layout

- `app/src/VolteSettings.{h,cpp}` — reads the status, writes requests, polls while applying.
- `app/src/AddonSetup.{h,cpp}` — runs the installer and the cleanup script as root.
- `app/src/main.cpp` — loads `assets/main.qml` and exposes the `settings` and `setup` objects.
- `app/helper/volte-newapp.c` — starts a command as a new application, so it outlives the app.
- `app/assets/main.qml` — the tabbed pane: Status, Domain mode, Details.
- `app/assets/Setup.qml`, `Advanced.qml`, `DetailRow.qml` — the other pages and a helper row.
- `app/assets/volte-cleanup.sh`, `volte-debug.sh` — copies of the addon's scripts.
- `app/bar-descriptor.xml` — package `com.zsavajji.voltedomain`; permissions `run_native`,
  `access_shared`.
- `scripts/build-app.sh` — the build.

## Disclaimer

This app changes system IMS settings through the addon and can install or remove it as root.
VoLTE is not guaranteed on every phone or carrier. Keep a backup and a way to recover before
using it. Use at your own risk.

## Thanks

To the testers who ran test builds on their own phones and networks and sent debug reports:
the carrier support behind this app comes from their logs.
