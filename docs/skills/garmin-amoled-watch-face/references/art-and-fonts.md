# Crisp art and fonts on AMOLED

## Bitmaps from SVG

- Size art to the screen with `scaleX/scaleY` percentages and `scaleRelativeTo="screen"`; one
  SVG then fits 416, 454 and 260 px screens.
- **`packingFormat="png"`** on digits, icons and marks keeps 8-bit alpha. Without it the
  compiler packs to a palette with on/off transparency and the anti-aliased edges become steps.
- `dithering="floyd_steinberg"` for full-screen gradient backgrounds (no banding);
  `dithering="none"` for flat outline art.
- Leftover strokes in background SVGs show as dark seams around dials; find them by sampling
  pixel colours outward from the dial centre in a rendered screenshot, then delete them from the
  SVG (we removed track rings, shadow arcs and a chamfer rim this way).

## Fonts

- **Big time digits**: SVG pictures generated from a TTF outline (Rajdhani SemiBold), one per
  digit, with gradient and shadow — sharper and more controllable than system fonts.
- **Numbers and labels**: AngelCode BMFont (`.fnt` + PNG sheet) rendered from the TTF **per
  screen size** into `resources-<device>/fonts` (`examples/make_bmfont.rs`), declared with
  `antialias="true"`. Include only the characters you use (digits, `,.%°-:/+`, capitals).
- Vector fonts (`Graphics.getVectorFont`) and `drawRadialText` look soft at small sizes.
- Centre text on a line by its capitals, not the font box:
  `top = y - getFontAscent(font) + capHeight / 2` with `drawText(..., TEXT_JUSTIFY_CENTER)`.
- Licences: ship the OFL text with the TTFs; a font with a Reserved Font Name (Quantico) must be
  renamed when modified/subset (we call the sheets "GaugeNumbers").

## Small repeated marks (seconds ring)

What we tried, in order:
1. `drawLine` per mark with pen width — uneven thickness by angle.
2. `fillPolygon` wedges — rough on the watch ("horrible").
3. `drawArc` segments — even, acceptable.
4. **Pre-rendered PNG per mark per screen size** (`examples/make_sec_segments.rs`): each mark
   rasterised with 16×16 supersampling at its exact pixel spot; positions stored as a string
   resource `"x,y,x,y,..."`; drawn with `drawBitmap2(x, y, mark, {:tintColor => colour})`.
   Sharpest result, and the colour still follows the theme and the elapsed seconds.

## Icons

One white/grey icon set (dark details black) tinted with the theme accent. Tinting multiplies,
so white → accent, grey → darker accent, black stays black. Two-colour gradients are lost —
acceptable for the memory saved.

## Themes

A generator (`tools/make_gauge_field_svgs.js`) derives each theme from the base art by turning
the hue of warm colours (keeping lightness and saturation), optionally recolouring the cool
panels, or writing line-style art (outlines on black). It also writes `ThemeArt.mc` with the
colours and resource ids, so the face code never lists theme files.
