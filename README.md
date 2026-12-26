# ElectronDiet

[简体中文](README.zh-CN.md) · macOS 12+ · SwiftUI + AppKit · libproc + SQLite

Find which Electron apps keep using CPU after you switch away. The menu bar shows their combined CPU. Open the dashboard for process counts, live RSS, 24-hour CPU time rankings and ten-minute trends. Monitoring runs locally without elevated privileges, shell commands or third-party dependencies.

## Build and run

With the macOS SDK and Swift compiler installed, run the following from the repository root.

```sh
./test.sh
./build.sh
open build/ElectronDiet.app
```

Run `./package.sh` to test, build and verify a DMG and ZIP for the current architecture. Builds are ad-hoc signed and not notarized. Tested on Intel macOS 12.7.6 with Swift 5.7.2.

## Reading the numbers

- Allow two samples for CPU. For each matching PID and start time, the monitor divides the change in user and system CPU time by elapsed uptime. 100% means one logical core. Short-lived processes between polls can be missed.
- The window samples every 5 seconds. Minimizing, hiding or closing it switches to 15 seconds. Use the ED menu to reopen, pause or quit. Rescan after installing or removing apps.
- The chart shows total usage in ten-minute buckets. Ranking uses CPU seconds, so 10% for 10 minutes equals 60 CPU seconds. Mean CPU and RSS are weighted by measured time. History refreshes about once a minute. Missing intervals are excluded.
- Background means the app was not frontmost at either endpoint. It can still be doing useful work. The 5% background CPU flag requires 5 minutes of background observations. The 1 GiB flag uses mean RSS. Summed RSS can count shared pages repeatedly. Both flags suggest experiments, not automatic actions.
- Discovery checks /Applications and ~/Applications for Electron Framework.framework. Renamed frameworks, inaccessible processes, external helpers and other installation paths can be missed.

## Privacy

The rolling history stores bundle paths and aggregate measurements in `~/Library/Application Support/ElectronDiet/history.sqlite`. Rows older than 24 hours are pruned on history refresh while running. The trash button clears records after confirmation. The Markdown report includes application names and metrics, without full paths. Review app names before sharing. ElectronDiet never suspends or terminates monitored apps.
