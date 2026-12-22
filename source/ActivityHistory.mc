import Toybox.Activity;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;

//! Sums of the watch's recent activities (UserProfile.getUserActivityHistory, API 3.3+) for the
//! metric provider: swim, run and bike distance this calendar week and over the last 7 days, and
//! the last swim.
//!
//! Garmin doesn't say in which order the history comes (a long history may list the oldest
//! first), so every stored activity is read. To stay well inside the watch's time limit for one
//! screen update, the history is read BATCH activities per update, carrying on at the next
//! update until it's done; then the sums are kept for five minutes (CACHE_SECONDS) and read
//! again after that, or at once when the week start changes. Until the first full read the
//! sums are null (the face shows "--").
//!
//! All distances are in metres. summary() returns null on watches without activity history.
module ActivityHistory {
    const CACHE_SECONDS = 300;
    const BATCH = 100;                   // activities read per screen update
    const MAX_ACTIVITIES = 5000;         // a safety stop for a history that never ends
    const GARMIN_EPOCH_OFFSET = 631065600; // 1989-12-31, the start of FIT time, in Unix seconds

    var _summary as Dictionary? = null;
    var _readAt as Number = 0;           // Time.now().value() when the last full read ended
    var _weekStart as Number = -1;       // the first-day-of-week setting the sums are for

    // a read in progress
    var _it = null;                      // the history iterator, or null
    var _sums as Array? = null;          // [swimWeek, swim7, runWeek, bikeWeek, lastSwim, lastSwimAt, count]
    var _readFirstDay as Number = -1;
    var _readNow as Number = 0;
    var _batchDone as Boolean = false;   // a batch was read in this screen update

    //! The sums: :swimWeek, :swim7Days, :runWeek, :bikeWeek (Float metres), :lastSwim (Float
    //! metres or null when no swim is stored). Null when the watch keeps no activity history,
    //! or until the first read has finished.
    //! firstDay: 0 = weeks start on Sunday, 1 = on Monday.
    function summary(firstDay as Number) as Dictionary? {
        var now = Time.now().value();
        var fresh = _summary != null && firstDay == _weekStart && now - _readAt >= 0 && now - _readAt < CACHE_SECONDS;
        if (fresh) {
            return _summary;
        }
        if (firstDay != _weekStart && _it == null) {
            _summary = null; // sums for another week start: don't show them
        }
        step(now, firstDay);
        return _summary;
    }

    //! A new screen update has begun: the history may be read one more batch.
    function newFrame() as Void {
        _batchDone = false;
    }

    //! Forget the cached sums (e.g. after the week-start setting changes).
    function invalidate() as Void {
        _summary = null;
        _it = null;
        _sums = null;
    }

    //! Unix seconds of local midnight starting the current calendar week.
    function weekStart(firstDay as Number) as Number {
        var today = Time.today();
        var dow = (Gregorian.info(today, Time.FORMAT_SHORT).day_of_week as Number) - 1; // 0 = Sunday
        var back = (dow - firstDay + 7) % 7;
        return today.value() - back * Gregorian.SECONDS_PER_DAY;
    }

    //! Read the next batch of the history (starting a read when none is going on); at its end,
    //! publish the sums.
    function step(now as Number, firstDay as Number) as Void {
        // one batch per screen update, however many slots ask (newFrame() starts an update)
        if (_batchDone) {
            return;
        }
        _batchDone = true;
        if (_it == null || _readFirstDay != firstDay) {
            if (!(Toybox has :UserProfile) || !(UserProfile has :getUserActivityHistory)) {
                return;
            }
            _it = UserProfile.getUserActivityHistory();
            if (_it == null) {
                return;
            }
            _sums = [0.0, 0.0, 0.0, 0.0, null, -1, 0];
            _readFirstDay = firstDay;
            _readNow = now;
        }
        var sums = _sums as Array;
        var week = weekStart(firstDay);
        var rolling = _readNow - 7 * Gregorian.SECONDS_PER_DAY;
        for (var i = 0; i < BATCH; i++) {
            var act = (_it as UserProfile.UserActivityHistoryIterator).next();
            if (act == null || (sums[6] as Number) >= MAX_ACTIVITIES) {
                // the whole history is read
                _summary = {
                    :swimWeek => sums[0] as Float,
                    :swim7Days => sums[1] as Float,
                    :runWeek => sums[2] as Float,
                    :bikeWeek => sums[3] as Float,
                    :lastSwim => sums[4]
                };
                _readAt = now;
                _weekStart = firstDay;
                _it = null;
                _sums = null;
                return;
            }
            sums[6] = (sums[6] as Number) + 1;
            add(sums, act, week, rolling);
        }
    }

    function add(sums as Array, act as UserProfile.UserActivity, week as Number, rolling as Number) as Void {
        var at = startOf(act, _readNow);
        var meters = (act.distance != null) ? (act.distance as Numeric).toFloat() : 0.0;
        var sport = act.type;
        if (at < 0 || meters <= 0.0 || sport == null) {
            return;
        }
        if (sport == Activity.SPORT_SWIMMING) {
            if (at >= week) { sums[0] = (sums[0] as Float) + meters; }
            if (at >= rolling) { sums[1] = (sums[1] as Float) + meters; }
            if (at > (sums[5] as Number)) {
                sums[5] = at;
                sums[4] = meters;
            }
        } else if (sport == Activity.SPORT_RUNNING) {
            if (at >= week) { sums[2] = (sums[2] as Float) + meters; }
        } else if (sport == Activity.SPORT_CYCLING) {
            if (at >= week) { sums[3] = (sums[3] as Float) + meters; }
        }
    }

    //! An activity's start in Unix seconds, or -1. Some watches report it counted from the FIT
    //! epoch (1989-12-31) instead of 1970: such a value lies years in the past, and moving it by
    //! the epoch difference puts it within the last few years, so it is corrected.
    function startOf(act as UserProfile.UserActivity, now as Number) as Number {
        var t = act.startTime;
        if (t == null) { return -1; }
        var v = (t as Time.Moment).value();
        var fiveYears = 5 * 365 * Gregorian.SECONDS_PER_DAY;
        if (v < now - fiveYears && v + GARMIN_EPOCH_OFFSET <= now + Gregorian.SECONDS_PER_DAY) {
            v += GARMIN_EPOCH_OFFSET;
        }
        return v;
    }
}
