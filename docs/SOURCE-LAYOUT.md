# Iron Fist — Connect IQ watch face source

The Iron Fist fēnix 8 watch face (43 mm, 47 mm, 47 mm Solar) in Monkey C: stacked hours and minutes,
two side dials, four corner readings, a top gauge, a seconds ring and 20 colour themes.

## Build

1. Install the Connect IQ SDK and a developer key.
2. From this folder:

   ```
   monkeyc -o iron-fist-fenix843mm.prg -f monkey.jungle -y <developer_key> -d fenix843mm
   ```

   (`generators/build_face.ps1` builds all three sizes and stamps the build time into the
   face's Customize menu.)

## Layout of the source

| Path | What it is |
| --- | --- |
| `source/IronFistView.mc` | Drawing: time, dials, corners, top gauge, seconds ring, week |
| `source/IronFistWatchFace.mc` | The app, the on-watch Customize menu and its live preview |
| `source/MetricProvider.mc` | **Slot-agnostic metrics**: any slot can show any metric |
| `source/ActivityHistory.mc` | Swim/run/bike sums from the activity history (5-minute cache) |
| `source/ThemeArt.mc`, `source/SecSegs.mc`, `source/WeekMarks.mc` | Generated tables (themes, seconds marks, day letters) |
| `resources/properties/properties.xml` | Settings values and defaults |
| `resources/settings/settings.xml` | Phone (Garmin Connect) settings screens |
| `resources/strings/strings.xml` | Names of metrics, options and themes |
| `resources-<watch>/` | Per-size fonts and seconds-ring marks |
| `fonts-src/` | Quantico and Rajdhani (SIL Open Font License) |
| `generators/` | Scripts that make the art, fonts and tables |

## Metric provider

`MetricProvider` knows nothing about layout. Each slot stores a metric id (see the enum in
`MetricProvider.mc`); the view asks for that id and draws what comes back:

```monkeyc
function onUpdate(dc as Dc) as Void {
    MetricProvider.beginFrame(); // read the sensors once for this frame (optional)

    // any complication slot: read its chosen metric id from the settings
    var id = Application.Properties.getValue("LeftDial") as Number;
    var m = MetricProvider.getMetricData(id);

    var value = m[:value] as String;      // "3,250", or "--" when unavailable
    var unit = m[:unit] as String;        // "m", "km", "yd", "mi", "d", "hPa" or ""
    var label = m[:label] as String;      // "SWIM WK"
    var progress = m[:progress];          // Float 0..1 for gauges, or null
    var icon = m[:icon] as Symbol;        // :swim, :heart, :battery, ...

    drawDial(dc, x, y, value, unit, progress == null ? 0.0 : progress, iconBitmapFor(icon));
}
```

Metrics: steps, heart rate, calories, altitude, floors, temperature, distance, active
minutes (week), notifications, battery, body battery, stress, pressure, swim this week,
swim last 7 days, swim goal %, last swim, run this week, ride this week, resting heart rate,
VO2 max, battery days left, step goal %, active calories, weather high/low, next
sunrise/sunset, date.

Options (`properties.xml`, phone settings and the watch's Customize menu):

| Property | Values | Default |
| --- | --- | --- |
| `SwimGoal` | weekly swim goal in metres | 5000 |
| `DistanceUnit` | 0 auto, 1 yards, 2 kilometres, 3 metres, 4 miles | 0 |
| `FirstDayOfWeek` | 0 Sunday, 1 Monday | 0 |
| `BatteryMode` | 0 percent, 1 days remaining | 0 |

Activity history needs the `UserProfile` permission (in `manifest.xml`) and API 3.3+; on
older watches those metrics show `--`.
