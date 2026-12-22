# Connect IQ Store listing

Live: https://apps.garmin.com/apps/362f6fe9-2071-47dc-b533-4182163a1c2d (approved, version 1.0.0)

Text and checklist for the store page. Upload at <https://apps.garmin.com/en-US/developer/upload>,
signed in with your Garmin account.

## Upload checklist

1. `./build.sh --export` makes `bin/IronFist.iq`, signed with `~/.garmin/developer_key.der`.
   Back that key up: every later update must be signed with the same key.
2. Upload `bin/IronFist.iq`. The store validates it first (signature, and that the manifest's
   products match the package).
3. Once it validates, fill in the listing:
   - Title: **Iron Fist**
   - Version: **1.0.0** (each later upload needs a higher one)
   - Description and "What's new": paste from below. Plain text only: no emoji or
     unusual symbols, which have made uploads fail for other developers.
   - Screen images (max 5, each under 150 KB), in order, from `docs/store/screens/`:
     `hero.jpg`, `theme-cyan.jpg`, `solar-sleep.jpg`, `always-on.jpg`, `theme-line-neon.jpg`
   - Hero image (optional, exactly 1440x720, JPG/GIF/PNG, max 2048 KB):
     `docs/store/hero-1440x720.jpg`
   - Cover image (500x500, under 300 KB): `docs/store/cover-500x500.jpg`
   - Category: Digital (no subcategories). Collects user data: No. Monetization: No.
   - Limits on the form: title 50 characters, description and "What's new" 4000 each.
   - Source / support URL: https://github.com/cfarfan/garmin-face-ironfist
4. Submit. While Garmin reviews it the app is hidden from the store, but you can preview it and
   download it to your own watch to test. Garmin emails you when it is approved.

## Description

<!-- one paragraph per line, so it pastes into the store form without breaks -->

Iron Fist is a tactical instrument-panel watch face for the fenix 8: a segmented gauge along the rim, stacked hours and minutes, two side dials, four corner readings and a seconds pod.

Every slot is yours to choose. Seven slots (the top gauge, two dials and four corners) each take any of 27 metrics: steps, heart rate, resting heart rate, body battery, stress, VO2 max, calories, active calories, floors, active minutes, distance, altitude, pressure, temperature, weather high/low, sunrise/sunset, battery (percent or days), notifications, date, and weekly sport distance.

Weekly sport distance: swim, run and ride totals for this week (Sunday or Monday start) or the last 7 days, read from your activity history, plus a weekly swim goal on the gauge.

- 25 colour themes, filled or line style
- Customize on the watch with a live preview, or from Garmin Connect
- Units: automatic, metres, yards, kilometres or miles
- AMOLED-safe always-on mode; the Solar keeps the full face, with the date in the seconds pod while asleep

Permissions: "User profile" reads your activity history (weekly distances), resting heart rate and VO2 max; "Sensor history" reads body battery. Nothing leaves the watch.

Free and open source (GPL-3.0): https://github.com/cfarfan/garmin-face-ironfist Not affiliated with Garmin.

## What's new (1.0)

First release: 25 themes, 27 metrics in 7 slots, weekly swim/run/ride distance.
