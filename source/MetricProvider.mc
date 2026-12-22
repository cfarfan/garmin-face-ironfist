import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.Weather;

//! Slot-agnostic readings for the watch face. Any slot (a dial, a corner, the top gauge) asks
//! for any metric by its id and gets the same answer; this module knows nothing about where or
//! how it is drawn.
//!
//!     var m = MetricProvider.getMetricData(MetricProvider.SWIM_WEEK);
//!     m[:value]     // "3,250" (String, "--" when unavailable)
//!     m[:unit]      // "m" (String, may be empty): shown after the value
//!     m[:label]     // "SWIM WK" (String): a short caption
//!     m[:progress]  // 0.65 (Float 0..1) for arc and bar gauges, or null when it has none
//!     m[:icon]      // :swim (Symbol): which icon to show
//!
//! In a view (see IronFistView.onUpdate):
//!
//!     MetricProvider.beginFrame();                        // once per onUpdate (optional)
//!     var id = Application.Properties.getValue("LeftDial"); // any slot's chosen metric
//!     var m = MetricProvider.getMetricData(id);
//!     drawGauge(dc, x, y, m[:value], m[:unit], m[:progress], iconFor(m[:icon]));
//!
//! Ids are stable (they are stored in the slot settings): never renumber, only add.
//! Settings read here: SwimGoal (metres, default 5000), DistanceUnit (0 auto, 1 yards,
//! 2 kilometres, 3 metres, 4 miles), FirstDayOfWeek (0 Sunday, 1 Monday), BatteryMode
//! (0 percent, 1 days remaining).
module MetricProvider {
    enum {
        STEPS = 0,
        HEART_RATE = 1,
        CALORIES = 2,          // total calories today
        ALTITUDE = 3,
        FLOORS = 4,
        TEMPERATURE = 5,
        DISTANCE = 6,          // distance walked/run today
        ACTIVE_MINUTES = 7,    // intensity minutes this week
        NOTIFICATIONS = 8,
        BATTERY = 9,           // percent, or days remaining (BatteryMode)
        BODY_BATTERY = 10,
        STRESS = 11,
        PRESSURE = 12,
        SWIM_WEEK = 13,        // swim distance this calendar week
        SWIM_7_DAYS = 14,      // swim distance in the last 168 hours
        SWIM_GOAL = 15,        // this week's swim distance against SwimGoal, in percent
        SWIM_LAST = 16,        // distance of the last stored swim
        RUN_WEEK = 17,
        BIKE_WEEK = 18,
        RESTING_HR = 19,
        VO2_MAX = 20,
        BATTERY_DAYS = 21,
        STEP_GOAL = 22,        // steps against the step goal, in percent
        ACTIVE_CALORIES = 23,
        WEATHER_HIGH_LOW = 24,
        SUN_EVENT = 25,        // the next sunrise or sunset
        DATE = 26
    }

    const COUNT = 27;

    //! Menu and settings names, by id.
    const NAMES = [
        Rez.Strings.M0, Rez.Strings.M1, Rez.Strings.M2, Rez.Strings.M3, Rez.Strings.M4,
        Rez.Strings.M5, Rez.Strings.M6, Rez.Strings.M7, Rez.Strings.M8, Rez.Strings.M9,
        Rez.Strings.M10, Rez.Strings.M11, Rez.Strings.M12, Rez.Strings.M13, Rez.Strings.M14,
        Rez.Strings.M15, Rez.Strings.M16, Rez.Strings.M17, Rez.Strings.M18, Rez.Strings.M19,
        Rez.Strings.M20, Rez.Strings.M21, Rez.Strings.M22, Rez.Strings.M23, Rez.Strings.M24,
        Rez.Strings.M25, Rez.Strings.M26
    ];

    //! The metrics that fill a gauge (always give a progress value), for slots that need one.
    const GAUGES = [BATTERY, STEPS, CALORIES, FLOORS, DISTANCE, ACTIVE_MINUTES, BODY_BATTERY, STRESS,
        STEP_GOAL, SWIM_GOAL, SWIM_WEEK, SWIM_7_DAYS, BATTERY_DAYS, ACTIVE_CALORIES];

    // distance units (DistanceUnit setting)
    enum { UNIT_AUTO = 0, UNIT_YARDS = 1, UNIT_KILOMETERS = 2, UNIT_METERS = 3, UNIT_MILES = 4 }

    const NONE = "--";

    // per-frame sensor reads, shared by every slot drawn in one onUpdate
    var _frameAt as Number = -1;
    var _info as ActivityMonitor.Info? = null;
    var _act as Activity.Info? = null;
    var _settings as System.DeviceSettings? = null;

    // readings that change slowly, kept for the current minute instead of read every second
    // (weather, sun times, body battery and the profile cost far more than ActivityMonitor)
    const SLOW = [TEMPERATURE, WEATHER_HIGH_LOW, SUN_EVENT, BODY_BATTERY, RESTING_HR, VO2_MAX];
    var _slow as Dictionary = {};        // metric id -> its reading, for minute _slowAt
    var _slowAt as Number = -1;

    // ------------------------------------------------------------ settings

    function numberSetting(key as String, dflt as Number, lo as Number, hi as Number) as Number {
        var v = Application.Properties.getValue(key);
        if (v instanceof Number && (v as Number) >= lo && (v as Number) <= hi) {
            return v as Number;
        }
        return dflt;
    }

    //! The weekly swim goal in metres (default 5000).
    function swimGoal() as Number { return numberSetting("SwimGoal", 5000, 1, 1000000); }
    //! 0 auto, 1 yards, 2 kilometres, 3 metres, 4 miles.
    function distanceUnit() as Number { return numberSetting("DistanceUnit", UNIT_AUTO, 0, 4); }
    //! 0 Sunday, 1 Monday.
    function firstDayOfWeek() as Number { return numberSetting("FirstDayOfWeek", 0, 0, 1); }
    //! 0 percent, 1 days remaining.
    function batteryMode() as Number { return numberSetting("BatteryMode", 0, 0, 1); }

    // ------------------------------------------------------------ lookup

    //! Read the sensors once for this frame. Optional: getMetricData calls it when the last
    //! read is older than half a second.
    function beginFrame() as Void {
        _info = ActivityMonitor.getInfo();
        _act = Activity.getActivityInfo();
        _settings = System.getDeviceSettings();
        _frameAt = System.getTimer();
        ActivityHistory.newFrame();
    }

    //! The menu name of a metric.
    function nameOf(id as Number) as ResourceId {
        return NAMES[(id >= 0 && id < COUNT) ? id : 0] as ResourceId;
    }

    //! Forget the readings kept for this minute (after a settings change).
    function invalidate() as Void {
        _slow = {};
        _slowAt = -1;
    }

    //! One metric as { :value, :unit, :label, :progress, :icon } (see the module comment).
    //! An unknown id gives steps. The dictionary may be shared: don't change it.
    function getMetricData(metricId as Number) as Dictionary {
        var t = System.getTimer();
        if (_settings == null || _frameAt < 0 || t - _frameAt > 500 || t < _frameAt) {
            beginFrame();
        }
        if (SLOW.indexOf(metricId) < 0) {
            return read(metricId);
        }
        var minute = Time.now().value() / 60;
        if (minute != _slowAt) {
            _slow = {};
            _slowAt = minute;
        }
        var kept = _slow[metricId];
        if (kept != null) {
            return kept as Dictionary;
        }
        var m = read(metricId);
        _slow[metricId] = m;
        return m;
    }

    //! A metric read now (getMetricData without the per-minute cache).
    function read(metricId as Number) as Dictionary {
        var info = _info as ActivityMonitor.Info;
        var settings = _settings as System.DeviceSettings;
        switch (metricId) {
            case HEART_RATE: return heartRate();
            case CALORIES: {
                var c = (info.calories != null) ? info.calories as Number : 0;
                return data(compact(c), "", "KCAL", clamp01(c / 2500.0), :calories);
            }
            case ALTITUDE: {
                if (_act == null || (_act as Activity.Info).altitude == null) { return none("ALT", null, :altitude); }
                var a = (_act as Activity.Info).altitude as Float;
                var metric = settings.elevationUnits == System.UNIT_METRIC;
                return data((metric ? a : a * 3.28084).toNumber().toString(), metric ? "m" : "ft", metric ? "M" : "FT", clamp01(a / 3000.0), :altitude);
            }
            case FLOORS: {
                var f = (info has :floorsClimbed && info.floorsClimbed != null) ? info.floorsClimbed as Number : 0;
                var fg = (info has :floorsClimbedGoal && info.floorsClimbedGoal != null && info.floorsClimbedGoal > 0) ? info.floorsClimbedGoal as Number : 10;
                return data(f.toString(), "", "FLOORS", clamp01(f.toFloat() / fg), :floors);
            }
            case TEMPERATURE: return temperature(settings);
            case DISTANCE: {
                var cm = (info.distance != null) ? info.distance as Number : 0;
                var d = formatDistance(cm / 100.0, false, settings);
                return data(d[0] as String, d[1] as String, (d[1] as String).toUpper(), clamp01(cm / 1000000.0), :distance);
            }
            case ACTIVE_MINUTES: {
                var am = 0;
                if (info has :activeMinutesWeek && info.activeMinutesWeek != null) {
                    am = (info.activeMinutesWeek as ActivityMonitor.ActiveMinutes).total as Number;
                }
                var ag = (info has :activeMinutesWeekGoal && info.activeMinutesWeekGoal != null && info.activeMinutesWeekGoal > 0) ? info.activeMinutesWeekGoal as Number : 150;
                return data(am.toString(), "", "ACTIVE", clamp01(am.toFloat() / ag), :active);
            }
            case NOTIFICATIONS: {
                var n = settings.notificationCount;
                return data(n.toString(), "", "NOTIF", clamp01(n / 10.0), :notifications);
            }
            case BATTERY: return battery(batteryMode() == 1);
            case BATTERY_DAYS: return battery(true);
            case BODY_BATTERY: {
                var bb = bodyBattery();
                return bb >= 0 ? data(bb.toString(), "", "BODY", clamp01(bb / 100.0), :bodyBattery) : none("BODY", 0.0, :bodyBattery);
            }
            case STRESS: {
                var st = (info has :stressScore && info.stressScore != null) ? info.stressScore as Number : -1;
                return st >= 0 ? data(st.toString(), "", "STRESS", clamp01(st / 100.0), :stress) : none("STRESS", 0.0, :stress);
            }
            case PRESSURE: {
                if (_act == null || (_act as Activity.Info).ambientPressure == null) { return none("HPA", null, :pressure); }
                var p = ((_act as Activity.Info).ambientPressure as Float) / 100.0;
                return data(p.toNumber().toString(), "hPa", "HPA", clamp01((p - 950.0) / 100.0), :pressure);
            }
            case SWIM_WEEK: return history(:swimWeek, "SWIM WK", true, :swim, settings);
            case SWIM_7_DAYS: return history(:swim7Days, "SWIM 7D", true, :swim, settings);
            case SWIM_LAST: return history(:lastSwim, "LAST SWIM", true, :swim, settings);
            case RUN_WEEK: return history(:runWeek, "RUN WK", false, :run, settings);
            case BIKE_WEEK: return history(:bikeWeek, "BIKE WK", false, :bike, settings);
            case SWIM_GOAL: {
                var h = ActivityHistory.summary(firstDayOfWeek());
                if (h == null) { return none("SWIM GOAL", 0.0, :swim); }
                var pct = (h[:swimWeek] as Float) / swimGoal();
                var shown = pct > 1.0 ? 100 : (pct * 100.0 + 0.5).toNumber(); // 0..100 %
                return data(shown.toString() + "%", "", "SWIM GOAL", clamp01(pct), :swim);
            }
            case RESTING_HR: return restingHeartRate();
            case VO2_MAX: return vo2Max();
            case STEP_GOAL: {
                var s = (info.steps != null) ? info.steps as Number : 0;
                var g = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal as Number : 10000;
                return data(((s * 100) / g).toString() + "%", "", "GOAL", clamp01(s.toFloat() / g), :steps);
            }
            case ACTIVE_CALORIES: return activeCalories(info);
            case WEATHER_HIGH_LOW: return highLow(settings);
            case SUN_EVENT: return sunEvent(settings);
            case DATE: {
                var d = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
                return data((d.day_of_week as String).toUpper() + " " + (d.day as Number).toString(), "", "DATE", null, :calendar);
            }
            default: {
                var s = (info.steps != null) ? info.steps as Number : 0;
                var g = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal as Number : 10000;
                return data(compact(s), "", "STEPS", clamp01(s.toFloat() / g), :steps);
            }
        }
    }

    // ------------------------------------------------------------ the metrics

    function heartRate() as Dictionary {
        var hr = (_act != null && (_act as Activity.Info).currentHeartRate != null) ? (_act as Activity.Info).currentHeartRate as Number : 0;
        if (hr <= 0) {
            // between readings: the latest stored sample
            if (ActivityMonitor has :getHeartRateHistory) {
                var it = ActivityMonitor.getHeartRateHistory(1, true);
                var s = (it != null) ? it.next() : null;
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    hr = s.heartRate as Number;
                }
            }
        }
        return hr > 0 ? data(hr.toString(), "", "BPM", clamp01((hr - 40) / 140.0), :heart) : none("BPM", 0.0, :heart);
    }

    function restingHeartRate() as Dictionary {
        var p = UserProfile.getProfile();
        var r = null;
        if (p != null) {
            if (p has :restingHeartRate && p.restingHeartRate != null && p.restingHeartRate > 0) {
                r = p.restingHeartRate;
            } else if (p has :averageRestingHeartRate && p.averageRestingHeartRate != null && p.averageRestingHeartRate > 0) {
                r = p.averageRestingHeartRate;
            }
        }
        return r != null ? data((r as Number).toString(), "", "RHR", clamp01(((r as Number) - 30) / 70.0), :heart) : none("RHR", null, :heart);
    }

    function vo2Max() as Dictionary {
        var p = UserProfile.getProfile();
        var v = null;
        if (p != null) {
            if (p has :vo2maxRunning && p.vo2maxRunning != null && p.vo2maxRunning > 0) {
                v = p.vo2maxRunning;
            } else if (p has :vo2maxCycling && p.vo2maxCycling != null && p.vo2maxCycling > 0) {
                v = p.vo2maxCycling;
            }
        }
        return v != null ? data((v as Number).toString(), "", "VO2", null, :vo2) : none("VO2", null, :vo2);
    }

    //! Battery as a percentage, or as days remaining (watches that estimate it, API 3.3+).
    function battery(days as Boolean) as Dictionary {
        var stats = System.getSystemStats();
        var pct = stats.battery;
        if (days) {
            if (stats has :batteryInDays && stats.batteryInDays != null) {
                var d = (stats.batteryInDays as Numeric).toFloat();
                return data((d + 0.5).toNumber().toString(), "d", "DAYS", clamp01(pct / 100.0), :battery);
            }
            return none("DAYS", clamp01(pct / 100.0), :battery);
        }
        return data(pct.toNumber().toString() + "%", "", "BATT", clamp01(pct / 100.0), :battery);
    }

    //! The latest body battery value (0..100), or -1 when the watch has none.
    function bodyBattery() as Number {
        if ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory)) {
            var it = Toybox.SensorHistory.getBodyBatteryHistory({ :period => 1 });
            if (it != null) {
                var s = it.next();
                if (s != null && s.data != null) {
                    return (s.data as Numeric).toNumber();
                }
            }
        }
        return -1;
    }

    function weather() as Weather.CurrentConditions? {
        return (Toybox has :Weather) ? Weather.getCurrentConditions() : null;
    }

    //! A Celsius value in the watch's temperature unit, rounded ("26°").
    function degrees(c as Numeric, settings as System.DeviceSettings) as String {
        var f = c.toFloat();
        var shown = settings.temperatureUnits != System.UNIT_METRIC ? f * 9.0 / 5.0 + 32.0 : f;
        return (shown + (shown < 0 ? -0.5 : 0.5)).toNumber().toString() + "°";
    }

    function temperature(settings as System.DeviceSettings) as Dictionary {
        var cond = weather();
        if (cond != null && cond.temperature != null) {
            var tc = (cond.temperature as Numeric).toFloat();
            return data(degrees(tc, settings), "", "TEMP", clamp01((tc + 10.0) / 50.0), :temperature);
        }
        return none("TEMP", 0.0, :temperature);
    }

    function highLow(settings as System.DeviceSettings) as Dictionary {
        var cond = weather();
        if (cond != null && cond.highTemperature != null && cond.lowTemperature != null) {
            return data(degrees(cond.highTemperature as Numeric, settings) + "/" + degrees(cond.lowTemperature as Numeric, settings), "", "HI/LO", null, :temperature);
        }
        return none("HI/LO", null, :temperature);
    }

    //! Calories burnt above the resting rate today: the total minus the share of the day's
    //! basal rate (Mifflin-St Jeor, from the user profile) that has passed.
    function activeCalories(info as ActivityMonitor.Info) as Dictionary {
        if (info.calories == null) { return none("ACTIVE KCAL", 0.0, :calories); }
        var total = info.calories as Number;
        var p = UserProfile.getProfile();
        if (p == null || p.weight == null || p.height == null || p.birthYear == null) {
            return none("ACTIVE KCAL", 0.0, :calories);
        }
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var age = (now.year as Number) - (p.birthYear as Number);
        var bmr = 10.0 * (p.weight as Number) / 1000.0 + 6.25 * (p.height as Number) - 5.0 * age;
        bmr += (p.gender == UserProfile.GENDER_MALE) ? 5.0 : -161.0;
        var dayShare = ((now.hour as Number) * 3600 + (now.min as Number) * 60 + (now.sec as Number)) / 86400.0;
        var active = total - (bmr * dayShare).toNumber();
        if (active < 0) { active = 0; }
        return data(compact(active), "", "ACTIVE KCAL", clamp01(active / 1000.0), :calories);
    }

    //! The next sunrise or sunset (Weather.getSunrise/getSunset, API 3.3+) at the watch's last
    //! known position.
    function sunEvent(settings as System.DeviceSettings) as Dictionary {
        if (!(Toybox has :Weather) || !(Weather has :getSunrise) || !(Weather has :getSunset)) {
            return none("SUN", null, :sun);
        }
        var loc = null;
        if (_act != null && (_act as Activity.Info).currentLocation != null) {
            loc = (_act as Activity.Info).currentLocation;
        } else {
            var cond = weather();
            if (cond != null && cond.observationLocationPosition != null) {
                loc = cond.observationLocationPosition;
            }
        }
        if (loc == null) { return none("SUN", null, :sun); }
        var now = Time.now();
        var rise = Weather.getSunrise(loc as Position.Location, now);
        var set = Weather.getSunset(loc as Position.Location, now);
        var label = "SUNRISE";
        var when = null;
        if (rise != null && now.lessThan(rise)) {
            when = rise;
        } else if (set != null && now.lessThan(set)) {
            when = set;
            label = "SUNSET";
        } else {
            when = Weather.getSunrise(loc as Position.Location, now.add(new Time.Duration(Gregorian.SECONDS_PER_DAY)));
        }
        if (when == null) { return none(label, null, :sun); }
        var g = Gregorian.info(when, Time.FORMAT_SHORT);
        var h = g.hour as Number;
        var unit = "";
        if (!settings.is24Hour) {
            unit = h < 12 ? "am" : "pm";
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return data(h.toString() + ":" + (g.min as Number).format("%02d"), unit, label, null, :sun);
    }

    //! A distance from the activity history (swims in pool units, runs and rides in road units).
    function history(key as Symbol, label as String, pool as Boolean, icon as Symbol, settings as System.DeviceSettings) as Dictionary {
        var h = ActivityHistory.summary(firstDayOfWeek());
        var gauge = (key == :swimWeek || key == :swim7Days);
        if (h == null || h[key] == null) { return none(label, gauge ? 0.0 : null, icon); }
        var meters = h[key] as Float;
        var d = formatDistance(meters, pool, settings);
        return data(d[0] as String, d[1] as String, label, gauge ? clamp01(meters / swimGoal()) : null, icon);
    }

    // ------------------------------------------------------------ formatting

    //! [value, unit] for a distance in metres. Auto: pool distances in metres or yards, road
    //! distances in kilometres or miles, following the watch's distance units.
    function formatDistance(meters as Float, pool as Boolean, settings as System.DeviceSettings) as Array {
        var u = distanceUnit();
        if (u == UNIT_AUTO) {
            var metric = settings.distanceUnits == System.UNIT_METRIC;
            u = pool ? (metric ? UNIT_METERS : UNIT_YARDS) : (metric ? UNIT_KILOMETERS : UNIT_MILES);
        }
        switch (u) {
            case UNIT_YARDS: return [compact((meters / 0.9144 + 0.5).toNumber()), "yd"];
            case UNIT_METERS: return [compact((meters + 0.5).toNumber()), "m"];
            case UNIT_MILES: return [longDistance(meters / 1609.344), "mi"];
            default: return [longDistance(meters / 1000.0), "km"];
        }
    }

    //! Kilometres or miles: two decimals under 10, one under 100, whole above.
    function longDistance(v as Float) as String {
        if (v < 10.0) { return v.format("%.2f"); }
        if (v < 100.0) { return v.format("%.1f"); }
        return v.toNumber().toString();
    }

    //! 1,234 and 123k.
    function compact(n as Number) as String {
        if (n > 99999) { return (n / 1000).toString() + "k"; }
        if (n >= 1000) { return (n / 1000).toString() + "," + (n % 1000).format("%03d"); }
        return n.toString();
    }

    function clamp01(f as Float) as Float {
        return f < 0.0 ? 0.0 : (f > 1.0 ? 1.0 : f);
    }

    function data(value as String, unit as String, label as String, progress as Float?, icon as Symbol) as Dictionary {
        return { :value => value, :unit => unit, :label => label, :progress => progress, :icon => icon };
    }

    function none(label as String, progress as Float?, icon as Symbol) as Dictionary {
        return data(NONE, "", label, progress, icon);
    }
}
