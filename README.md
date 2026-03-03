# LapTracker - Garmin Connect IQ Data Field

A custom data field for Garmin watches that displays lap times and distances for multiple laps at once. Shows the current in-progress lap plus the most recent completed laps in a scrolling table.

## Features

- Current lap highlighted in blue with live-updating time and distance
- 6+ most recent completed laps visible simultaneously (varies by screen size and field layout)
- Automatically adapts layout for round displays
- Respects device metric/statute distance setting
- Minimal memory footprint — stores hundreds of laps in memory

## Supported Devices

- Forerunner 970, 965
- Fenix 8, 7
- Enduro 3
- Venu 3

(Other Connect IQ 3.2+ round-display devices can be added in `manifest.xml`)

## Screenshot

```
     #     Time      Dist
     5     0:10      0.00    <- current lap (blue)
    ─────────────────────
     4     0:01      1.02
     3     0:01      0.98
     2     0:01      1.01
     1     0:02      1.00
```

## Setup

### Prerequisites

1. **Java JDK 8+** installed
2. **VS Code** with the [Monkey C extension](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c) (optional but recommended)
3. **Connect IQ SDK** — download the [SDK Manager](https://developer.garmin.com/connect-iq/sdk/) and install the latest SDK (8.4.1+)

### Generate a Developer Key

You need a developer key to sign the app. Generate one with:

```bash
openssl genrsa -out /tmp/dev_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER \
  -in /tmp/dev_key.pem \
  -out ~/Library/Application\ Support/Garmin/ConnectIQ/developer_key.der \
  -nocrypt
rm /tmp/dev_key.pem
```

Or in VS Code: Command Palette > "Monkey C: Generate Developer Key"

### Build

Find your SDK bin path (typically `~/Library/Application Support/Garmin/ConnectIQ/Sdks/<version>/bin/` on macOS).

```bash
<SDK_BIN>/monkeyc \
  -d fr970 \
  -f monkey.jungle \
  -o bin/LapTracker.prg \
  -y <path-to-your-developer_key.der> \
  -l 3
```

Replace `fr970` with your target device ID. Use `-l 0` if you want to skip strict type checking.

Or in VS Code: press **F5** to build and launch the simulator.

### Install on Watch

1. Connect your watch via USB
2. Copy `bin/LapTracker.prg` to the `GARMIN/APPS/` folder on the watch
   - **macOS**: Garmin watches use MTP, so use [Android File Transfer](https://www.android.com/filetransfer/) or similar to browse the watch filesystem
   - **Windows/Linux**: The watch should mount as a regular USB drive
3. Eject and disconnect the watch

### Configure on Watch

1. Go to your activity (e.g., Run)
2. Long-press **UP** to edit data screens
3. Add a data screen with **1 Field** layout (recommended for maximum visible laps)
4. Select **LapTracker** from the Connect IQ data fields

## How It Works

The Connect IQ `Activity.Info` API provides cumulative timer and distance values but no per-lap data. LapTracker works around this by:

1. Capturing `timerTime` and `elapsedDistance` from `compute()` (~1Hz)
2. On each `onTimerLap()` callback, computing the delta since the last lap
3. Storing lap times and distances in arrays
4. Rendering the most recent laps that fit on screen, with per-row insets calculated from the circular display geometry

## License

MIT
