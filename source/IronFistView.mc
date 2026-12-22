import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

//! Iron Fist, laid out after the person's own Iron Fist design (its background and
//! digit artwork and its positions, all on a 454-pixel grid scaled to the screen):
//! a segmented gauge along the top edge, a battery header, stacked silver hours and
//! coral minutes, orange corner readings, hollow side dials with progress rings, and a
//! seconds ring with the date beside it and the week along the bottom edge.
//! Each reading slot is chosen in the face's settings. Low power: dim time only.
//! Kept device-safe: only fonts the watch has, artwork scaled by the compiler.
class IronFistView extends WatchUi.WatchFace {
    private var _sleeping as Boolean = false;
    //! AMOLED: the screen must be kept dim while asleep (always-on look). MIP screens (fenix 8
    //! Solar) are asleep most of the time and need no protection: they keep the full face.
    private var _burnIn as Boolean = false;
    //! a theme to draw instead of the chosen one (the Customize menu's theme preview), or -1
    var forceTheme as Number = -1;
    //! a reading slot to draw with another reading (the Customize menu's preview), or null
    var forceSlotKey as String? = null;
    var forceSlotValue as Number = 0;

    private var _fSmall as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_TINY;   // date
    private var _fTitle as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_TINY;   // the title under the header
    private var _fWeek as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_XTINY;   // week letters
    // Number fonts: Quantico Regular (SIL OFL) as custom bitmap fonts, one set per watch size: L corners and
    // seconds, M dial values, S date and battery. Hours and minutes stay as artwork.
    private var _ocrL = Graphics.FONT_SMALL;
    private var _ocrM = Graphics.FONT_SMALL;
    private var _ocrH = Graphics.FONT_XTINY;   // the header under the top gauge (20% over S)
    private var _hdrIcon as BitmapResource? = null; // the header's small icon, and which one it is
    private var _hdrIconIdx as Number = -1;
    private var _numC = Graphics.FONT_SMALL;   // corner values (20% smaller than L)
    private var _fUnit as Graphics.VectorFont or Graphics.FontDefinition = Graphics.FONT_XTINY; // corner units
    private var _fDate = Graphics.FONT_TINY; // month and day: Rajdhani Regular bitmap font
    private var _fLabel = Graphics.FONT_XTINY; // "SEC": Rajdhani SemiBold bitmap font

    private var _bg as BitmapResource?;
    private var _hours as BitmapResource? = null; // the theme's hour digits 0-9 in one sheet
    private var _mins as BitmapResource? = null;  // and its minute digits
    private var _icons as BitmapResource? = null; // every icon in one sheet (white, tinted when drawn)
    private var _secMarks as BitmapResource? = null; // the 60 seconds-ring marks in one sheet (white, tinted when drawn)
    private var _secPos as Array = [];     // their top-left corners x0, y0, x1, y1, ..., then the sheet's cell width and height
    private var _weekMarks as BitmapResource? = null; // the 7 day letters in one sheet (white, tinted when drawn)
    private var _weekPos as Array = [];    // their top-left corners, then the sheet's cell width and height
    private var _weekFirst as Number = -1;  // the week start they are drawn for (0 Sunday, 1 Monday)
    private var _canTint as Boolean = false; // the watch can draw tinted pictures (drawBitmap2)
    private var _edgeShade as BitmapResource? = null; // the rim shadow over the top gauge

    // theme colours (Iron Fist palettes): 0 orange, 1 cyan
    private var _theme as Number = -1;
    private var ACCENT as Number = 0xFF5500;
    private var ACCENT2 as Number = 0xFF5500; // second colour of two-colour gradients
    private var _line as Boolean = false;     // line style: outlines on black, no shadows
    private var _text1 as Number = 0xFF5500;  // corner numbers: upper pair
    private var _text2 as Number = 0xFF5500;  // corner numbers: lower pair
    private var _dashed as Boolean = false;   // side dials' rings as dashes
    private var _arcCols as Array = [];       // top-gauge segment colours (per theme)
    private var _arcDim as Number = 0;        // its unlit segments
    private var _secCols as Array = [];       // seconds-ring mark colours (per theme)
    // status icons beside the title (white, tinted with the accent)
    private var _statBt as BitmapResource?;
    private var _statBtOff as BitmapResource?;
    private var _statMsg as BitmapResource?;
    private var _statMsgWide as BitmapResource? = null; // loaded only for 100+ notifications
    private const SUBTEXT = 0x94A3B8;
    private const WEEKDAY = 0x8898A8;
    private const SEC_TRACK = 0x1A222C;
    //! the seconds ring's track while asleep on a MIP screen: SEC_TRACK is too dark for its
    //! 64 colours and would show as black, so the pod looked empty
    private const SEC_TRACK_MIP = 0x555555;
    private const MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
    // where drawDateWeek puts the month and day
    private enum { DATE_BESIDE_POD, DATE_UNDER_MINUTES, DATE_IN_POD }
    private const TITLE = 0xE2E8F0;

    function initialize() {
        WatchFace.initialize();
        var ds = System.getDeviceSettings();
        _burnIn = (ds has :requiresBurnInProtection) && ds.requiresBurnInProtection;
    }

    private function vfont(faces as Array, px as Float, fallback) {
        if (Graphics has :getVectorFont) {
            var f = Graphics.getVectorFont({ :face => faces, :size => px.toNumber() });
            if (f != null) { return f; }
        }
        return fallback;
    }

    function onLayout(dc as Dc) as Void {
        // fonts and pictures every theme uses: loaded once and shared by every copy of the face
        // (the Customize menu's preview makes a second one; on the watch both can be alive at
        // once, and two full sets didn't fit in the watch face's 128 KB)
        var p = FaceShared.parts;
        if (p == null) {
            var s = dc.getWidth() / 454.0;
            var cond = ["RobotoCondensedBold", "RobotoRegular"];
            var canTint = dc has :drawBitmap2;
            // 60 corners then the cell width and height of the sheet holding the 60 marks
            var secPos = canTint ? positions(Rez.Strings.SecSegPos, 122) : [];
            p = [
                vfont(cond, 17.0 * s, Graphics.FONT_TINY),
                vfont(cond, 20.5 * s, Graphics.FONT_TINY), // the title: 20% over the first size, in step with the header
                WatchUi.loadResource(Rez.Fonts.Date),      // month and day: Rajdhani Regular (400)
                WatchUi.loadResource(Rez.Fonts.Label),     // "SEC", the message count: Rajdhani SemiBold (600)
                vfont(cond, 16.8 * s, Graphics.FONT_XTINY), // week letters, for watches without the pictures
                vfont(cond, 13.6 * s, Graphics.FONT_XTINY), // units
                WatchUi.loadResource(Rez.Fonts.NumL),
                WatchUi.loadResource(Rez.Fonts.NumM),
                WatchUi.loadResource(Rez.Fonts.NumH),
                WatchUi.loadResource(Rez.Fonts.NumC),
                WatchUi.loadResource(Rez.Drawables.StatBt),
                WatchUi.loadResource(Rez.Drawables.StatBtOff),
                WatchUi.loadResource(Rez.Drawables.StatMsg),
                WatchUi.loadResource(Rez.Drawables.IcoSheet), // one white icon set for every theme, in one sheet
                secPos.size() == 122 ? WatchUi.loadResource(Rez.Drawables.SecSheet) : null, // the 60 seconds-ring marks, one picture
                secPos,
                canTint
            ];
            FaceShared.parts = p;
        }
        _fSmall = p[0];
        _fTitle = p[1];
        _fDate = p[2];
        _fLabel = p[3];
        _fWeek = p[4];
        _fUnit = p[5];
        _ocrL = p[6];
        _ocrM = p[7];
        _ocrH = p[8];
        _numC = p[9];
        _statBt = p[10] as BitmapResource;
        _statBtOff = p[11] as BitmapResource;
        _statMsg = p[12] as BitmapResource;
        _icons = p[13] as BitmapResource;
        _secMarks = p[14] as BitmapResource?;
        _secPos = p[15] as Array;
        _canTint = p[16] as Boolean;
        _weekFirst = -1; // the day letters load when first drawn, for the week start then set
        _theme = -1;
        applyTheme();
    }

    //! The day letters, already turned and placed for this screen (examples/make_week_marks.rs),
    //! in the order of a week starting on Sunday (first = 0) or Monday (1). Only one set is held.
    private function loadWeekMarks(first as Number) as Void {
        _weekFirst = first;
        _weekMarks = null;
        _weekPos = [];
        if (!_canTint) { return; }
        // shared by every copy of the face, like the other pictures
        var w = FaceShared.week;
        if (w == null || (w[0] as Number) != first) {
            FaceShared.week = null; // drop the other order's set first
            var set = WeekMarks.set(first == 1);
            var pos = positions(set[1] as ResourceId, 16); // 7 corners, then the sheet's cell size
            w = [first, pos.size() == 16 ? WatchUi.loadResource(set[0] as ResourceId) : null, pos];
            FaceShared.week = w;
        }
        _weekMarks = w[1] as BitmapResource?;
        _weekPos = w[2] as Array;
    }

    //! A string resource "x,y,x,y,..." as numbers ([] unless there are exactly `count`).
    private function positions(id as ResourceId, count as Number) as Array {
        var out = [];
        var chars = (WatchUi.loadResource(id) as String).toCharArray();
        var n = 0;
        var neg = false;
        var digits = false;
        for (var i = 0; i <= chars.size(); i++) {
            var ch = i < chars.size() ? chars[i] : ',';
            if (ch == '-') {
                neg = true;
            } else if (ch >= '0' && ch <= '9') {
                n = n * 10 + (ch.toNumber() - '0'.toNumber());
                digits = true;
            } else if (digits) {
                out.add(neg ? -n : n);
                n = 0;
                neg = false;
                digits = false;
            }
        }
        return out.size() == count ? out : [];
    }

    //! The chosen colour theme (settings "Colour theme"; 0 when unset or out of range).
    static function themeIndex() as Number {
        var v = Application.Properties.getValue("Theme");
        if (v instanceof Number && (v as Number) >= 0 && (v as Number) < ThemeArt.NAMES.size()) {
            return v as Number;
        }
        return 0;
    }

    //! Load the background, minute digits and icons of the chosen theme (only one set is held).
    //! The pictures of every theme are listed in ThemeArt (written by the art generator).
    private function applyTheme() as Void {
        var t = forceTheme >= 0 ? forceTheme : themeIndex();
        if (t == _theme) { return; }
        _theme = t;
        ACCENT = ThemeArt.ACCENTS[t] as Number;
        ACCENT2 = ThemeArt.ACCENTS2[t] as Number;
        _line = (ThemeArt.STYLES[t] as Number) == 1;
        var text = ThemeArt.TEXTS[t] as Number;
        _text1 = text >= 0 ? text : ACCENT;
        _text2 = text >= 0 ? text : ACCENT2;
        _dashed = (ThemeArt.RINGS[t] as Number) == 1;
        // the gauge and seconds-ring colours, worked out once per theme instead of every second
        _arcCols = new [26];
        for (var i = 0; i < 26; i++) { _arcCols[i] = mix(ACCENT, ACCENT2, i / 25.0); }
        _arcDim = ((((ACCENT >> 16) & 0xFF) * 28 / 100 + 8) << 16) | ((((ACCENT >> 8) & 0xFF) * 28 / 100 + 6) << 8) | ((ACCENT & 0xFF) * 28 / 100 + 6);
        _secCols = new [60];
        for (var i = 0; i < 60; i++) { _secCols[i] = mix(ACCENT, ACCENT2, i / 59.0); }
        // drop the previous set first so two sets never sit in memory together
        _bg = null;
        _mins = null;
        _hours = null;
        var ids = ThemeArt.ids(t);
        _bg = WatchUi.loadResource(ids[0] as ResourceId) as BitmapResource;
        _mins = WatchUi.loadResource(ids[1] as ResourceId) as BitmapResource;
        // hour digits: a line theme's own set, or the shared silver one
        var hours = ids[2];
        _hours = WatchUi.loadResource(hours != null ? hours as ResourceId : Rez.Drawables.HourSheet) as BitmapResource;
    }

    //! Icon i (iconFor) centred on (x, y), in the theme's accent colour.
    private function drawIcon(dc as Dc, x as Numeric, y as Numeric, i as Number) as Void {
        iconIn(dc, x, y, i, ACCENT);
    }

    //! Icon i (iconFor) centred on (x, y), in colour c.
    private function iconIn(dc as Dc, x as Numeric, y as Numeric, i as Number, c as Number) as Void {
        drawCell(dc, x, y, _icons, i, ICON_ORDER.size(), c);
    }

    //! Picture i of a sheet of n equal pictures side by side, centred on (x, y), tinted with
    //! colour c (-1: as it is). One sheet costs far less of the face's memory than n pictures
    //! (each loaded picture carries about 300 bytes of bookkeeping). The cells' edges are
    //! rounded to whole pixels; every picture has a transparent margin in its cell.
    private function drawCell(dc as Dc, x as Numeric, y as Numeric, sheet as BitmapResource?, i as Number, n as Number, c as Number) as Void {
        if (sheet == null) { return; }
        var sw = sheet.getWidth();
        var x0 = (i * sw + n / 2) / n;
        var cw = ((i + 1) * sw + n / 2) / n - x0;
        var h = sheet.getHeight();
        var dx = (x - cw / 2.0).toNumber();
        var dy = (y - h / 2.0).toNumber();
        if (dc has :drawBitmap2) {
            // drawBitmap2's x, y place the whole sheet's corner; only the chosen area is drawn
            var opt = { :bitmapX => x0, :bitmapY => 0, :bitmapWidth => cw, :bitmapHeight => h };
            if (c >= 0) { opt[:tintColor] = c; }
            dc.drawBitmap2(dx - x0, dy, sheet, opt);
        } else {
            dc.setClip(dx, dy, cw, h);
            dc.drawBitmap(dx - x0, dy, sheet);
            dc.clearClip();
        }
    }

    // ------------------------------------------------------------ helpers

    //! Mix two colours: t = 0 gives a, t = 1 gives b.
    private function mix(a as Number, b as Number, t as Float) as Number {
        if (t < 0.0) { t = 0.0; }
        if (t > 1.0) { t = 1.0; }
        var r = (((a >> 16) & 0xFF) + ((((b >> 16) & 0xFF) - ((a >> 16) & 0xFF)) * t)).toNumber();
        var g = (((a >> 8) & 0xFF) + ((((b >> 8) & 0xFF) - ((a >> 8) & 0xFF)) * t)).toNumber();
        var bl = ((a & 0xFF) + (((b & 0xFF) - (a & 0xFF)) * t)).toNumber();
        return (r << 16) | (g << 8) | bl;
    }

    private function center(dc as Dc, x as Numeric, y as Numeric, font, text as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    //! [the part the number font has, the rest with the unit]: "120k" + "m" gives ["120", "k m"].
    private function splitValue(text as String, unit as String) as Array {
        var chars = text.toCharArray();
        var cut = chars.size();
        for (var i = 0; i < chars.size(); i++) {
            var c = chars[i];
            if (!((c >= '0' && c <= '9') || c == ',' || c == '.' || c == '%' || c == '-' || c == ':' || c == ' ' || c == '°' || c == '/' || c == '+')) {
                cut = i;
                break;
            }
        }
        var tail = text.substring(cut, text.length()) as String;
        if (unit.length() > 0) { tail = tail + " " + unit; }
        return [text.substring(0, cut) as String, tail];
    }

    //! How wide drawValue draws a value.
    private function valueWidth(dc as Dc, text as String, unit as String, numFont, unitFont) as Number {
        var parts = splitValue(text, unit);
        var tail = parts[1] as String;
        return dc.getTextWidthInPixels(parts[0] as String, numFont) + (tail.length() > 0 ? dc.getTextWidthInPixels(tail, unitFont) : 0);
    }

    //! A number in the OCR font with any trailing letters ("k") and a unit in the regular
    //! font right after it; the whole group is centred on x (or starts at x when left).
    private function drawValue(dc as Dc, x as Numeric, y as Numeric, text as String, unit as String, numFont, unitFont, color as Number, left as Boolean) as Void {
        var parts = splitValue(text, unit);
        var num = parts[0] as String;
        var tail = parts[1] as String;
        var wNum = dc.getTextWidthInPixels(num, numFont);
        var wTail = tail.length() > 0 ? dc.getTextWidthInPixels(tail, unitFont) : 0;
        var x0 = left ? x : x - (wNum + wTail) / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x0, y, numFont, num, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        if (wTail > 0) {
            dc.drawText(x0 + wNum, y, unitFont, tail, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    //! The icon order of the theme pictures (ThemeArt, tools/make_gauge_field_svgs.js ICONS).
    private const ICON_ORDER = [:steps, :heart, :calories, :altitude, :floors, :temperature, :distance,
        :active, :notifications, :battery, :bodyBattery, :stress, :pressure, :swim, :run, :bike, :sun,
        :calendar, :vo2];

    //! Which picture of the icon sheet shows a reading's icon symbol.
    private function iconFor(m as Dictionary) as Number {
        var i = ICON_ORDER.indexOf(m[:icon]);
        return i < 0 ? 0 : i;
    }

    //! A reading's gauge fill, 0 when it has none.
    private function progressOf(m as Dictionary) as Float {
        var p = m[:progress];
        return (p == null) ? 0.0 : (p as Float);
    }

    //! The metric id stored in a slot's setting (a MetricProvider id), or the default.
    private function slot(key as String, dflt as Number) as Number {
        if (forceSlotKey != null && (forceSlotKey as String).equals(key)) {
            return forceSlotValue; // the Customize menu's preview of this slot
        }
        var v = Application.Properties.getValue(key);
        if (v instanceof Number && (v as Number) >= 0 && (v as Number) < MetricProvider.COUNT) {
            return v as Number;
        }
        return dflt;
    }


    // ------------------------------------------------------------ update

    function onUpdate(dc as Dc) as Void {
        applyTheme(); // follows the Theme setting when it changes
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        var clock = System.getClockTime();
        var settings = System.getDeviceSettings();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        var hour = clock.hour;
        if (!settings.is24Hour) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        var hourStr = hour.format("%02d");
        var minStr = clock.min.format("%02d");
        var hoursY = 161.85 * s; // hours and minutes brought together, keeping a small band between them
        var minutesY = 280.85 * s; // the seconds ring sits over the bottom of the minutes

        if (_sleeping && _burnIn) {
            drawAod(dc, w, cx, cy, s, hourStr, minStr, hoursY, minutesY, clock.min);
            return;
        }

        if (_bg != null) {
            dc.drawBitmap(0, 0, _bg);
        }

        // every slot asks the metric provider for its reading (slot-agnostic: any slot can show
        // any metric); the sensors are read once for the whole frame
        MetricProvider.beginFrame();

        // top gauge along the edge and the battery header
        var gauge = MetricProvider.getMetricData(slot("TopArc", MetricProvider.BATTERY)); // battery unless chosen otherwise
        drawTopArc(dc, cx, cy, w / 2 - 6, s, progressOf(gauge));
        // the dial's rim shadow lies over the gauge too (filled themes; line themes have none)
        if (!_line) {
            if (_edgeShade == null) { _edgeShade = WatchUi.loadResource(Rez.Drawables.EdgeShade) as BitmapResource; }
            dc.drawBitmap((80.0 * s + 0.5).toNumber(), 0, _edgeShade as BitmapResource);
        }
        drawHeader(dc, cx, 50.0 * s, s, slot("TopArc", MetricProvider.BATTERY), gauge, ACCENT); // the same metric as the gauge

        // title under the battery (settings: "Title text"; empty hides it). The build stamp is
        // in the Customize menu ("Build"), not here.
        var brand = Application.Properties.getValue("BrandText");
        var title = "";
        if (brand instanceof String && (brand as String).length() > 0) {
            title = (brand as String).toUpper();
        }
        if (title.length() > 0) {
            center(dc, cx, 77.0 * s, _fTitle, title, TITLE);
        }
        // phone connection and unread notifications on either side of the title
        if (MetricProvider.numberSetting("StatusIcons", 1, 0, 1) == 1) {
            drawStatus(dc, cx, 77.0 * s, s, title.length() > 0 ? dc.getTextWidthInPixels(title, _fTitle) : 0, settings);
        }

        // stacked time: silver hours, coral minutes
        drawDigits(dc, cx, hoursY, s, hourStr, _hours);
        drawDigits(dc, cx, minutesY, s, minStr, _mins);

        // side columns: corner readings and the two dials
        var colX = 75.0 * s;
        var topY = 124.0 * s;
        var botY = 330.0 * s;
        var ids = [
            slot("TopLeft", MetricProvider.ALTITUDE), slot("TopRight", MetricProvider.CALORIES),
            slot("BottomLeft", MetricProvider.FLOORS), slot("BottomRight", MetricProvider.TEMPERATURE)
        ];
        for (var i = 0; i < 4; i++) {
            var m = MetricProvider.getMetricData(ids[i] as Number);
            var x = (i % 2 == 0) ? colX : w - colX;
            var icon = iconFor(m);
            if (i < 2) {
                drawIcon(dc, x, topY - 12.0 * s, icon);
                drawValue(dc, x, topY + 14.4 * s, m[:value] as String, m[:unit] as String, _numC, _fUnit, _text1, false); // top corners: first colour
            } else {
                drawValue(dc, x, botY - 14.4 * s, m[:value] as String, m[:unit] as String, _numC, _fUnit, _text2, false); // bottom corners: second colour
                drawIcon(dc, x, botY + 12.0 * s, icon);
            }
        }
        var dialX = 66.0 * s;
        var dialY = 227.0 * s;
        var dialR = 58.0 * s; // a little larger than the plates' first design, so four-digit values fit
        var left = MetricProvider.getMetricData(slot("LeftDial", MetricProvider.HEART_RATE));
        var right = MetricProvider.getMetricData(slot("RightDial", MetricProvider.STEPS));
        drawSubdial(dc, dialX, dialY, dialR, s, left, iconFor(left), true);
        drawSubdial(dc, w - dialX, dialY, dialR, s, right, iconFor(right), false);

        // asleep on a MIP screen the face is drawn once a minute: no seconds then
        drawBottom(dc, cx, cy, w, s, _sleeping ? -1 : clock.sec);
    }

    // ------------------------------------------------------------ parts

    //! 26 segments along the top edge; lit ones in the accent, the rest a dim shade of it.
    private function drawTopArc(dc as Dc, cx as Number, cy as Number, rOuter as Number, s as Float, progress as Float) as Void {
        var thick = 14.0 * s;
        if (thick < 10) { thick = 10.0; }
        var rInner = rOuter - thick;
        var segs = 26;
        var startDeg = 229.49;
        var span = 310.51 - startDeg;
        var per = span / segs;
        var gap = 0.8;
        var lit = (progress * segs + 0.5).toNumber(); // nearest segment
        var dim = _arcDim;
        for (var i = 0; i < segs; i++) {
            var a0 = Math.toRadians(startDeg + i * per + gap / 2.0);
            var a1 = Math.toRadians(startDeg + (i + 1) * per - gap / 2.0);
            dc.setColor(i < lit ? _arcCols[i] as Number : dim, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([
                [cx + rInner * Math.cos(a0), cy + rInner * Math.sin(a0)],
                [cx + rOuter * Math.cos(a0), cy + rOuter * Math.sin(a0)],
                [cx + rOuter * Math.cos(a1), cy + rOuter * Math.sin(a1)],
                [cx + rInner * Math.cos(a1), cy + rInner * Math.sin(a1)]
            ]);
        }
    }

    //! Bluetooth (crossed out when the phone isn't connected) left of the title, and a speech
    //! bubble with the unread notification count right of it (only when there are any), both in
    //! the accent colour, clear of a title titleW pixels wide.
    private function drawStatus(dc as Dc, cx as Number, y as Float, s as Float, titleW as Number, settings as System.DeviceSettings) as Void {
        // well clear of the title, but inside the centre column (its edges are ~129 grid units
        // from the middle at this height); closer in only when a long title needs it
        var off = titleW / 2.0 + 30.0 * s;
        if (off < 52.0 * s) { off = 52.0 * s; }
        if (off > 110.0 * s) { off = titleW / 2.0 + 18.0 * s; }
        if (off > 110.0 * s) { return; } // a title too wide: no room
        var bt = settings.phoneConnected ? _statBt : _statBtOff;
        if (bt != null) {
            var b = bt as BitmapResource;
            tinted(dc, (cx - off - b.getWidth() / 2.0).toNumber(), (y - b.getHeight() / 2.0).toNumber(), b, ACCENT);
        }
        var n = settings.notificationCount;
        if (n > 0 && _statMsg != null) {
            // 1 to 99 as they are; 100 or more as "99+" in a wider bubble
            var wide = n > 99;
            if (wide && _statMsgWide == null) {
                _statMsgWide = WatchUi.loadResource(Rez.Drawables.StatMsgWide) as BitmapResource;
            }
            var m = (wide ? _statMsgWide : _statMsg) as BitmapResource;
            var x0 = (cx + off - (_statMsg as BitmapResource).getWidth() / 2.0).toNumber(); // the tail stays put
            var y0 = (y - m.getHeight() / 2.0).toNumber();
            tinted(dc, x0, y0, m, ACCENT);
            // the count centred in the bubble's body (above its tail), dark on the accent, in
            // the Rajdhani label font with its capitals centred on the body's middle line
            var text = wide ? "99+" : n.toString();
            var cap = (12.0 * s + 0.5).toNumber();
            var bodyY = y0 + m.getHeight() * 0.4375;
            dc.setColor(0x101014, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + m.getWidth() / 2, (bodyY - Graphics.getFontAscent(_fLabel) + cap / 2.0).toNumber(), _fLabel, text, Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    //! A white picture drawn in a colour (tinted where the watch can; as is otherwise).
    private function tinted(dc as Dc, x as Number, y as Number, bmp as BitmapResource, color as Number) as Void {
        if (dc has :drawBitmap2) {
            dc.drawBitmap2(x, y, bmp, { :tintColor => color });
        } else {
            dc.drawBitmap(x, y, bmp);
        }
    }

    //! The header under the top gauge: the gauge's own metric (id, its reading m), as its icon
    //! and value, centred, in the accent colour. Battery keeps the drawn battery outline with
    //! its level; other metrics show their small icon.
    private function drawHeader(dc as Dc, cx as Number, y as Float, s as Float, id as Number, m as Dictionary, c as Number) as Void {
        var text = m[:value] as String;
        var unit = m[:unit] as String;
        var gap = (7.2 * s).toNumber();
        var battery = (m[:icon] == :battery);
        // the battery outline (20% over its first size)
        var boxW = (19.2 * s).toNumber();
        var boxH = (13.2 * s).toNumber();
        var termW = (2.4 * s).toNumber();
        var termH = (7.2 * s).toNumber();
        var icon = null;
        var iconW = boxW + termW;
        if (!battery) {
            var idx = ICON_ORDER.indexOf(m[:icon]);
            if (idx < 0) { idx = 0; }
            if (idx != _hdrIconIdx || _hdrIcon == null) {
                // load only the one icon the header shows, again only when it changes
                _hdrIcon = null;
                _hdrIcon = WatchUi.loadResource(ThemeArt.smallIcon(idx)) as BitmapResource;
                _hdrIconIdx = idx;
            }
            icon = _hdrIcon as BitmapResource;
            iconW = icon.getWidth();
        }
        var total = iconW + gap + valueWidth(dc, text, unit, _ocrH, _fUnit);
        var x = cx - total / 2;
        if (battery) {
            var pct = System.getSystemStats().battery.toNumber();
            var top = (y - boxH / 2).toNumber();
            var pen = (2.4 * s).toNumber();
            dc.setColor(c, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(pen < 2 ? 2 : pen);
            dc.drawRectangle(x, top, boxW, boxH);
            dc.fillRectangle(x + boxW, top + (boxH - termH) / 2, termW, termH);
            var inset = pen < 2 ? 2 : pen;
            var fill = (pct * (boxW - 2 * inset) / 100).toNumber();
            if (pct > 0 && fill == 0) { fill = 1; }
            if (fill > 0) {
                dc.fillRectangle(x + inset, top + inset, fill, boxH - 2 * inset);
            }
        } else {
            var b = icon as BitmapResource;
            tinted(dc, x, (y - b.getHeight() / 2.0).toNumber(), b, c);
        }
        drawValue(dc, x + iconW + gap, y, text, unit, _ocrH, _fUnit, c, true);
    }

    //! Two digit pictures, their centres 83 grid pixels apart.
    private function drawDigits(dc as Dc, cx as Number, cy as Float, s as Float, text as String, sheet as BitmapResource?) as Void {
        var chars = text.toCharArray();
        var off = 42.2 * s; // half the digit-to-digit gap of before (about 12 grid points across a 0)
        var y = cy + 3.4 * s; // vertical centre of the digit artwork
        // the sheet holds 0-9 side by side
        drawCell(dc, cx - off, y, sheet, chars[0].toNumber() - 48, 10, -1);
        drawCell(dc, cx + off, y, sheet, chars[1].toNumber() - 48, 10, -1);
    }

    //! A hollow dial: dark track ring, progress arc, icon above and value below.
    private function drawSubdial(dc as Dc, x as Float, y as Float, rad as Float, s as Float, m as Dictionary, icon as Number, leftSide as Boolean) as Void {
        var arcW = (7.0 * s).toNumber();
        if (arcW < 5) { arcW = 5; }
        var arcR = (rad - arcW / 2).toNumber();
        var xi = x.toNumber();
        var yi = y.toNumber();
        // the full ring in a soft, see-through-looking tint (the theme's second colour, or the
        // accent), with the vivid progress arc drawn on top of it
        dc.setPenWidth(arcW);
        var progress = progressOf(m); // readings without a gauge leave just the ring
        if (_dashed) {
            // dashed ring: 30 dashes round the dial, those along the progress sweep lit
            var start0 = leftSide ? 120 : 300;
            var lit = (progress * 230.0 / 12.0 + 0.5).toNumber(); // dashes every 12 degrees
            for (var k = 0; k < 30; k++) {
                var a = start0 - k * 12;
                while (a < 0) { a += 360; }
                var a1 = a - 7;
                while (a1 < 0) { a1 += 360; }
                dc.setColor(k < lit ? ACCENT : mix(ACCENT, 0x0A0C10, 0.72), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(xi, yi, arcR, Graphics.ARC_CLOCKWISE, a, a1);
            }
            drawIcon(dc, x, y - 16.0 * s, icon);
            drawValue(dc, x, y + 16.0 * s, m[:value] as String, m[:unit] as String, _ocrM, _fUnit, 0xFFFFFF, false);
            return;
        }
        dc.setColor(mix(ACCENT2, 0x0A0C10, 0.62), Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(xi, yi, arcR);
        if (progress > 0.0) {
            var start = leftSide ? 120.0 : 300.0;
            var end = start - progress * 230.0;
            while (end < 0.0) { end += 360.0; }
            if (ACCENT2 == ACCENT) {
                dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(xi, yi, arcR, Graphics.ARC_CLOCKWISE, start.toNumber(), end.toNumber());
            } else {
                // two-colour themes: the ring blends from the first colour to the second
                var sweep = progress * 230.0;
                var steps = 12;
                for (var k = 0; k < steps; k++) {
                    var a0 = start - sweep * k / steps;
                    var a1 = start - sweep * (k + 1) / steps - 0.5; // a hair of overlap, no gaps
                    while (a0 < 0.0) { a0 += 360.0; }
                    while (a1 < 0.0) { a1 += 360.0; }
                    dc.setColor(mix(ACCENT, ACCENT2, k.toFloat() / (steps - 1)), Graphics.COLOR_TRANSPARENT);
                    dc.drawArc(xi, yi, arcR, Graphics.ARC_CLOCKWISE, a0.toNumber(), a1.toNumber());
                }
            }
        }
        drawIcon(dc, x, y - 16.0 * s, icon);
        drawValue(dc, x, y + 16.0 * s, m[:value] as String, m[:unit] as String, _ocrM, _fUnit, 0xFFFFFF, false);
    }

    //! Seconds ring with SEC and the seconds, the date beside it, and the week along the bottom edge.
    //! sec < 0: no seconds (asleep on a MIP screen): the ring is an unlit track and the pod
    //! shows the month and day instead, in place of "SEC" and the seconds.
    private function drawBottom(dc as Dc, cx as Number, cy as Number, w as Number, s as Float, sec as Number) as Void {
        var secY = 365.0 * s;
        var secR = 39.0 * s;
        // dark seconds disc drawn over the minute digits, so the ring sits on top of them
        dc.setColor(_line ? 0x000000 : 0x080B0F, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, secY.toNumber(), (secR + 9.0 * s).toNumber());
        if (_line) {
            // line style: the pod's outline, redrawn over the minute digits
            dc.setColor(mix(ACCENT, ACCENT2, 0.85), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawCircle(cx, secY.toNumber(), (secR + 11.0 * s).toNumber());
        }
        var track = sec < 0 ? SEC_TRACK_MIP : SEC_TRACK;
        // 60 even segments drawn as short thick arcs (the watch smooths arcs well, like the dial
        // rings): 3 of every 6 degrees, lit up to this second with the theme's gradient, the rest
        // a dark track; their outer ends go under the border
        if (_secMarks != null) {
            // pictures with smooth edges made ahead for this screen, all in one sheet (one picture
            // costs far less memory than 60), each cut out of it and tinted here
            var cw = _secPos[120] as Number;
            var ch = _secPos[121] as Number;
            var opt = { :bitmapWidth => cw, :bitmapHeight => ch };
            for (var i = 0; i < 60; i++) {
                var bx = (i % 10) * cw;
                var by = (i / 10) * ch;
                opt[:bitmapX] = bx;
                opt[:bitmapY] = by;
                opt[:tintColor] = i <= sec ? _secCols[i] as Number : track;
                // x, y place the sheet's corner, so the cell lands on the mark's own spot
                dc.drawBitmap2((_secPos[2 * i] as Number) - bx, (_secPos[2 * i + 1] as Number) - by, _secMarks, opt);
            }
        } else {
            var rIn = secR - 2.9 * s;
            var rOut = secR + 7.0 * s;
            var rMid = ((rIn + rOut) / 2.0).toNumber();
            var segW = (rOut - rIn + 0.5).toNumber();
            dc.setPenWidth(segW < 2 ? 2 : segW);
            var sy = secY.toNumber();
            for (var i = 0; i < 60; i++) {
                var deg = 90 - i * 6; // counter-clockwise from 3 o'clock; second 0 at 12
                dc.setColor(i <= sec ? _secCols[i] as Number : track, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(cx, sy, rMid, Graphics.ARC_CLOCKWISE, deg + 2, deg - 2);
            }
        }
        // 3-pixel black border at the edge of the seconds disc, covering the bar tips (no orange outside it)
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(cx, secY.toNumber(), (secR + 8.5 * s + 0.5).toNumber());
        // "SEC" in the small Rajdhani SemiBold bitmap font, its capitals centred 13 units above
        var labelCap = (12.0 * s + 0.5).toNumber(); // the label font's capital height (make_bmfont.rs)
        // "SEC" and the seconds; asleep on MIP, the month and day in their places
        var label = "SEC";
        var value = sec.format("%02d");
        if (sec < 0) {
            var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            label = MONTHS[(now.month as Number) - 1] as String;
            value = (now.day as Number).toString();
        }
        dc.setColor(SUBTEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (secY - 13.0 * s - Graphics.getFontAscent(_fLabel) + labelCap / 2.0).toNumber(), _fLabel, label, Graphics.TEXT_JUSTIFY_CENTER);
        drawValue(dc, cx, secY + 10.0 * s, value, "", _ocrL, _fSmall, mix(ACCENT, ACCENT2, 0.5), false);

        drawDateWeek(dc, cx, cy, w, s, secY, ACCENT, WEEKDAY, sec < 0 ? DATE_IN_POD : DATE_BESIDE_POD);
    }

    //! The month and day beside the seconds pod (centred on secY), under the minutes, or not at
    //! all when the pod shows them (dateAt), and the week along the bottom edge, today's letter
    //! and its mark in `mark`, the other days in `days`.
    private function drawDateWeek(dc as Dc, cx as Number, cy as Number, w as Number, s as Float, secY as Float, mark as Number, days as Number, dateAt as Number) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var months = MONTHS;
        var dateX = 58.5 * s; // a small gap from the seconds ring (its edge is at about 48.5)
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        // centre the capitals and digits themselves on the ring's centre line: the text's top goes
        // where (font ascent - half the capital height) above the centre puts the letters' middle
        // on it, so it doesn't depend on how a watch centres a whole line (with its descender space)
        var capH = (15.0 * s + 0.5).toNumber(); // the date font's capital height (make_bmfont.rs)
        var dateTop = (secY - Graphics.getFontAscent(_fDate) + capH / 2.0).toNumber();
        if (dateAt == DATE_UNDER_MINUTES) {
            // "NOV 17" as one line centred under the minutes (the always-on display has no seconds pod)
            dc.drawText(cx, dateTop, _fDate, months[(now.month as Number) - 1] + " " + (now.day as Number).toString(), Graphics.TEXT_JUSTIFY_CENTER);
        } else if (dateAt == DATE_BESIDE_POD) {
            dc.drawText(cx - dateX, dateTop, _fDate, months[(now.month as Number) - 1], Graphics.TEXT_JUSTIFY_RIGHT);
            dc.drawText(cx + dateX, dateTop, _fDate, (now.day as Number).toString(), Graphics.TEXT_JUSTIFY_LEFT);
        }

        // the week starts on Sunday or Monday ("Week starts on"): letters and today's place follow it
        var first = MetricProvider.firstDayOfWeek();
        var letters = first == 1 ? ["M", "T", "W", "T", "F", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"];
        var today = ((now.day_of_week as Number) - 1 - first + 7) % 7; // day_of_week: 1 = Sunday
        var ay = cy + 5.5 * s;
        var rad = w / 2.0 - 21.0 * s;
        var span = 67.5;
        var step = span / 6.0;
        var pen = (2.0 * s).toNumber();
        if (first != _weekFirst) { loadWeekMarks(first); }
        var pictures = _weekMarks != null;
        // the pictures were placed for the unshifted centre; the always-on display moves it
        var offX = cx - w / 2;
        var offY = cy - dc.getHeight() / 2;
        for (var d = 0; d < 7; d++) {
            var colour = d == today ? mark : days;
            if (pictures) {
                // pre-turned letter pictures, cut from one sheet: only placed and coloured here (cheap)
                var cw = _weekPos[14] as Number;
                // (x, y place the sheet's corner, so the cell lands on the letter's own spot)
                dc.drawBitmap2((_weekPos[2 * d] as Number) + offX - d * cw, (_weekPos[2 * d + 1] as Number) + offY, _weekMarks, {
                    :bitmapX => d * cw, :bitmapY => 0, :bitmapWidth => cw, :bitmapHeight => _weekPos[15] as Number, :tintColor => colour
                });
            }
            if (d == today || !pictures) {
                var a = Math.toRadians(90.0 + span / 2.0 - d * step);
                if (d == today) {
                    // today's mark: a short bar inside its letter
                    var br = rad - 13.5 * s;
                    var bx = cx + br * Math.cos(a);
                    var by = ay + br * Math.sin(a);
                    var half = 6.0 * s;
                    dc.setColor(mark, Graphics.COLOR_TRANSPARENT);
                    dc.setPenWidth(pen < 2 ? 2 : pen);
                    dc.drawLine(bx - half * Math.sin(a), by + half * Math.cos(a), bx + half * Math.sin(a), by - half * Math.cos(a));
                }
                if (!pictures) {
                    weekLetter(dc, cx, ay, rad, a, cx + rad * Math.cos(a), ay + rad * Math.sin(a), letters[d], colour);
                }
            }
        }
    }

    //! A day letter turned to follow the circle (its top toward the centre, like text set
    //! around the dial), centred at (dx, dy) at angle a (radians, measured with y growing
    //! downward), for watches without the pre-turned letter pictures: the curved system text, or
    //! upright text where that is missing too.
    private function weekLetter(dc as Dc, cx as Number, cy as Float, rad as Float, a as Float, dx as Float, dy as Float, letter as String, color as Number) as Void {
        if ((dc has :drawRadialText) && (_fWeek instanceof Graphics.VectorFont)) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            // the watch measures angles counter-clockwise with y growing upward
            var deg = 360.0 - Math.toDegrees(a);
            dc.drawRadialText(cx, cy.toNumber(), _fWeek as Graphics.VectorFont, letter,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, deg, rad, Graphics.RADIAL_TEXT_DIRECTION_COUNTER_CLOCKWISE);
        } else {
            center(dc, dx, dy, _fWeek, letter, color);
        }
    }

    // ------------------------------------------------------------ always-on display

    // the Line White art the always-on display draws with (loaded only while it shows)
    private var _aodBg as BitmapResource? = null;
    private var _aodHours as BitmapResource? = null;
    private var _aodMins as BitmapResource? = null;

    //! The always-on display (low power, once a minute): the Line White look in white only.
    //! AMOLED watches turn the screen off when more than 10% of it is lit or any pixel stays lit
    //! for more than 3 minutes, so it is lines, text and icons in white without seconds or
    //! filled bars, every other pixel row is left dark (the other rows the next minute), and
    //! the whole picture moves a few pixels each minute in a four-step square to spread wear.
    private function drawAod(dc as Dc, w as Number, cx as Number, cy as Number, s as Float, hourStr as String, minStr as String, hoursY as Float, minutesY as Float, minute as Number) as Void {
        if (_aodBg == null) {
            var ids = ThemeArt.ids(ThemeArt.AOD_THEME);
            _aodBg = WatchUi.loadResource(Rez.Drawables.DialBgAod) as BitmapResource; // the panel outlines, no rings
            _aodMins = WatchUi.loadResource(ids[1] as ResourceId) as BitmapResource;
            _aodHours = WatchUi.loadResource((ids[2] != null ? ids[2] : ids[1]) as ResourceId) as BitmapResource;
        }
        var step = minute % 4;
        var ox = (step == 1 || step == 3) ? 3 : -3;
        var oy = (step >= 2) ? 3 : -3;
        var white = 0xFFFFFF;
        var x0 = cx + ox;
        var y0 = cy + oy;
        dc.drawBitmap(ox, oy, _aodBg as BitmapResource);
        drawDigits(dc, x0, hoursY + oy, s, hourStr, _aodHours);
        drawDigits(dc, x0, minutesY + oy, s, minStr, _aodMins);

        MetricProvider.beginFrame();
        // the header: the top gauge's metric, as when awake
        var gauge = MetricProvider.getMetricData(slot("TopArc", MetricProvider.BATTERY));
        drawHeader(dc, x0, 50.0 * s + oy, s, 0, gauge, white);
        var brand = Application.Properties.getValue("BrandText");
        if (brand instanceof String && (brand as String).length() > 0) {
            center(dc, x0, 77.0 * s + oy, _fTitle, (brand as String).toUpper(), white);
        }

        // corners: icon and value, as when awake
        var colX = 75.0 * s;
        var ids = [
            slot("TopLeft", MetricProvider.ALTITUDE), slot("TopRight", MetricProvider.CALORIES),
            slot("BottomLeft", MetricProvider.FLOORS), slot("BottomRight", MetricProvider.TEMPERATURE)
        ];
        for (var i = 0; i < 4; i++) {
            var m = MetricProvider.getMetricData(ids[i] as Number);
            var x = ((i % 2 == 0) ? colX : w - colX) + ox;
            if (i < 2) {
                iconIn(dc, x, 112.0 * s + oy, iconFor(m), white);
                drawValue(dc, x, 138.4 * s + oy, m[:value] as String, m[:unit] as String, _numC, _fUnit, white, false);
            } else {
                drawValue(dc, x, 315.6 * s + oy, m[:value] as String, m[:unit] as String, _numC, _fUnit, white, false);
                iconIn(dc, x, 342.0 * s + oy, iconFor(m), white);
            }
        }

        // the dials: icon and value
        var dialX = 66.0 * s;
        var dialY = 227.0 * s + oy;
        var left = MetricProvider.getMetricData(slot("LeftDial", MetricProvider.HEART_RATE));
        var right = MetricProvider.getMetricData(slot("RightDial", MetricProvider.STEPS));
        for (var k = 0; k < 2; k++) {
            var m = k == 0 ? left : right;
            var x = (k == 0 ? dialX : w - dialX) + ox;
            iconIn(dc, x, dialY - 16.0 * s, iconFor(m), white);
            drawValue(dc, x, dialY + 16.0 * s, m[:value] as String, m[:unit] as String, _ocrM, _fUnit, white, false);
        }

        // "NOV 17" together where the seconds pod was, and the week
        drawDateWeek(dc, x0, y0, w, s, 365.0 * s + oy, white, white, DATE_UNDER_MINUTES);

        // burn-in guard: only every other pixel row stays lit, the other half next minute, so
        // no pixel is lit two minutes running and half as many are lit at once
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        var h = dc.getHeight();
        for (var y = minute % 2; y < h; y += 2) {
            dc.drawLine(0, y, w, y);
        }
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
    }

    function onEnterSleep() as Void { _sleeping = true; WatchUi.requestUpdate(); }

    function onExitSleep() as Void {
        _sleeping = false;
        // the always-on art isn't needed while awake
        _aodBg = null;
        _aodHours = null;
        _aodMins = null;
        WatchUi.requestUpdate();
    }
}
