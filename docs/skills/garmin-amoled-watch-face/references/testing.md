# Testing

## Garmin's simulator (the truth for crashes and memory)

```
%APPDATA%\Garmin\ConnectIQ\Sdks\<sdk>\bin\simulator.exe        (start once)
monkeydo.bat face-fenix843mm.prg fenix843mm > out.txt            (load the face)
```

- The output file shows crashes (`Error: Out Of Memory Error`, stack, "Encountered an app crash").
- The status bar shows memory used / limit.
- Settings → Trigger App Settings opens the face's Customize menu.
- A window capture (PrintWindow on the simulator window) gives screenshots; the watch is drawn
  scaled down, so judge sharpness on the device.
- **Pressing the watch's buttons from a script**: the buttons are click areas on the watch
  picture, listed in `%APPDATA%\Garmin\ConnectIQ\Devices\<device>\simulator.json` → `keys`
  (`enter`, `up`, `down`, `esc` with `location` x/y/width/height in picture pixels). Post
  `WM_LBUTTONDOWN`/`WM_LBUTTONUP` (lParam = y<<16 | x) to the simulator's `panel` child window at
  the centre of an area; keyboard events don't move a custom view. Open the face's Customize menu
  with Settings → Trigger App Settings (UI Automation can press that menu item).
- Menu commands can also be sent directly: find the item's id with GetMenu/GetSubMenu/
  GetMenuString on the simulator's main window and post `WM_COMMAND` with it (more reliable
  than UI Automation's expand, which fails at times).
- Measured for Iron Fist (fēnix 8 43 mm), before → after packing pictures into sheets: face
  100–104 → 51.4 KB, Customize menu 107 → 56.4 KB, live theme preview 116.5 → 59.8 KB of
  123.9 KB — the preview is the peak to watch.
- Check new drawing calls in Garmin's simulator, not only here: `drawBitmap2`'s `:bitmapX`
  area is drawn at x + bitmapX (this repo's simulator now does the same).
- We found no simple menu toggle for always-on mode; use this repo's simulator for burn-in.

## This repository's simulator (fast layout, settings and burn-in checks)

```
garmin-face-sim face.prg --device fenix843mm --render out.png --time 10:10:00 --scale 2
    --set NAME=VALUE        battery, steps, hr, notifications, phone=false, or any face property
    --frames N              N updates (with --low-power: N minutes, burn-in counted)
    --low-power             always-on mode
    --menu 0,choose:7,select  open Customize, pick item 0, show choice 7, press Start
    --dump                  program sections (code/data sizes)
    --profile               the face functions that ran the most instructions (with --render)
```

The JSON report has `crash`, `console`, `not_simulated`, `lit_percent`, `burn_in`, `work`
(instructions in the last update and the most in any one), `profile`, and the menu
screens. The window shows the face, the Customize menu with its choices, and the burn-in
figures in low-power mode. It renders SVG and fonts itself, so treat it as close, not exact:
confirm crashes and memory in Garmin's simulator and sharpness on the watch.

## Checklist before handing a build over

- [ ] All sizes build; build stamp updated.
- [ ] Garmin simulator: no crash, memory ≥ 15 KB below the limit.
- [ ] Renders checked for every theme you touched, and the always-on view.
- [ ] Always-on: `most_lit_percent` ≤ 10, `longest_lit_minutes` ≤ 3 over ≥ 8 minutes.
- [ ] Settings: phone settings list every option; Customize menu items and previews work.
- [ ] Data slots show `"--"` (not a crash) with sensors missing.
- [ ] Work per update checked with `--profile`; memory in Garmin's simulator flat over minutes (no leak).
