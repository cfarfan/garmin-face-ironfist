---
name: garmin-amoled-watch-face
description: Build, test and ship Connect IQ (Monkey C) watch faces for Garmin AMOLED watches such as the fēnix 8 — crisp artwork and fonts, a working on-watch Customize menu, data from sensors and activity history, staying inside the 128 KB watch-face memory limit, and an always-on (low power) mode that passes Garmin's AMOLED burn-in rules. Use when creating or fixing a Garmin watch face, especially when it shows "IQ!", looks jagged or blurry on the watch, misses data, or goes blank in always-on mode.
---

# Garmin AMOLED watch faces (Connect IQ)

Everything here was learned building the Iron Fist face (`faces/gauge-field`) for the fēnix 8
(43 mm 416×416, 47 mm 454×454, 47 mm Solar 260×260 MIP) and checking it on the watch, in
Garmin's own simulator and in this repository's simulator. Details and code are in the
reference files next to this one:

- `references/always-on.md` — the AMOLED low-power mode and burn-in rules
- `references/memory.md` — the 128 KB limit, what counts against it, how to measure and cut
- `references/art-and-fonts.md` — crisp bitmaps, fonts, small marks and icons on AMOLED
- `references/data-and-settings.md` — slot-agnostic metrics, activity history, the Customize menu
- `references/testing.md` — Garmin's simulator, this repo's simulator, what each can prove

## The ten rules that cost the most to learn

1. **"IQ!" on the watch means the face crashed.** Run it in Garmin's simulator with
   `monkeydo.bat face.prg <device>` and read its output: it prints the real error
   (`Out Of Memory Error`, `Unexpected Type Error`, ...). Our crash was memory.
2. **A watch face gets 128 KB** on the fēnix 8 (`memoryLimit: 131072` for `watchFace` in
   `%APPDATA%\Garmin\ConnectIQ\Devices\<device>\compiler.json`). Code, data tables, strings and
   every object you create count; bitmaps and fonts loaded with `loadResource` live in the
   separate graphics pool. Garmin's simulator status bar shows `used/limit kB` — keep 15–20 KB
   spare. See `references/memory.md`.
3. **Keep partial transparency.** Bitmaps without `packingFormat="png"` are packed to a palette
   with 1-bit alpha: edges come out jagged ("dented"). Put `packingFormat="png"` on every
   digit, icon and mark. Use `dithering="floyd_steinberg"` only for full-screen gradients.
4. **Don't draw small detail with `fillPolygon` or thin `drawLine`s.** On the watch they come
   out uneven. What stayed sharp: bitmap fonts, PNG-packed bitmaps, and `drawArc`/`drawCircle`
   with `setAntiAlias(true)`. For small repeated marks (a 60-mark seconds ring), pre-render each
   mark per screen size at its exact pixel position and tint it on the watch.
5. **Colour white art on the watch instead of shipping a copy per theme.**
   `dc.drawBitmap2(x, y, bmp, {:tintColor => color})` multiplies the picture by the colour.
   One white icon set replaced 25 themes × 19 icons and fixed our out-of-memory crash.
6. **Always-on on AMOLED:** the watch turns the screen off if more than 10% of pixels are lit
   or any pixel stays lit for more than 3 minutes. Use a separate, ring-free outline background,
   no seconds, and blank every other pixel row, swapping rows each minute. See
   `references/always-on.md`.
7. **The Customize menu only appears when the face implements `getSettingsView()`** and the
   watch has the new build. Put a build stamp in the menu (and show it on the face for the
   first seconds) so you can tell which copy is installed.
8. **Read the whole activity history, a batch per screen update.** Garmin doesn't say what order
   `UserProfile.getUserActivityHistory()` returns; a capped read missed yesterday's swim.
   `startTime` may be counted from the FIT epoch (1989-12-31). Needs the `UserProfile`
   permission. See `references/data-and-settings.md`.
9. **The watchdog is per callback.** Long loops in one `onUpdate` trip "Code Executed Too Long";
   split work across updates.
10. **Measure the work per update.** `garmin-face-sim face.prg --render x.png --frames 10 --profile`
    lists the functions that ran the most instructions. Turning seven letter outlines every
    second was 54% of all work; pre-rendering them per screen size (like the seconds marks) and
    caching per-theme colours cut a full update from ~33,000 to ~13,000 instructions. A face
    can't leak memory into the rest of the watch (its 128 KB is its own; running out crashes the
    face), so "the watch got slow" means too much work per update.
11. **Verify on the device class you ship to.** Our simulator is fast for layout and the burn-in
    numbers; Garmin's simulator is the truth for memory, crashes and real rendering; the watch
    is the truth for sharpness and history data.

## Project layout that worked

```
faces/<face>/
  manifest.xml                     type="watchface", products, permissions
  monkey.jungle                    per-device resource folders (below)
  source/                          View, App (settings menu), MetricProvider, ActivityHistory, generated tables
  resources/                       drawables (SVG), strings, properties/properties.xml, settings/settings.xml
  resources-fenix843mm/ ...        per-size bitmap fonts and pre-rendered marks
  fonts-src/                       the TTFs and their licences (OFL)
tools/                             art generator (node), build script, source packer
examples/                          Rust generators: bitmap fonts, digit SVGs, letter outlines, marks
```

`monkey.jungle`:

```
project.manifest = manifest.xml
fenix843mm.resourcePath = $(fenix843mm.resourcePath);resources-fenix843mm
fenix847mm.resourcePath = $(fenix847mm.resourcePath);resources-fenix847mm
fenix8solar47mm.resourcePath = $(fenix8solar47mm.resourcePath);resources-fenix8solar47mm
```

`manifest.xml` permissions we needed: `SensorHistory` (body battery, stress history) and
`UserProfile` (resting heart rate, VO2 max, activity history). Missing permissions are compile
errors ("Permission 'UserProfile' required"), not runtime ones.

## Build and install

```
monkeyc -o face-fenix843mm.prg -f monkey.jungle -y developer_key -d fenix843mm
```

`tools/build_face.ps1` builds every size, writes `resources/build/build.xml` with a
`BuildStamp` string first (shown in the Customize menu and for 10 s on the face after it
appears), and packs the source zip. Keep the app id in the manifest the same so a new copy
replaces the old one on the watch.

## Workflow for any change

1. Change the source or the generator (never hand-edit generated files: `ThemeArt.mc`,
   `SecSegs.mc`, `WeekMarks.mc`, `themes.xml`, per-device fonts, marks and day letters).
2. Regenerate: `node tools/make_gauge_field_svgs.js`, `cargo run --release --example make_bmfont`
   (and the other `examples/make_*` when their output is involved).
3. Build all sizes (`tools/build_face.ps1`).
4. Render in this simulator (`--render`, `--scale 2`, `--low-power --frames 8` for always-on).
5. Run it in Garmin's simulator: no crash in the `monkeydo` output, memory in the status bar.
6. Install on the watch and check the build stamp in the Customize menu.

## When something looks wrong on the watch

| Symptom | Cause we found | Fix |
| --- | --- | --- |
| "IQ!" instead of the face | crash at start, ours was Out Of Memory | `references/memory.md` |
| Jagged / dented digit or icon edges | palette packing drops partial alpha | `packingFormat="png"` |
| Soft, blurry small text | vector font at small size, `drawRadialText` | bitmap font per size, or pre-rendered |
| Seconds marks uneven or "horrible" | `drawLine`/`fillPolygon` per mark | per-mark PNG at exact pixels + tint |
| Black seam / lines around rings | leftover strokes in the background SVG | remove them in the art, check by sampling pixels |
| Customize menu missing | no `getSettingsView`, or an old copy installed | implement it; check the build stamp |
| Swim/run data "--" or 0 | history read capped, epoch, permission | `references/data-and-settings.md` |
| Screen goes black in always-on | burn-in protection tripped | `references/always-on.md` |
| Temperature shows 26.111111 | weather values are floats | round before printing |
