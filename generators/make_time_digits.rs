//! Writes the big hour and minute digits of the Gauge Field face (hour_0..9.svg, min_0..9.svg)
//! from Rajdhani SemiBold (600), an open-source font under the SIL Open Font License, keeping the
//! Iron Fist digit look: an 88 x 118 picture, a brushed-silver (hours) or coral (minutes)
//! top-to-bottom gradient, a soft drop shadow and a thin dark edge.
//!
//! Usage: cargo run --release --manifest-path generators/Cargo.toml --bin make_time_digits
//! then:               node tools/make_gauge_field_svgs.js   (re-derives the colour themes)

use ab_glyph::{Font, FontVec, OutlineCurve, Point};
use std::fmt::Write as _;
use std::path::PathBuf;

const FONT_FILE: &str = "fonts-src/Rajdhani-SemiBold.ttf";
const OUT_DIR: &str = "resources/drawables";
// picture box and where the digits sit in it (same as the Iron Fist digit pictures)
const BOX_W: f32 = 88.0;
const BOX_H: f32 = 118.0;
const TOP: f32 = 7.0;
const BASE: f32 = 105.0;

const SILVER: &[(&str, &str)] = &[
    ("0%", "#ffffff"), ("12%", "#f5f7f9"), ("25%", "#e1e7ef"), ("42%", "#afb5bf"),
    ("58%", "#858f9e"), ("75%", "#64748b"), ("92%", "#506075"), ("100%", "#465569"),
];
const CORAL: &[(&str, &str)] = &[
    ("0%", "#fe784e"), ("15%", "#fd714c"), ("33%", "#fb684a"), ("50%", "#fa6548"),
    ("67%", "#f3573d"), ("83%", "#ed4c35"), ("100%", "#eb4932"),
];

fn main() {
    let app = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf();
    let font = FontVec::try_from_vec(std::fs::read(app.join(FONT_FILE)).expect("read the font")).expect("parse the font");
    // one scale for every digit: the height of "0" fills TOP..BASE
    let zero = font.outline(font.glyph_id('0')).expect("the font has a 0");
    // measured from the outline points (the stored bounding box can be empty)
    let k = (BASE - TOP) / ink(&zero.curves).3;
    let out = app.join(OUT_DIR);
    for d in 0..10u8 {
        let ch = (b'0' + d) as char;
        let o = font.outline(font.glyph_id(ch)).expect("the font has every digit");
        // centre each digit's ink horizontally in the picture
        let (mut min_x, _, mut max_x, _) = ink(&o.curves);
        if d == 1 {
            // centre the 1 with its foot
            let (c, half, _) = foot_span(&o.curves, &zero.curves);
            min_x = min_x.min(c - half);
            max_x = max_x.max(c + half);
        }
        let dx = BOX_W / 2.0 - (min_x + max_x) / 2.0 * k;
        let tf = |p: Point| (dx + p.x * k, BASE - p.y * k);
        let mut path = svg_path(&o.curves, tf);
        if d == 1 {
            path.push(' ');
            path.push_str(&foot_for_one(&o.curves, k, dx, &zero.curves));
        }
        std::fs::write(out.join(format!("hour_{d}.svg")), svg(&path, SILVER)).expect("write hour digit");
        std::fs::write(out.join(format!("min_{d}.svg")), svg(&path, CORAL)).expect("write minute digit");
    }
    println!("wrote hour_0..9.svg and min_0..9.svg to {}", out.display());
}

/// A flat foot (base bar) under the stem of the "1", as an extra subpath in picture units.
/// The stem is measured where it meets the baseline; the bar is centred on it,
/// as wide as the "0" and one stem tall, and wound the same way as the glyph's outer contour so the
/// two fill as one shape (no seam, no hole) under the nonzero fill rule.
fn foot_for_one(curves: &[OutlineCurve], k: f32, dx: f32, zero: &[OutlineCurve]) -> String {
    let (centre, half, stem) = foot_span(curves, zero);
    let (x0, x1) = (dx + (centre - half) * k, dx + (centre + half) * k);
    let (y1, y0) = (BASE, BASE - stem * 0.92 * k);
    // winding of the glyph's outer contour (largest area), in picture coordinates
    let sign = outer_winding(curves, k, dx);
    let rect = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)];
    let rect_area: f32 = (0..4).map(|i| { let (a, b) = (rect[i], rect[(i + 1) % 4]); a.0 * b.1 - b.0 * a.1 }).sum();
    let pts: Vec<(f32, f32)> = if (rect_area > 0.0) == (sign > 0.0) { rect.to_vec() } else { rect.iter().rev().copied().collect() };
    let mut d = String::new();
    for (i, (x, y)) in pts.iter().enumerate() {
        let _ = write!(d, "{}{x:.2} {y:.2} ", if i == 0 { "M" } else { "L" });
    }
    d.push('Z');
    d
}

/// Where the foot of the "1" goes, in font units: (centre x, half width, stem width).
fn foot_span(curves: &[OutlineCurve], zero: &[OutlineCurve]) -> (f32, f32, f32) {
    let (zero_l, _, zero_r, cap) = ink(zero);
    // points on the baseline belong to the bottom of the stem
    let mut lo = f32::MAX;
    let mut hi = f32::MIN;
    for c in curves {
        let pts: Vec<&Point> = match c {
            OutlineCurve::Line(a, e) => vec![a, e],
            OutlineCurve::Quad(a, q, e) => vec![a, q, e],
            OutlineCurve::Cubic(a, q, r, e) => vec![a, q, r, e],
        };
        for p in pts {
            if p.y.abs() <= cap * 0.02 {
                lo = lo.min(p.x);
                hi = hi.max(p.x);
            }
        }
    }
    let stem = (hi - lo).max(cap * 0.1);
    let centre = (lo + hi) / 2.0;
    // as wide as the 0
    let half = (zero_r - zero_l) / 2.0;
    (centre, half, stem)
}

/// Sign of the signed area of the largest contour (its endpoints), in picture coordinates.
fn outer_winding(curves: &[OutlineCurve], k: f32, dx: f32) -> f32 {
    let tf = |p: &Point| (dx + p.x * k, BASE - p.y * k);
    let mut contours: Vec<Vec<(f32, f32)>> = Vec::new();
    let mut last: Option<Point> = None;
    for c in curves {
        let (a, e) = match c {
            OutlineCurve::Line(a, e) | OutlineCurve::Quad(a, _, e) | OutlineCurve::Cubic(a, _, _, e) => (a, e),
        };
        if last.map_or(true, |l| (l.x - a.x).abs() > 0.01 || (l.y - a.y).abs() > 0.01) {
            contours.push(vec![tf(a)]);
        }
        contours.last_mut().unwrap().push(tf(e));
        last = Some(*e);
    }
    let area = |c: &Vec<(f32, f32)>| -> f32 { (0..c.len()).map(|i| { let (a, b) = (c[i], c[(i + 1) % c.len()]); a.0 * b.1 - b.0 * a.1 }).sum::<f32>() / 2.0 };
    contours.iter().map(area).fold(0.0f32, |best, a| if a.abs() > best.abs() { a } else { best })
}

/// Extent of an outline's points in font units: (min x, min y, max x, max y).
fn ink(curves: &[OutlineCurve]) -> (f32, f32, f32, f32) {
    let mut b = (f32::MAX, f32::MAX, f32::MIN, f32::MIN);
    let mut add = |p: &Point| {
        b.0 = b.0.min(p.x);
        b.1 = b.1.min(p.y);
        b.2 = b.2.max(p.x);
        b.3 = b.3.max(p.y);
    };
    for c in curves {
        match c {
            OutlineCurve::Line(a, e) => [a, e].into_iter().for_each(&mut add),
            OutlineCurve::Quad(a, q, e) => [a, q, e].into_iter().for_each(&mut add),
            OutlineCurve::Cubic(a, q, r, e) => [a, q, r, e].into_iter().for_each(&mut add),
        }
    }
    b
}

/// Outline curves (font units, y up) as SVG path data, a new subpath wherever a contour starts.
fn svg_path(curves: &[OutlineCurve], tf: impl Fn(Point) -> (f32, f32)) -> String {
    let mut d = String::new();
    let mut last: Option<Point> = None;
    let near = |a: Point, b: Point| (a.x - b.x).abs() < 0.01 && (a.y - b.y).abs() < 0.01;
    for c in curves {
        let start = match c {
            OutlineCurve::Line(a, _) | OutlineCurve::Quad(a, _, _) | OutlineCurve::Cubic(a, _, _, _) => *a,
        };
        if last.map_or(true, |l| !near(l, start)) {
            if last.is_some() {
                d.push_str("Z ");
            }
            let (x, y) = tf(start);
            let _ = write!(d, "M{x:.2} {y:.2} ");
        }
        match c {
            OutlineCurve::Line(_, b) => {
                let (x, y) = tf(*b);
                let _ = write!(d, "L{x:.2} {y:.2} ");
                last = Some(*b);
            }
            OutlineCurve::Quad(_, b, e) => {
                let ((bx, by), (ex, ey)) = (tf(*b), tf(*e));
                let _ = write!(d, "Q{bx:.2} {by:.2} {ex:.2} {ey:.2} ");
                last = Some(*e);
            }
            OutlineCurve::Cubic(_, b, c2, e) => {
                let ((bx, by), (cx, cy), (ex, ey)) = (tf(*b), tf(*c2), tf(*e));
                let _ = write!(d, "C{bx:.2} {by:.2} {cx:.2} {cy:.2} {ex:.2} {ey:.2} ");
                last = Some(*e);
            }
        }
    }
    if last.is_some() {
        d.push('Z');
    }
    d
}

fn svg(path: &str, stops: &[(&str, &str)]) -> String {
    let mut s = String::new();
    let _ = writeln!(s, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>");
    let _ = writeln!(s, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"{BOX_W}\" height=\"{BOX_H}\" viewBox=\"0 0 {BOX_W} {BOX_H}\">");
    let _ = writeln!(s, "  <!-- digit outline from Rajdhani SemiBold (SIL Open Font License 1.1) -->");
    let _ = writeln!(s, "  <defs>");
    let _ = writeln!(s, "    <linearGradient id=\"grad\" x1=\"0%\" y1=\"0%\" x2=\"0%\" y2=\"100%\">");
    for (o, c) in stops {
        let _ = writeln!(s, "      <stop offset=\"{o}\" stop-color=\"{c}\"/>");
    }
    let _ = writeln!(s, "    </linearGradient>");
    let _ = writeln!(s, "    <filter id=\"shadow\" x=\"-30%\" y=\"-30%\" width=\"160%\" height=\"160%\">");
    let _ = writeln!(s, "      <feGaussianBlur in=\"SourceAlpha\" stdDeviation=\"4\"/>");
    let _ = writeln!(s, "      <feOffset dx=\"0\" dy=\"3\"/>");
    let _ = writeln!(s, "      <feComponentTransfer><feFuncA type=\"linear\" slope=\"0.70\"/></feComponentTransfer>");
    let _ = writeln!(s, "      <feMerge><feMergeNode/><feMergeNode in=\"SourceGraphic\"/></feMerge>");
    let _ = writeln!(s, "    </filter>");
    let _ = writeln!(s, "  </defs>");
    let _ = writeln!(s, "  <path d=\"{path}\" fill=\"url(#grad)\" fill-rule=\"nonzero\" filter=\"url(#shadow)\"/>");
    let _ = writeln!(s, "</svg>");
    s
}
