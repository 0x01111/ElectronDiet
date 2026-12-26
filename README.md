# ElectronDiet

[English](README.md) | [简体中文](README.zh-CN.md)

[![CI](https://github.com/0x01111/ElectronDiet/actions/workflows/ci.yml/badge.svg)](https://github.com/0x01111/ElectronDiet/actions/workflows/ci.yml)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue.svg)](#compatibility)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

Find which Electron apps keep using CPU after you switch away. The menu bar shows their combined CPU usage (`ED`), and the dashboard groups main and helper processes by app with live RSS, 24-hour CPU-time rankings, and ten-minute usage trends.

Everything runs locally with **no elevated privileges, shell commands, network requests, or third-party dependencies**.

---

## Quick Start

### Option A: Download Prebuilt Release
1. Download the `.dmg` or `.zip` for your Mac architecture from [GitHub Releases](https://github.com/0x01111/ElectronDiet/releases).
2. Open the DMG and drag **`ElectronDiet.app`** into **Applications**.
3. Launch **`ElectronDiet.app`**. If macOS Gatekeeper warns on first open because builds are ad-hoc signed, right-click **`ElectronDiet.app`** → **Open**.

### Option B: Build & Install from Source
Requirements: macOS 12+ with the macOS SDK and Swift compiler (Xcode Command Line Tools: `xcode-select --install`).

```sh
git clone https://github.com/0x01111/ElectronDiet.git
cd ElectronDiet
./test.sh
./build.sh
cp -R build/ElectronDiet.app /Applications/
open /Applications/ElectronDiet.app
```

Run `./package.sh` to test, build, and verify a DMG, ZIP, and SHA-256 checksum for the current architecture in `build/`.

---

## How to Use

1. **Wait for two samples**: Launch the app and allow two polling intervals before reading CPU values. `—` indicates no valid interval has been collected yet. Click **Rescan** after installing or removing apps (existing history is preserved).
2. **Switch away and observe**: Use your Mac normally. An interval is counted as **background** only when the app was not frontmost at either endpoint. Background sync, calls, and media playback legitimately use CPU.
3. **Read the 24-hour ranking**: Apps are ranked by cumulative **CPU seconds** (e.g., 100% of one core for 1 minute, or 10% for 10 minutes, both equal 60 CPU seconds). Mean CPU and RSS are weighted by measured time. History refreshes roughly once per minute.
4. **Review flagged apps**:
   - **5% background CPU** flag requires at least 5 minutes of background observations.
   - **1 GiB RSS** flag uses mean RSS (summed RSS can count shared pages more than once).
   - Flags are suggestions for testing (such as closing idle windows), never automatic actions. ElectronDiet never suspends or terminates other apps.
5. **Sampling rates & menu bar controls**:
   - Dashboard open: samples every **5 seconds**.
   - Minimized, hidden, or closed: samples every **15 seconds**.
   - Click **ED** in the menu bar to reopen the dashboard, pause/resume sampling, or quit.

---

## Reading the Numbers & Limitations

- **CPU scale**: Calculated per matching PID and start time as `(Δuser + Δsystem) / Δelapsed`. **100% = 1 logical core.**
- **Discovery scope**: Scans `/Applications` and `~/Applications` for `Electron Framework.framework`. Renamed frameworks, external helpers, inaccessible processes, other install paths, or short-lived processes between polls can be missed.
- **Baselines**: The first sample, resuming from pause, and waking from sleep require a fresh CPU baseline. Missing intervals are excluded from history.

---

## Privacy & Uninstall

- Rolling history stores bundle paths and aggregate measurements in:
  `~/Library/Application Support/ElectronDiet/history.sqlite`
- Rows older than 24 hours are pruned during history refresh while the app is running.
- Click the **trash** button inside the app to clear history after confirmation.
- Exported Markdown reports include app names and metrics without full paths; review app names before sharing.
- **Uninstall**: Quit ElectronDiet from the menu bar, remove `/Applications/ElectronDiet.app`, and optionally delete `~/Library/Application Support/ElectronDiet`.

---

## Compatibility

- Requires **macOS 12+**.
- Tested on Intel macOS 12.7.6 with Swift 5.7.2.
- Builds are ad-hoc signed and not notarized.

## License

[MIT](LICENSE)
