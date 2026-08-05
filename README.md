# SystemStress

A small SwiftUI iOS app for stress-testing your own iPhone: it saturates CPU,
memory, and GPU on demand so you can observe real device behavior under load
(thermal throttling, low-memory handling, background/foreground limits,
battery drain).

Stock iOS doesn't allow arbitrary shell scripts to run on-device, so this is
packaged as an app you build and run from Xcode instead.

## What it stresses

- **CPU** — spins up worker threads (configurable count, defaults to the
  device's active core count) running tight floating-point loops.
- **Memory** — allocates and touches memory in 25 MB chunks up to a
  configurable target, capped at 60% of the device's physical RAM.
- **GPU** — renders a computationally heavy fragment shader continuously via
  Metal (`SystemStress/StressShader.metal`).

Each resource can be toggled independently, with live readouts (app memory
footprint, thermal state, Low Power Mode, active core count) and a single
**Stop All** button.

## Building and running

1. Open `SystemStress.xcodeproj` in Xcode (15+).
2. Select the `SystemStress` target, pick your iPhone as the run destination.
3. In the target's **Signing & Capabilities** tab, set your personal team
   under Signing (the project ships with no team configured).
4. Build and run (⌘R). On first launch you'll need to trust the developer
   certificate on-device via Settings → General → VPN & Device Management.

## Safety notes

- This is meant to run for short, deliberate test sessions — expect the
  device to get hot and the battery to drain quickly while it's active.
- If the memory target is pushed high enough, iOS will terminate the app
  (jetsam) rather than let it exceed the system's memory limit. That's
  expected OS behavior, not a bug.
- Disk I/O stress was intentionally left out to avoid unnecessary flash wear.
- Always use **Stop All** (or just close the app) when you're done testing.
