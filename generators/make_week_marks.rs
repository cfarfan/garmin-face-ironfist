//! Draws the seven day-of-week letters along the bottom edge of the Iron Fist face as small white
//! pictures, one set per fēnix 8 screen size, each already turned to follow the circle and
//! placed at its exact pixel spot. The face only places and tints them (Dc.drawBitmap2 with
//! :tintColor), instead of turning seven letter outlines on every screen update, which was
//! more than half of all its work.
//!
//! Writes, for each watch:
//!   resources-<watch>/week/week_sheet_s.png, week_sheet_m.png   the 7 letters side by side in
//!                                    equal cells, white, alpha = letter coverage (weeks starting
//!                                    on Sunday, and on Monday); one sheet costs far less of the
//!                                    face's memory than 7 pictures
//!   resources-<watch>/week/week.xml  the sheets, and WeekPosS / WeekPosM: "x,y,..." top-left
//!                                    corners on the screen, then the cell width and height
//! and source/WeekMarks.mc, which gives the face the set for its week start.
//!
//! The geometry matches drawDateWeek in GaugeFieldView.mc (454-unit design grid): centre
//! (width / 2, height / 2 + 5.5), radius width / 2 - 21, 67.5 degrees across the bottom, capital
//! height 12; letters from Rajdhani SemiBold (SIL Open Font License), tops toward the centre.
//!
//! Usage: cargo run --release --manifest-path generators/Cargo.toml --bin make_week_marks

use ab_glyph::{Font, FontVec, OutlineCurve, Point};
use std::fmt::Write as _;
use std::path::PathBuf;

const FONT_FILE: &str = "fonts-src/Rajdhani-SemiBold.ttf";
const DEVICES: [(&str, f64); 3] = [("fenix843mm", 416.0), ("fenix847mm", 454.0), ("fenix8solar47mm", 260.0)];
// two orders, as the "Week starts on" setting chooses: Sunday first and Monday first
const SETS: [(&str, [char; 7]); 2] = [("S", ['S', 'M', 'T', 'W', 'T', 'F', 'S']), ("M", ['M', 'T', 'W', 'T', 'F', 'S', 'S'])];
const SAMPLES: usize = 16;

fn main() {
    let app = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf();
    let face = app.clone();
    let font = FontVec::try_from_vec(std::fs::read(app.join(FONT_FILE)).expect("read the font")).expect("parse the font");
    let cap = {
        let h = font.outline(font.glyph_id('H')).expect("the font has an H");
        let (_, lo, _, hi) = extent(&h.curves);
        (hi - lo) as f64
    };
    for (dev, width) in DEVICES {
        let s = width / 454.0;
        let cx = (width as i64 / 2) as f64; // the face uses whole-pixel centres (w / 2, h / 2)
        let cy = (width as i64 / 2) as f64;
        let ay = cy + 5.5 * s;
        let rad = width / 2.0 - 21.0 * s;
        let span = 67.5f64;
        let step = span / 6.0;
        let h = 12.0 * s; // capital height in pixels
        let dir = face.join(format!("resources-{dev}")).join("week");
        std::fs::create_dir_all(&dir).expect("make the folder");
        let mut xml = String::from("<resources>\n    <drawables>\n");
        // pictures of an earlier single set
        for d in 0..7 {
            let _ = std::fs::remove_file(dir.join(format!("week_{d}.png")));
        }
        let mut strings = String::new();
        for (set, letters) in SETS {
        let mut pos = vec![];
        let mut marks: Vec<(u32, u32, Vec<u8>)> = vec![];
        for (d, &ch) in letters.iter().enumerate() {
            let a = (90.0 + span / 2.0 - d as f64 * step).to_radians();
            let (dx, dy) = (cx + rad * a.cos(), ay + rad * a.sin());
            // letter x runs along the circle, letter y (up) toward the centre
            let (rx, ry) = (h * a.sin(), -h * a.cos());
            let (ux, uy) = (-h * a.cos(), -h * a.sin());
            let o = font.outline(font.glyph_id(ch)).expect("the font has the letter");
            let (x0, _, x1, _) = extent(&o.curves);
            let mid = ((x0 + x1) / 2.0) as f64;
            let polys: Vec<Vec<(f64, f64)>> = flatten(&o.curves)
                .into_iter()
                .map(|c| {
                    c.into_iter()
                        .map(|p| {
                            let gx = (p.x as f64 - mid) / cap;
                            let gy = p.y as f64 / cap - 0.5;
                            (dx + gx * rx + gy * ux, dy + gx * ry + gy * uy)
                        })
                        .collect()
                })
                .collect();
            let all = polys.iter().flatten();
            let min_x = all.clone().map(|p| p.0).fold(f64::MAX, f64::min).floor() as i64 - 1;
            let min_y = all.clone().map(|p| p.1).fold(f64::MAX, f64::min).floor() as i64 - 1;
            let max_x = all.clone().map(|p| p.0).fold(f64::MIN, f64::max).ceil() as i64 + 1;
            let max_y = all.map(|p| p.1).fold(f64::MIN, f64::max).ceil() as i64 + 1;
            let (w, hh) = ((max_x - min_x) as u32, (max_y - min_y) as u32);
            let mut alpha = vec![0u8; (w * hh) as usize];
            for py in 0..hh {
                for px in 0..w {
                    let mut hit = 0usize;
                    for sy in 0..SAMPLES {
                        for sx in 0..SAMPLES {
                            let x = min_x as f64 + px as f64 + (sx as f64 + 0.5) / SAMPLES as f64;
                            let y = min_y as f64 + py as f64 + (sy as f64 + 0.5) / SAMPLES as f64;
                            if inside(&polys, x, y) {
                                hit += 1;
                            }
                        }
                    }
                    alpha[(py * w + px) as usize] = ((hit * 255 + SAMPLES * SAMPLES / 2) / (SAMPLES * SAMPLES)) as u8;
                }
            }
            // pictures of the one-picture-per-letter layout
            let _ = std::fs::remove_file(dir.join(format!("week_{}_{d}.png", set.to_lowercase())));
            marks.push((w, hh, alpha));
            pos.push(format!("{min_x},{min_y}"));
        }
        // one sheet per order: the 7 letters side by side in equal cells (each at its cell's
        // top-left corner); one picture costs far less of the face's memory than seven
        let (cell_w, cell_h) = (marks.iter().map(|m| m.0).max().unwrap(), marks.iter().map(|m| m.1).max().unwrap());
        let name = format!("week_sheet_{}.png", set.to_lowercase());
        write_sheet(&dir.join(&name), &marks, 7, cell_w, cell_h);
        let _ = writeln!(xml, "        <bitmap id=\"WeekSheet{set}\" filename=\"{name}\" packingFormat=\"png\" dithering=\"none\" />");
        let _ = writeln!(strings, "        <string id=\"WeekPos{set}\">{},{cell_w},{cell_h}</string>", pos.join(","));
        }
        xml.push_str("    </drawables>\n    <strings>\n");
        xml.push_str(&strings);
        xml.push_str("    </strings>\n</resources>\n");
        std::fs::write(dir.join("week.xml"), xml).expect("write xml");
        println!("{dev}: 2 x 7 day letters written to {}", dir.display());
    }
    // ids built only when asked for (module constants would sit in memory all the time)
    let mut mc = String::from("// Generated by generators/make_week_marks.rs: the day-of-week letter pictures (one set per watch).\n\nimport Toybox.Lang;\n\nmodule WeekMarks {\n");
    mc.push_str("    //! [the sheet of 7 letters (side by side in equal cells), the string resource with their\n    //! top-left corners then the cell width and height], for weeks that start on Monday (monday) or Sunday.\n    function set(monday as Boolean) as Array {\n");
    let list = |set: &str| -> String { format!("[Rez.Drawables.WeekSheet{set}, Rez.Strings.WeekPos{set}]") };
    let _ = writeln!(mc, "        if (monday) {{\n            return {};\n        }}", list("M"));
    let _ = writeln!(mc, "        return {};", list("S"));
    mc.push_str("    }\n}\n");
    std::fs::write(face.join("source/WeekMarks.mc"), mc).expect("write WeekMarks.mc");
    println!("wrote source/WeekMarks.mc");
}

/// Contours as point lists, curves cut into 8 straight pieces.
fn flatten(curves: &[OutlineCurve]) -> Vec<Vec<Point>> {
    let n = 8;
    let mut out: Vec<Vec<Point>> = vec![];
    let mut last: Option<Point> = None;
    for c in curves {
        let start = match c {
            OutlineCurve::Line(a, _) | OutlineCurve::Quad(a, _, _) | OutlineCurve::Cubic(a, _, _, _) => *a,
        };
        if last.map_or(true, |l| (l.x - start.x).abs() > 0.01 || (l.y - start.y).abs() > 0.01) {
            out.push(vec![start]);
        }
        let cur = out.last_mut().unwrap();
        match c {
            OutlineCurve::Line(_, e) => cur.push(*e),
            OutlineCurve::Quad(a, q, e) => {
                for i in 1..=n {
                    let t = i as f32 / n as f32;
                    let u = 1.0 - t;
                    cur.push(Point { x: u * u * a.x + 2.0 * u * t * q.x + t * t * e.x, y: u * u * a.y + 2.0 * u * t * q.y + t * t * e.y });
                }
            }
            OutlineCurve::Cubic(a, q, r, e) => {
                for i in 1..=n {
                    let t = i as f32 / n as f32;
                    let u = 1.0 - t;
                    cur.push(Point {
                        x: u * u * u * a.x + 3.0 * u * u * t * q.x + 3.0 * u * t * t * r.x + t * t * t * e.x,
                        y: u * u * u * a.y + 3.0 * u * u * t * q.y + 3.0 * u * t * t * r.y + t * t * t * e.y,
                    });
                }
            }
        }
        last = Some(*cur.last().unwrap());
    }
    out
}

/// Even-odd point-in-polygon over all contours.
fn inside(polys: &[Vec<(f64, f64)>], x: f64, y: f64) -> bool {
    let mut c = false;
    for poly in polys {
        let mut j = poly.len() - 1;
        for i in 0..poly.len() {
            let (xi, yi) = poly[i];
            let (xj, yj) = poly[j];
            if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi {
                c = !c;
            }
            j = i;
        }
    }
    c
}

/// Extent of an outline's points in font units: (min x, min y, max x, max y).
fn extent(curves: &[OutlineCurve]) -> (f32, f32, f32, f32) {
    let mut b = (f32::MAX, f32::MAX, f32::MIN, f32::MIN);
    for c in curves {
        let pts: Vec<&Point> = match c {
            OutlineCurve::Line(a, e) => vec![a, e],
            OutlineCurve::Quad(a, q, e) => vec![a, q, e],
            OutlineCurve::Cubic(a, q, r, e) => vec![a, q, r, e],
        };
        for p in pts {
            b.0 = b.0.min(p.x);
            b.1 = b.1.min(p.y);
            b.2 = b.2.max(p.x);
            b.3 = b.3.max(p.y);
        }
    }
    b
}
/// White pictures (alpha only) in a sheet of `cols` columns of cell_w x cell_h cells.
fn write_sheet(path: &std::path::Path, items: &[(u32, u32, Vec<u8>)], cols: u32, cell_w: u32, cell_h: u32) {
    let rows = (items.len() as u32 + cols - 1) / cols;
    let (w, h) = (cols * cell_w, rows * cell_h);
    let mut rgba = vec![0u8; (w * h * 4) as usize];
    for (i, (iw, ih, alpha)) in items.iter().enumerate() {
        let (ox, oy) = ((i as u32 % cols) * cell_w, (i as u32 / cols) * cell_h);
        for y in 0..*ih {
            for x in 0..*iw {
                let o = (((oy + y) * w + ox + x) * 4) as usize;
                rgba[o..o + 3].copy_from_slice(&[255, 255, 255]);
                rgba[o + 3] = alpha[(y * iw + x) as usize];
            }
        }
    }
    for p in rgba.chunks_mut(4) {
        if p[3] == 0 {
            p[0] = 255;
            p[1] = 255;
            p[2] = 255;
        }
    }
    let file = std::fs::File::create(path).expect("create png");
    let mut enc = png::Encoder::new(std::io::BufWriter::new(file), w, h);
    enc.set_color(png::ColorType::Rgba);
    enc.set_depth(png::BitDepth::Eight);
    enc.write_header().and_then(|mut wr| wr.write_image_data(&rgba)).expect("write png");
}
