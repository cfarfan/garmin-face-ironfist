import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class IronFistWatchFace extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state as Dictionary?) as Void {}
    function onStop(state as Dictionary?) as Void {}
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [ new IronFistView() ];
    }
    function onSettingsChanged() as Void {
        MetricProvider.invalidate(); // units may have changed
        WatchUi.requestUpdate();
    }

    //! The watch's own "Customize" menu for this face (Watch Face > Iron Fist > Customize):
    //! every setting the phone app offers except the title text, plus the build stamp.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var menu = new WatchUi.Menu2({ :title => Rez.Strings.MenuTitle });
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.SetTheme, ThemeArt.NAMES[IronFistView.themeIndex()] as String, :theme, {}));
        var slots = IronFistSettings.SLOTS;
        for (var i = 0; i < slots.size(); i++) {
            var s = slots[i] as Array;
            var key = s[0] as String;
            menu.addItem(new WatchUi.MenuItem(s[1] as ResourceId, IronFistSettings.readingName(IronFistSettings.value(key, s[2] as Number)), key, {}));
        }
        // the metric provider's options: Start steps through each one's choices
        var opts = IronFistSettings.OPTIONS;
        for (var i = 0; i < opts.size(); i++) {
            var o = opts[i] as Array;
            menu.addItem(new WatchUi.MenuItem(o[1] as ResourceId, IronFistSettings.optionText(o), o[0] as String, {}));
        }
        // when this copy was built (tools/build_face.ps1), to tell it apart from older installs
        menu.addItem(new WatchUi.MenuItem(Rez.Strings.BuildLabel, WatchUi.loadResource(Rez.Strings.BuildStamp) as String, :build, {}));
        return [menu, new IronFistSettingsDelegate()];
    }
}

//! What the settings menus need: the reading slots (any slot may show any MetricProvider
//! metric; the top gauge only those that fill a gauge) and the provider's options.
module IronFistSettings {
    //! [setting key, menu label, default metric, the metrics it may show (null: all)]
    const SLOTS = [
        ["TopArc", Rez.Strings.SlotTopGauge, MetricProvider.BATTERY, MetricProvider.GAUGES],
        ["LeftDial", Rez.Strings.SlotLeftDial, MetricProvider.HEART_RATE, null],
        ["RightDial", Rez.Strings.SlotRightDial, MetricProvider.STEPS, null],
        ["TopLeft", Rez.Strings.SlotTopLeft, MetricProvider.ALTITUDE, null],
        ["TopRight", Rez.Strings.SlotTopRight, MetricProvider.CALORIES, null],
        ["BottomLeft", Rez.Strings.SlotBottomLeft, MetricProvider.FLOORS, null],
        ["BottomRight", Rez.Strings.SlotBottomRight, MetricProvider.TEMPERATURE, null]
    ];

    //! [setting key, menu label, default, the values, their names (null: the number itself)]
    const OPTIONS = [
        ["SwimGoal", Rez.Strings.SetSwimGoal, 5000,
            [1000, 2000, 2500, 3000, 4000, 5000, 7500, 10000, 15000, 20000], null],
        ["DistanceUnit", Rez.Strings.SetDistanceUnit, 0, [0, 1, 2, 3, 4],
            [Rez.Strings.UnitAuto, Rez.Strings.UnitYards, Rez.Strings.UnitKilometers, Rez.Strings.UnitMeters, Rez.Strings.UnitMiles]],
        ["FirstDayOfWeek", Rez.Strings.SetFirstDay, 0, [0, 1], [Rez.Strings.DaySunday, Rez.Strings.DayMonday]],
        ["BatteryMode", Rez.Strings.SetBatteryMode, 0, [0, 1], [Rez.Strings.BatteryPercent, Rez.Strings.BatteryDays]],
        ["StatusIcons", Rez.Strings.SetStatusIcons, 1, [1, 0], [Rez.Strings.On, Rez.Strings.Off]]
    ];

    function value(key as String, dflt as Number) as Number {
        var v = Application.Properties.getValue(key);
        return (v instanceof Number && (v as Number) >= 0 && (v as Number) < MetricProvider.COUNT) ? v as Number : dflt;
    }

    function readingName(id as Number) as String {
        return WatchUi.loadResource(MetricProvider.nameOf(id)) as String;
    }

    //! The option entry for a setting key, or null.
    function optionFor(key as String) as Array? {
        for (var i = 0; i < OPTIONS.size(); i++) {
            var o = OPTIONS[i] as Array;
            if ((o[0] as String).equals(key)) { return o; }
        }
        return null;
    }

    //! An option's current value (its default when unset or not one of its values).
    function optionValue(o as Array) as Number {
        var v = Application.Properties.getValue(o[0] as String);
        return (v instanceof Number) ? v as Number : o[2] as Number;
    }

    //! What an option shows in the menu: its value's name, or the number ("5000 m").
    function optionText(o as Array) as String {
        var v = optionValue(o);
        var names = o[4];
        if (names == null) { return v.toString() + " m"; }
        var i = (o[3] as Array).indexOf(v);
        return WatchUi.loadResource((names as Array)[i < 0 ? 0 : i] as ResourceId) as String;
    }

    //! Move an option to its next value (wrapping round) and save it.
    function stepOption(o as Array) as Void {
        var values = o[3] as Array;
        var i = values.indexOf(optionValue(o));
        Application.Properties.setValue(o[0] as String, values[(i + 1) % values.size()] as Number);
        // units may have changed; the activity sums are in metres and re-read by themselves
        // when the week start changes (ActivityHistory.summary), so they are kept
        MetricProvider.invalidate();
    }

    //! The slot entry for a setting key, or null.
    function slotFor(key as String) as Array? {
        for (var i = 0; i < SLOTS.size(); i++) {
            var s = SLOTS[i] as Array;
            if ((s[0] as String).equals(key)) { return s; }
        }
        return null;
    }
}

//! Top settings menu: opens the list for the chosen item.
class IronFistSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :theme) {
            // a live preview of the whole face: Up/Down (or swipe) to browse, Start (or tap) to apply
            var all = [];
            for (var i = 0; i < ThemeArt.NAMES.size(); i++) { all.add(i); }
            var preview = new IronFistPreview("Theme", all, IronFistView.themeIndex());
            WatchUi.pushView(preview, new IronFistPreviewDelegate(preview, item), WatchUi.SLIDE_LEFT);
        } else if (id instanceof String && IronFistSettings.optionFor(id as String) != null) {
            // a metric option (swim goal, units, week start, battery display): Start steps it
            var o = IronFistSettings.optionFor(id as String) as Array;
            IronFistSettings.stepOption(o);
            item.setSubLabel(IronFistSettings.optionText(o));
            WatchUi.requestUpdate();
        } else if (id instanceof String) {
            // a reading slot: the same live preview, with the slot circled
            var s = IronFistSettings.slotFor(id as String);
            if (s == null) { return; }
            var cur = IronFistSettings.value(id as String, s[2] as Number);
            var allowed = s[3];
            if (allowed == null) {
                allowed = [];
                for (var r = 0; r < MetricProvider.COUNT; r++) { (allowed as Array).add(r); }
            }
            var preview = new IronFistPreview(id as String, allowed as Array, cur);
            WatchUi.pushView(preview, new IronFistPreviewDelegate(preview, item), WatchUi.SLIDE_LEFT);
        }
    }
}

//! The Customize menu's live preview: the whole face drawn with the highlighted choice, for the
//! colour theme or for one reading slot (then that slot is circled), with the choice's name and
//! its place in the list along the bottom. Up / Down browse, Start applies, Back leaves.
class IronFistPreview extends WatchUi.View {
    private var _face as IronFistView;
    private var _key as String;         // "Theme" or a slot's setting key
    private var _choices as Array;      // the values to browse
    var index as Number;                // which of them is shown

    function initialize(key as String, choices as Array, current as Number) {
        View.initialize();
        _face = new IronFistView();
        _key = key;
        _choices = choices;
        var i = choices.indexOf(current);
        index = i < 0 ? 0 : i;
    }

    function value() as Number {
        return _choices[index] as Number;
    }

    function isTheme() as Boolean {
        return _key.equals("Theme");
    }

    function key() as String {
        return _key;
    }

    function name() as String {
        return nameOf(value());
    }

    private function nameOf(v as Number) as String {
        return isTheme() ? ThemeArt.NAMES[v] as String : IronFistSettings.readingName(v);
    }

    //! Every choice's name, in browsing order (the simulator lists them beside the watch).
    function choiceNames() as Array {
        var out = [];
        for (var i = 0; i < _choices.size(); i++) {
            out.add(nameOf(_choices[i] as Number));
        }
        return out;
    }

    //! Which of choiceNames() is shown now.
    function choiceIndex() as Number {
        return index;
    }

    private function apply() as Void {
        if (isTheme()) {
            _face.forceTheme = value();
        } else {
            _face.forceSlotKey = _key;
            _face.forceSlotValue = value();
        }
    }

    function onLayout(dc as Graphics.Dc) as Void {
        apply();
        _face.onLayout(dc);
    }

    //! Move through the choices (wrapping around).
    function step(by as Number) as Void {
        var n = _choices.size();
        index = ((index + by) % n + n) % n;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        apply();
        _face.onUpdate(dc);
        var w = dc.getWidth();
        var h = dc.getHeight();
        var s = w / 454.0;
        var accent = ThemeArt.ACCENTS[isTheme() ? value() : IronFistView.themeIndex()] as Number;
        // circle the slot being changed
        if (!isTheme()) {
            var spot = slotSpot(_key);
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawCircle((spot[0] * s).toNumber(), (spot[1] * s).toNumber(), (spot[2] * s).toNumber());
        }
        // label: a dark band near the bottom with the name and the place in the list
        var cx = w / 2;
        var y = (h * 0.79).toNumber();
        var bandH = (h * 0.16).toNumber();
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, y - bandH / 2, w, bandH);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(0, y - bandH / 2, w, y - bandH / 2);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y - bandH / 7, Graphics.FONT_TINY, name(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(0x9AA3AD, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + bandH / 3, Graphics.FONT_XTINY, (index + 1).toString() + " / " + _choices.size().toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // up and down arrows on the right edge: the buttons that browse
        var ax = (w * 0.94).toNumber();
        var a = (w * 0.022).toNumber();
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[ax, h / 2 - 5 * a], [ax - a, h / 2 - 3 * a], [ax + a, h / 2 - 3 * a]]);
        dc.fillPolygon([[ax, h / 2 + 5 * a], [ax - a, h / 2 + 3 * a], [ax + a, h / 2 + 3 * a]]);
    }

    //! Where a slot sits on the 454-pixel design grid: [x, y, circle radius].
    private function slotSpot(key as String) as Array {
        if (key.equals("TopArc")) { return [227, 34, 46]; }
        if (key.equals("LeftDial")) { return [66, 227, 66]; }
        if (key.equals("RightDial")) { return [388, 227, 66]; }
        if (key.equals("TopLeft")) { return [75, 124, 42]; }
        if (key.equals("TopRight")) { return [379, 124, 42]; }
        if (key.equals("BottomLeft")) { return [75, 330, 42]; }
        return [379, 330, 42];
    }
}

//! Up / Down (or swipe) browse, Start (or a tap) applies the shown choice and goes back,
//! Back leaves without changing anything.
class IronFistPreviewDelegate extends WatchUi.BehaviorDelegate {
    private var _view as IronFistPreview;
    private var _parent as WatchUi.MenuItem;

    function initialize(view as IronFistPreview, parent as WatchUi.MenuItem) {
        BehaviorDelegate.initialize();
        _view = view;
        _parent = parent;
    }

    function onNextPage() as Boolean {
        _view.step(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.step(-1);
        return true;
    }

    function onSelect() as Boolean {
        Application.Properties.setValue(_view.key(), _view.value());
        _parent.setSubLabel(_view.name());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
