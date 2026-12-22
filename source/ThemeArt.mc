import Toybox.Lang;
import Toybox.WatchUi;

//! Written by tools/make_gauge_field_svgs.js: the colour themes and their pictures.
module ThemeArt {
    const NAMES = ["Orange", "Cyan", "Green", "Red", "Gold", "Violet", "Teal Blue", "Lemon Blue", "Plum Cream", "Olive Camo", "Neon Pink", "Sky Blue", "Monochrome", "Terminal", "Bubblegum", "Hi-Vis Yellow", "Orange Black", "Ice", "Line Neon", "Line Sunset", "Line White", "Line Lime", "Steel Teal", "Royal Chrome", "Cobalt"];
    const ACCENTS = [0xFF5500, 0x00E5FF, 0x3DDC6E, 0xFF2E3F, 0xF2B233, 0xA779FF, 0x22D6B0, 0xF5E04A, 0xB86BE8, 0xA8B545, 0xFF3EC8, 0x3BA8FF, 0xE6E8EB, 0x33FF66, 0xFF77B4, 0xFFE81A, 0xFF5500, 0xA8E6FF, 0x3EE8FF, 0xFFA23E, 0xFF3B30, 0x8CFF3C, 0x7FC8DA, 0xFFFFFF, 0x6FA2FF];
    const TRACKS = [0x2A150D, 0x0B2228, 0x0E2414, 0x2A0C10, 0x2A200C, 0x1C1230, 0x0A2620, 0x2A260A, 0x22142C, 0x1E220C, 0x2A0C22, 0x0C1C2A, 0x202326, 0x0C2410, 0x2A1020, 0x26240A, 0x2A150D, 0x10202A, 0x101820, 0x201014, 0x2A0E0C, 0x14240C, 0x0E2229, 0x24305A, 0x101C33];
    //! the second colour of two-colour gradients (the same as the accent for one-colour themes)
    const ACCENTS2 = [0xFF5500, 0x00E5FF, 0x3DDC6E, 0xFF2E3F, 0xF2B233, 0xA779FF, 0x22D6B0, 0xF5E04A, 0xB86BE8, 0xA8B545, 0xFF3EC8, 0x3BA8FF, 0xE6E8EB, 0x33FF66, 0xFF77B4, 0xFFE81A, 0xFF5500, 0xA8E6FF, 0xFF3EC8, 0xFF3E8A, 0xFF3B30, 0x5EE02A, 0xE0B47A, 0xFFFFFF, 0x6FA2FF];
    //! 0 = filled panels with shading, 1 = line style (outlines on black, no shadows)
    const STYLES = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0];
    //! the corner numbers' colour (-1 = the accent colours)
    const TEXTS = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 0xFFFFFF, -1, 0x8FD3E3, 0xFFFFFF, 0xE8EEF6];
    //! the theme whose art (white outlines, outlined digits) the always-on display uses
    const AOD_THEME = 20;
    //! the side dials' rings: 0 = solid, 1 = dashed
    const RINGS = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0];

    //! Icon i of the icon sheet (Rez.Drawables.IcoSheet), small (the header under the top gauge).
    function smallIcon(i as Number) as ResourceId {
        var all = [Rez.Drawables.IcoSmSteps, Rez.Drawables.IcoSmHeart, Rez.Drawables.IcoSmFlame, Rez.Drawables.IcoSmMountain, Rez.Drawables.IcoSmStairs, Rez.Drawables.IcoSmThermo, Rez.Drawables.IcoSmRoute, Rez.Drawables.IcoSmBolt, Rez.Drawables.IcoSmBell, Rez.Drawables.IcoSmCell, Rez.Drawables.IcoSmVigor, Rez.Drawables.IcoSmWave, Rez.Drawables.IcoSmGauge, Rez.Drawables.IcoSmSwim, Rez.Drawables.IcoSmRun, Rez.Drawables.IcoSmBike, Rez.Drawables.IcoSmSun, Rez.Drawables.IcoSmCalendar, Rez.Drawables.IcoSmLungs];
        return all[(i >= 0 && i < all.size()) ? i : 0] as ResourceId;
    }

    //! [background, minute digit sheet, hour digit sheet or null for the shared silver one]
    //! resource ids of theme t (a digit sheet holds 0-9 side by side).
    function ids(t as Number) as Array {
        switch (t) {
            case 0: return [Rez.Drawables.DialBg, Rez.Drawables.MinSheet, null];
            case 1: return [Rez.Drawables.DialBgC, Rez.Drawables.MinSheetC, null];
            case 2: return [Rez.Drawables.DialBgG, Rez.Drawables.MinSheetG, null];
            case 3: return [Rez.Drawables.DialBgR, Rez.Drawables.MinSheetR, null];
            case 4: return [Rez.Drawables.DialBgY, Rez.Drawables.MinSheetY, null];
            case 5: return [Rez.Drawables.DialBgV, Rez.Drawables.MinSheetV, null];
            case 6: return [Rez.Drawables.DialBgT, Rez.Drawables.MinSheetT, null];
            case 7: return [Rez.Drawables.DialBgL, Rez.Drawables.MinSheetL, null];
            case 8: return [Rez.Drawables.DialBgP, Rez.Drawables.MinSheetP, null];
            case 9: return [Rez.Drawables.DialBgO, Rez.Drawables.MinSheetO, null];
            case 10: return [Rez.Drawables.DialBgN, Rez.Drawables.MinSheetN, null];
            case 11: return [Rez.Drawables.DialBgS, Rez.Drawables.MinSheetS, null];
            case 12: return [Rez.Drawables.DialBgM, Rez.Drawables.MinSheetM, null];
            case 13: return [Rez.Drawables.DialBgK, Rez.Drawables.MinSheetK, null];
            case 14: return [Rez.Drawables.DialBgB, Rez.Drawables.MinSheetB, null];
            case 15: return [Rez.Drawables.DialBgH, Rez.Drawables.MinSheetH, null];
            case 16: return [Rez.Drawables.DialBgX, Rez.Drawables.MinSheet, null];
            case 17: return [Rez.Drawables.DialBgI, Rez.Drawables.MinSheetI, null];
            case 18: return [Rez.Drawables.DialBgE, Rez.Drawables.MinSheetE, Rez.Drawables.HourSheetE];
            case 19: return [Rez.Drawables.DialBgU, Rez.Drawables.MinSheetU, Rez.Drawables.HourSheetU];
            case 20: return [Rez.Drawables.DialBgA, Rez.Drawables.MinSheetA, Rez.Drawables.HourSheetA];
            case 21: return [Rez.Drawables.DialBgD, Rez.Drawables.MinSheetD, Rez.Drawables.HourSheetD];
            case 22: return [Rez.Drawables.DialBgW, Rez.Drawables.MinSheetW, null];
            case 23: return [Rez.Drawables.DialBgZ, Rez.Drawables.MinSheetZ, null];
            case 24: return [Rez.Drawables.DialBgQ, Rez.Drawables.MinSheetQ, null];
        }
        return [Rez.Drawables.DialBg, Rez.Drawables.MinSheet, null];
    }
}
