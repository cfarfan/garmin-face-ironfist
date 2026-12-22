//! Draws the 60 marks of the Gauge Field seconds ring as small white pictures, one set per
//! fēnix 8 screen size, each placed at its exact spot on that screen. The face colours them on
//! the watch (Dc.drawBitmap2 with a tint: the theme's gradient when lit, a dark track when not),
//! so the marks keep the same clean, evenly smoothed edges at every angle.
//!
//! Writes, for each watch:
//!   resources-<watch>/secsegs/sec_sheet.png   the 60 marks in one sheet (10 per row, equal cells), white,
//!                                             alpha = how much of the pixel the mark covers
//!   resources-<watch>/secsegs/secsegs.xml     the sheet, and SecSegPos: "x,y,..." each mark's top-left
//!                                             corner on the screen, then the cell width and height
//! One sheet instead of 60 pictures: each loaded picture costs the watch ~300 bytes.
//!
//! The geometry matches drawBottom in GaugeFieldView.mc (454-unit design grid):
//! centre (width / 2, 365), ring radius 39, marks from 36.1 to 46 (inside the black border),
//! 3.84 of every 6 degrees, mark 0 at 12 o'clock.
//!
//! Usage: cargo run --release --manifest-path generators/Cargo.toml --bin make_sec_segments

use std::fmt::Write as _;
use std::path::PathBuf;

const DEVICES: [(&str, f64); 3] = [("fenix843mm", 416.0), ("fenix847mm", 454.0), ("fenix8solar47mm", 260.0)];
const SAMPLES: usize = 16; // per pixel side: 256 coverage samples

fn main() {
    let app = PathBuf::from(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf();
    let face = app.clone();
    for (dev, width) in DEVICES {
        let s = width / 454.0;
        let cx = (width as i64 / 2) as f64; // the face uses the whole-pixel centre (w / 2)
        let cy = 365.0 * s;
        let ring = 39.0 * s;
        // 9.9 long (ending inside the black border), 3.84 of every 6 degrees wide
        let (r_in, r_out) = (ring - 2.9 * s, ring + 7.0 * s);
        let half = 1.92f64.to_radians();
        let dir = face.join(format!("resources-{dev}")).join("secsegs");
        std::fs::create_dir_all(&dir).expect("make the folder");
        // pictures of the earlier one-file-per-mark layout
        for i in 0..60 {
            let _ = std::fs::remove_file(dir.join(format!("sec_{i:02}.png")));
        }
        let mut marks = vec![];
        let mut pos = vec![];
        for i in 0..60 {
            let a = (i as f64 * 6.0 - 90.0).to_radians();
            // the mark: an annular sector, its arcs as several points
            let mut poly = vec![];
            for k in 0..=4 {
                let t = a - half + 2.0 * half * k as f64 / 4.0;
                poly.push((cx + r_out * t.cos(), cy + r_out * t.sin()));
            }
            for k in (0..=4).rev() {
                let t = a - half + 2.0 * half * k as f64 / 4.0;
                poly.push((cx + r_in * t.cos(), cy + r_in * t.sin()));
            }
            let min_x = poly.iter().map(|p| p.0).fold(f64::MAX, f64::min).floor() as i64;
            let min_y = poly.iter().map(|p| p.1).fold(f64::MAX, f64::min).floor() as i64;
            let max_x = poly.iter().map(|p| p.0).fold(f64::MIN, f64::max).ceil() as i64;
            let max_y = poly.iter().map(|p| p.1).fold(f64::MIN, f64::max).ceil() as i64;
            let (w, h) = ((max_x - min_x) as u32, (max_y - min_y) as u32);
            let mut alpha = vec![0u8; (w * h) as usize];
            for py in 0..h {
                for px in 0..w {
                    let mut hit = 0usize;
                    for sy in 0..SAMPLES {
                        for sx in 0..SAMPLES {
                            let x = min_x as f64 + px as f64 + (sx as f64 + 0.5) / SAMPLES as f64;
                            let y = min_y as f64 + py as f64 + (sy as f64 + 0.5) / SAMPLES as f64;
                            if inside(&poly, x, y) {
                                hit += 1;
                            }
                        }
                    }
                    alpha[(py * w + px) as usize] = ((hit * 255 + SAMPLES * SAMPLES / 2) / (SAMPLES * SAMPLES)) as u8;
                }
            }
            marks.push((w, h, alpha));
            pos.push(format!("{min_x},{min_y}"));
        }
        // one sheet: 10 marks per row in equal cells (each mark at its cell's top-left corner, the
        // rest transparent), so the watch holds one picture instead of 60 (each costs ~300 bytes)
        let (cell_w, cell_h) = (marks.iter().map(|m| m.0).max().unwrap(), marks.iter().map(|m| m.1).max().unwrap());
        write_sheet(&dir.join("sec_sheet.png"), &marks, 10, cell_w, cell_h);
        let mut xml = String::from("<resources>\n    <drawables>\n");
        xml.push_str("        <bitmap id=\"SecSheet\" filename=\"sec_sheet.png\" packingFormat=\"png\" dithering=\"none\" />\n");
        xml.push_str("    </drawables>\n    <strings>\n");
        let _ = writeln!(xml, "        <string id=\"SecSegPos\">{},{cell_w},{cell_h}</string>", pos.join(","));
        xml.push_str("    </strings>\n</resources>\n");
        std::fs::write(dir.join("secsegs.xml"), xml).expect("write xml");
        println!("{dev}: 60 marks written to {} ({cell_w} x {cell_h} cells)", dir.display());
    }
    // the earlier per-mark id list is no longer needed
    let _ = std::fs::remove_file(face.join("source/SecSegs.mc"));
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


/// Even-odd point-in-polygon test.
fn inside(poly: &[(f64, f64)], x: f64, y: f64) -> bool {
    let mut c = false;
    let mut j = poly.len() - 1;
    for i in 0..poly.len() {
        let (xi, yi) = poly[i];
        let (xj, yj) = poly[j];
        if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi {
            c = !c;
        }
        j = i;
    }
    c
}
