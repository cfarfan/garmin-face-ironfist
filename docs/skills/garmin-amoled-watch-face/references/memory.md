# Memory: the 128 KB watch-face limit

## Know the limit

`%APPDATA%\Garmin\ConnectIQ\Devices\<device>\compiler.json` → `appTypes` → `watchFace` →
`memoryLimit`. fēnix 8 43/47 mm: **131072 bytes**. Garmin's simulator shows the live figure in
its status bar (e.g. `98.4/123.9kB`).

## Symptom

The watch shows an "IQ!" icon instead of the face. In Garmin's simulator `monkeydo` prints:

```
Error: Out Of Memory Error
Details: Failed invoking <symbol>
Encountered an app crash.
```

## What counts

- **Code** and **data** sections of the .prg (this repo's `garmin-face-sim face.prg --dump`
  lists sections: `C0DEBABE` code, `DA7ABABE` data). Ours went 44 KB → 29 KB code and
  17.6 → 12.8 KB data after the fixes below.
- Module-level `const` arrays (built when the app starts), every object, dictionary and array
  you allocate, `BitmapResource`/font *handles*.
- **Not** the pixels of bitmaps and fonts from `loadResource` on API 4+ devices: they go to the
  graphics pool. So a big background picture is cheap; a big generated table is not.

## What blew it up

A generated `ThemeArt.ids(theme)` with a `case` per theme listing 40 `Rez.Drawables.*` ids
(background, 10 minute digits, 19 icons, 10 hour digits) × 25 themes, plus a few new modules.

## What fixed it

1. **One white icon set, tinted on the watch** (`drawBitmap2` with `:tintColor`) instead of a
   recoloured copy per theme: removed 24 × 19 resource ids from code and hundreds of resources.
2. **Shared defaults return null**: themes that use the shared silver hours return `null` and the
   face loads the default list itself.
3. **Delete dead code and generated data** (unused letter outlines, helper functions).
4. **Load on demand, one at a time**: the header's small icon is loaded only when its metric
   changes; the 100+ notification bubble only when needed; always-on art only while asleep.
5. **Drop the old set before loading the next** (`_bg = null; _mins = [];` then load) so two
   theme sets are never alive together.
6. **Share theme-independent fonts and pictures between copies of the face.** The Customize
   preview creates a second view; keep fonts, icons and marks in a module (`FaceShared`) so the
   second copy reuses them instead of loading its own set. Remove fonts nothing draws with.

7. **Pack small pictures into sheets.** Every loaded picture costs about 300 bytes of the face's
   memory on its own (Garmin's File → View Memory shows an object, a dictionary and a weak
   reference per BitmapResource), whatever its size. Iron Fist had 60 seconds marks, 19 icons,
   2 × 10 digits and 7 day letters loaded: about 108 pictures. Putting each set side by side in
   one picture and cutting the needed part out when drawing took the face from ~100 KB to
   51 KB, the Customize menu from 107 to 56 KB and the theme preview from 116.5 to 60 KB.

   ```monkeyc
   // x, y place the WHOLE sheet's top-left corner; only the chosen area is drawn,
   // where it sits in the sheet. So subtract the area's offset to put it at (px, py):
   dc.drawBitmap2(px - bx, py - by, sheet, {
       :bitmapX => bx, :bitmapY => by, :bitmapWidth => cw, :bitmapHeight => ch,
       :tintColor => colour });
   ```

   Give every picture a transparent margin in its cell. For SVG sheets scaled to the screen,
   cell edges fall between pixels: round them (`x0 = (i * sheetW + n / 2) / n`) and clip each
   picture to its own box in the sheet so a shadow never spills into the next cell. Generated
   ids (`id="grad"`) must be made unique per picture inside one sheet.

## Habit

After any feature, run the face in Garmin's simulator and note the status-bar figure next to the
build stamp. Keep ≥ 15 KB free for peaks (settings preview, activity-history reads, dictionaries
built during `onUpdate`).
