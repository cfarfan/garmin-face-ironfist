# Connect IQ Store listing

Text and checklist for the store page. The upload itself happens at
<https://apps.garmin.com/developer/upload> (signed in with a Garmin developer account).

## Upload checklist

1. `./build.sh --export` → `bin/IronFist.iq` (signed with `~/.garmin/developer_key.der`).
   Back that key up: every later update must be signed with the same key.
2. App type: **Watch face**. Upload `bin/IronFist.iq`.
3. Title: **Iron Fist**
4. Paste the description and "What's new" below.
5. Screenshots: `docs/screenshots/hero.png`, `theme-cyan.png`, `theme-line-white.png`,
   `always-on.png`, `solar.png`, `solar-sleep.png`.
6. Category: Watch Faces. Price: free (or set up Garmin's merchant program first).
7. Source / support URL: https://github.com/cfarfan/garmin-face-ironfist
8. Submit for review (Garmin's review usually takes a few days).

## Description

Iron Fist is a tactical instrument-panel watch face for the fēnix 8: a segmented gauge along
the rim, stacked hours and minutes, two side dials, four corner readings and a seconds pod.

Every slot is yours to choose. Seven slots (the top gauge, two dials and four corners) each
take any of 27 metrics: steps, heart rate, resting heart rate, body battery, stress, VO2 max,
calories, active calories, floors, active minutes, distance, altitude, pressure, temperature,
weather high/low, sunrise/sunset, battery (percent or days), notifications, date, and weekly
sport distance.

Weekly sport distance: swim, run and ride totals for this week (Sunday or Monday start) or
the last 7 days, read from your activity history, plus a weekly swim goal on the gauge.

• 25 colour themes, filled or line style
• Customize on the watch with a live preview, or from Garmin Connect
• Units: automatic, metres, yards, kilometres or miles
• AMOLED-safe always-on mode; the Solar keeps the full face, with the date in the seconds pod while asleep

Permissions: "User profile" reads your activity history (weekly distances), resting heart rate
and VO2 max; "Sensor history" reads body battery. Nothing leaves the watch.

Free and open source (GPL-3.0): https://github.com/cfarfan/garmin-face-ironfist
Not affiliated with Garmin.

## What's new (1.0)

First release: 25 themes, 27 metrics in 7 slots, weekly swim/run/ride distance.
