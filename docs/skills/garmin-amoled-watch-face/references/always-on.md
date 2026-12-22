# Always-on (low power) mode on AMOLED

## Garmin's rule

From the SDK FAQ "How Do I Make a Watch Face for AMOLED Products": burn-in protection is active
when a Connect IQ watch face is in the foreground and the system is in sleep (always-on) mode.
**If more than 10% of the screen pixels are on, or any pixel is on for longer than 3 minutes,
the system shuts off the screen.** A pixel counts as on for any colour except pure black.

The face learns about the mode through `onEnterSleep()` / `onExitSleep()`; while asleep,
`onUpdate` runs once a minute (`onPartialUpdate` may run every second if you implement it — we
don't in always-on).

## What passed (Iron Fist: 6% lit at most, no pixel lit more than 1 minute in a row)

1. **Its own background bitmap**: only the panel outlines in white, no rings, no filled panels
   (`dial_bg_aod.svg`, written by the art generator with `lineBackground(white, white, false)`).
   Erasing rings by drawing black circles over a shared background nicks the lines they touch —
   make a dedicated picture instead.
2. **Outlined digits** (the Line White theme's set: a wide stroke under a black fill of the same
   glyph, so overlapping parts like the foot of a "1" leave no inner line).
3. **No seconds** and nothing that only makes sense with them (the seconds pod was removed and
   the date set as one line, "NOV 17", where it was).
4. **White icons are fine** with the row mask below (people found numbers without icons
   confusing); draw them tinted white.
5. **Every other pixel row blanked, swapping each minute** — the step that guarantees the
   3-minute rule for any shape (text, icons, lines) and halves the lit share:

   ```monkeyc
   if (dc has :setAntiAlias) { dc.setAntiAlias(false); }   // exact 1-px rows
   dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
   dc.setPenWidth(1);
   for (var y = minute % 2; y < dc.getHeight(); y += 2) {
       dc.drawLine(0, y, w, y);
   }
   if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
   ```

   On the watch this reads as slightly dimmer lines; in a 2× zoomed screenshot it looks striped.
6. **Shift the whole picture a few pixels each minute** in a square (we use ±3 px:
   (-3,-3), (3,-3), (-3,3), (3,3) by `minute % 4`) to spread wear. Shifting alone was NOT enough:
   dense text keeps some pixels lit at every offset (different letters land on the same pixel),
   which is why step 5 exists.
7. **Load the always-on art only while asleep** and drop it in `onExitSleep()`.

## What failed

- Thin outlines + text with only a 6 px shift: 15% lit and a pixel lit all 8 test minutes.
- Filled battery level bar, filled panels, seconds ring: too many lit pixels.

## Measuring

This repo's simulator, headless:

```
garmin-face-sim face.prg --device fenix843mm --render aod.png --time 10:10:00 --low-power --frames 8
```

Each frame is the next minute; the JSON has
`"burn_in": {"most_lit_percent", "longest_lit_minutes", "longest_lit_pixel": [x, y]}` and
`"burn_in_warning"`. In the window, turn on "Low power" and read "Lit pixels" and "Longest a
pixel stayed lit". `longest_lit_pixel` points at the culprit when it fails.
