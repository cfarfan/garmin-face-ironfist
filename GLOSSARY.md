# Iron Fist Garmin Watch Face

The watch face runtime, complication pipeline, and visual layout replicating and expanding the Garmin Fēnix 8 Iron Grit instrument cluster.

## Platform & Runtime

**Watch Face**:
The primary clock screen application executing within the Garmin Connect IQ runtime on wearable devices.
_Avoid_: App, widget, skin

**Customize Menu**:
The face's settings screen on the watch itself (Watch Face > Iron Fist > Customize), with a live preview of the whole dial while browsing themes and slot metrics.
_Avoid_: Watch settings, on-device settings, config screen

**Low-Power Mode**:
The power-saving display state entered when the user's wrist drops: the face redraws once a minute. On AMOLED displays it shows the Always-On Look; on MIP displays the full face without seconds.
_Avoid_: Sleep mode, standby, dim mode, ambient mode

**Always-On Look**:
The white outline version of the dial drawn in Low-Power Mode on burn-in screens, with alternate pixel rows dark and a small shift each minute.
_Avoid_: AOD skin, dim face, night mode

## Dial Geometry

**Hourglass Column**:
The central vertical column housing the stacked hour and minute displays within a chamfered enclosure.
_Avoid_: Center box, time rectangle, middle pod

**Progress Gauge**:
The curved segmented arc spanning the upper rim of the dial that illuminates to indicate goal or metric completion.
_Avoid_: Top bar, progress bar, curved battery bar

**Subdial**:
An instrument pod containing a numerical metric, icon, and label positioned within the dial tiers.
_Avoid_: Widget, slot box, complication box

**Bronze Tier**:
The horizontal middle band of instrument pods flanking the hourglass column.
_Avoid_: Middle tier, side blocks, brown tier

**Slate Wings**:
The outer instrument pod chamfers positioned at the diagonal corners of the dial.
_Avoid_: Corner pods, wing pods, diagonal blocks

**Seconds Pod**:
The circular subdial at the 6 o'clock position displaying elapsed seconds.
_Avoid_: Lower circle, bottom complication, seconds circle

**Weekday Track**:
The concentric curved scale along the bottom bezel rim displaying day-of-week abbreviations.
_Avoid_: Week bar, day ring, calendar arc

**LED Segment**:
A discrete illuminated block within an arc gauge rendered in either an active or dimmed state based on metric threshold progress.
_Avoid_: Gauge tick, progress slice, arc point

## Complications & Metrics

**Complication Slot**:
A designated geometric coordinate area on the dial that renders telemetry from an assigned metric provider.
_Avoid_: Data field, metric position, widget placeholder

**Metric Provider**:
A data aggregation engine supplying formatted text, icons, and progress fractions to any complication slot.
_Avoid_: Data field manager, telemetry source, complication service

**Historical Activity Aggregator**:
The telemetry engine querying past workout sessions from user activity history to compute multi-day distance totals.
_Avoid_: Activity monitor, history plugin, workout cache

**Calendar Week Distance**:
Sport distance aggregated from the start of the current week (Monday or Sunday per user setting) to the present moment.
_Avoid_: Week-to-date distance, calendar distance, weekly total

**Rolling Week Distance**:
Sport distance aggregated over the exact preceding 168-hour trailing window.
_Avoid_: 7-day distance, rolling distance, trailing week

**Activity Target**:
The user-defined weekly distance or fitness goal used to scale the progress gauge.
_Avoid_: Goal quota, target metric, exercise objective

## Visual Styling & Typography

**Theme**:
One of the 25 colour palettes with its own background and digit artwork (`ThemeArt.mc`), in a filled style with shading or a line style with outlines on black.
_Avoid_: Preset, skin, color scheme

**Quantico**:
The typeface of every number except the big time digits, rendered into per-watch bitmap fonts.
_Avoid_: OCR font, number font, small font

**Rajdhani**:
The typeface of the big hour and minute digits (as artwork), the date and the small labels.
_Avoid_: Time font, primary font, tall font
