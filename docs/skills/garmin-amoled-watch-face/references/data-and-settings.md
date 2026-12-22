# Data and settings

## Slot-agnostic metrics

`MetricProvider.getMetricData(id)` returns `{ :value, :unit, :label, :progress, :icon }` for any
of 27 metric ids; every slot (dials, corners, top gauge and its header) stores an id and asks.
Ids are stored in settings — never renumber, only add. Call `beginFrame()` once per `onUpdate`
so all slots share one read of `ActivityMonitor.getInfo()`, `Activity.getActivityInfo()` and
`System.getDeviceSettings()`. Show `"--"` whenever a source is null.

Notes per source:
- Heart rate: `Activity.Info.currentHeartRate`, falling back to the newest
  `ActivityMonitor.getHeartRateHistory(1, true)` sample (skip `INVALID_HR_SAMPLE`).
- Body battery / stress history: `SensorHistory` (permission `SensorHistory`).
- Resting HR, VO2 max, weight/height/birth year: `UserProfile.getProfile()` (permission `UserProfile`).
- Weather temperatures are floats (26.111111 after a °F conversion): round before printing.
- Sunrise/sunset: `Weather.getSunrise/getSunset(location, moment)` with
  `Activity.Info.currentLocation` or the weather's `observationLocationPosition`.
- Battery days: `System.getSystemStats().batteryInDays` (API 3.3+).
- Phone link and notifications: `DeviceSettings.phoneConnected`, `notificationCount`.

## Activity history (swim / run / bike totals)

`UserProfile.getUserActivityHistory()` (API 3.3+, permission `UserProfile`) returns an iterator
of `UserActivity { type, distance (m), startTime, duration }`.

- **Order is undocumented**; a long history may come oldest first. A read capped at 200 items
  missed the user's swim from yesterday. Read everything.
- **Spread the read over screen updates** (100 activities per `onUpdate`, a flag reset by
  `beginFrame()`), keep the iterator between updates, publish the sums when it ends, then cache
  them for 5 minutes. Until the first read ends, show `"--"`.
- **`startTime` may be counted from the FIT epoch** (1989-12-31 = Unix 631065600). If a value is
  more than 5 years old but adding the offset puts it before now, add the offset.
- Week start (Sunday/Monday) from a setting; "this week" = since local midnight of that day,
  "last 7 days" = the last 168 hours.

## The on-watch Customize menu

- Implement `AppBase.getSettingsView()` returning `[Menu2, Menu2InputDelegate]`. Without it the
  watch only offers Apply/Delete for the face.
- Live previews: from the menu, push a custom `View` that owns a new instance of the face view,
  forces the chosen theme or slot, and draws a label band; a `BehaviorDelegate` maps
  Up/Down (`onPreviousPage/onNextPage`) to browse, Start (`onSelect`) to save
  (`Application.Properties.setValue`) and `popView`, Back to cancel.
- Simple options (units, week start, battery display) can just step through their values on
  Start and update the item's sub-label.
- Phone settings: `resources/properties/properties.xml` (ids, defaults) and
  `resources/settings/settings.xml` (list entries with `@Strings` names).
- If Customize doesn't show up on the watch, check the build stamp first: an older copy was
  still installed.

## Watchdog

The watch stops a callback that runs too long ("Watchdog Tripped Error - Code Executed Too
Long"). Keep each `onUpdate` bounded; spread big jobs (history reads) across updates.
