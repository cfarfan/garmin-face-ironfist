# ⚡ IRON FIST // Garmin Fēnix 8 Watch Face

> **"If you like to gamble, I tell you I'm your man... You win some, lose some, all the same to me."**  
> *Dedicated to Motörhead, rock 'n' roll, and athletes everywhere.*

[![Garmin Connect IQ](https://img.shields.io/badge/Garmin-Connect%20IQ%204.2%2B-007cc3.svg)](https://developer.garmin.com/connect-iq/)
[![Compatible Devices](https://img.shields.io/badge/Fēnix%208-AMOLED%20%26%20Solar-e5a93c.svg)](https://www.garmin.com)
[![Motörhead Tribute](https://img.shields.io/badge/Motörhead-Iron%20Fist%201982-dc2626.svg)](https://imotorhead.com)
[![Universal Complications](https://img.shields.io/badge/Complications-25%2B%20Metrics-06b6d4.svg)](#-supported-complication-slots)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)

---

## 🎸 Why "Iron Fist"?

Garmin's native **"Iron Grit"** watch face on the **fēnix 8** has one of the best tactical instrument aesthetics ever created: the curved segmented progress gauge, the 60-second perimeter ticks, and the balanced subdial arrangement. 

However, **stock Iron Grit has a critical flaw**: its complications are severely restricted. Athletes and users cannot track custom weekly training goals or desired multi-sport metrics directly on the dial, forcing them to dig through widgets or use cluttered third-party faces.

**Iron Fist** delivers:
1. **Total Complication Versatility**: Any slot can display any metric (25+ available).
2. **Multi-Sport Activity Tracking**: Built-in calculation of multi-day activity distance (calendar week or rolling 7 days) parsed directly from `UserProfile.getUserActivityHistory()`.
3. **Motörhead Rock Aesthetics**: Handcrafted themes honoring Lemmy Kilmister's discography—*Iron Fist* (1982), *Ace of Spades*, *Overkill*, *Bomber*, and *Snaggletooth Warpig*.
4. **Touch Complications**: Tapping any subdial on your touchscreen fēnix 8 triggers `Complications.exitTo()` to immediately launch that metric's native glance.
5. **Official SDK Simulator**: Test with pixel-perfect native Garmin Connect IQ simulator rendering on any target device.

---

## 🏃 Activity Tracking Deep Dive

Garmin's `ActivityMonitor` only aggregates today's total steps and calories, completely ignoring past sport-specific totals. **Iron Fist** resolves this by implementing a dedicated historical activity engine:

- **Weekly Distance**: Computes total distance logged from Monday 00:00 (or Sunday depending on watch settings) to right now.
- **Rolling 7-Day Mode**: Optional mode tracking the exact trailing 168-hour window.
- **Custom Activity Target**: Set your personal weekly goal (e.g. 5,000m, 10km, or custom yardage).
- **Progress Gauge**: The top curved segmented arc automatically illuminates proportionally to your goal completion.
- **Flexible Units**: Automatic device matching or manual override to **Meters (`m`)**, **Kilometers (`km`)**, **Yards (`yd`)**, or **Miles (`mi`)**.
- **Battery-Friendly Smart Caching**: History is cached for 5 minutes, preventing battery drain while keeping data fresh.

---

## 🎨 Motörhead Rock Presets

| Theme Preset | Visual Identity | Color Palette |
| :--- | :--- | :--- |
| **Iron Fist (1982)** *(Default)* | Motörhead classic heavy brass & crimson | `#e5a93c` Burnished Gold, `#dc2626` Blood Red, Bone White |
| **Ace of Spades** | Monochrome steel & cold chrome | `#e2e8f0` Polished Titanium, `#ffffff` Diamond White, Deep Red |
| **Overkill** | High-voltage electric rock | `#06b6d4` Electric Cyan, `#3b82f6` Cobalt Blue Neon |
| **Bomber** | Aviation cockpit tactical instrumentation | `#f59e0b` Cockpit Amber, `#84cc16` Radar OD Green |
| **Snaggletooth Warpig** | Heavy metal aggression | `#ef4444` Crimson Red, `#71717a` Forged Iron |
| **Stock Iron Grit** | Garmin fēnix 8 factory look | `#ff7a00` Safety Orange, `#00a8e8` Technical Cyan |

---

## 🗂️ Project Architecture

```
garmin-face-ironfist/
├── manifest.xml                     # Connect IQ App manifest (Permissions, minApiLevel, Fenix 8 products)
├── monkey.jungle                    # Connect IQ Jungle build configuration
├── developer_key                    # RSA Developer Signing Key
├── build_prg.bat                    # Compiles .prg with official Connect IQ monkeyc
├── run_sim.bat                      # Runs watch face in official Garmin Connect IQ simulator
├── README.md                        # Documentation & setup guide
│
├── source/                          # Connect IQ Monkey C Source Code
│   ├── IronFistApp.mc               # App lifecycle, entry point
│   └── IronFistView.mc              # Watch face render engine and layout
│
└── resources/                       # Garmin Watch Face Resources
    ├── drawables/
    │   ├── drawables.xml            # Vector / bitmap icon definitions
    │   └── launcher_icon.png        # Watch face launcher icon
    ├── layouts/
    │   └── layout.xml               # Base layout resource
    ├── settings/
    │   ├── properties.xml           # Connect IQ properties definitions
    │   └── settings.xml             # Garmin Connect user configuration UI
    └── strings/
        └── strings.xml              # Labels & descriptions
```

---

## 🚀 Running in Official Garmin Connect IQ Simulator

Launch the watch face in the official Garmin Connect IQ SDK simulator:

```cmd
# Run default device (fenix843mm)
run_sim.bat

# Or run a specific device (fenix847mm, fenix851mm, etc.)
run_sim.bat fenix847mm
```

`run_sim.bat` automatically:
1. Builds the PRG using `build_prg.bat` and the official Garmin `monkeyc` compiler.
2. Checks if Garmin `simulator.exe` is running (starts it if needed).
3. Executes `monkeydo.bat` to push and run the app live in the official simulator window.

---

## ⌚ Building & Sideloading to Physical Garmin Watch

### Prerequisites
1. Install the [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/).
2. Ensure `monkeyc` is in your system PATH.
3. Generate or supply your developer key (`developer_key.der`).

### Build Command
```bash
# Build PRG for Garmin Fenix 8 47mm AMOLED
monkeyc -d fenix847mm \
        -f monkey.jungle \
        -o bin/IronFist.prg \
        -y /path/to/developer_key.der
```

### Sideloading via USB
1. Connect your Garmin fēnix 8 via USB cable to your computer.
2. Open the watch drive in File Explorer.
3. Copy `bin/IronFist.prg` into the `GARMIN/APPS` folder on the watch.
4. Safely disconnect the watch. Select **Iron Fist** from the watch face selector menu!

---

## ⚙️ Supported Complication Slots

| Slot Name | Default Assignment | Alternative Options |
| :--- | :--- | :--- |
| **Top Segmented Arc** | **Battery %** | Activity Goal %, Daily Step Goal %, Body Battery, Stress |
| **Upper-Left Subdial** | **Altitude** | Weekly Distance, Heart Rate, Steps, Run Dist, Bike Dist, Weather |
| **Upper-Right Subdial** | **VO2 Max** | Live Heart Rate, Resting HR, Battery Days, Body Battery, Stress |
| **Lower-Left Subdial** | **Barometer** | Daily Steps, Step Goal %, Distance, Active Minutes, Floors |
| **Lower-Right Subdial** | **Live Heart Rate** | Battery %, Weather High/Low, Sunset, Notifications |
| **Bottom-Center Subdial** | **Body Battery** | Stress, Weekly Distance, Active Calories, Altitude, Barometer |

---

## 📜 License & Credits

* Licensed under the **GNU General Public License v3.0 or later** (`GPL-3.0-or-later`). See [LICENSE](LICENSE) for the full text.
* Dedicated to the legacy of **Ian "Lemmy" Kilmister** & **Motörhead** (1975–2015).
* Inspired by Garmin International's Fēnix 8 design language.
