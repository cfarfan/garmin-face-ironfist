//! Renders the Gauge Field number font (Quantico Regular by Matthew Desmond, an open-source font under the
//! SIL Open Font License) into Garmin custom fonts: AngelCode BMFont text files (.fnt) with a PNG
//! glyph sheet, one set per fēnix 8 screen size, plus a fonts.xml for each.
//!
//! Usage (from app/):  cargo run --release --example make_bmfont
//!
//! Sizes are cap heights on the 454-pixel design grid: L = corner values and seconds,
//! M = dial values, S = date and battery. Units ("m", "hPa") are drawn by the face in the
//! watch's own font, so only digits and number punctuation are included.

use ab_glyph::{Font, FontVec, PxScale, ScaleFont};
use std::path::{Path, PathBuf};

const FONT_FILE: &str = "faces/gauge-field/fonts-src/Quantico-Regular.ttf";
const CHARS: &str = "0123456789,.%°-:/+ ";
// The month and day beside the seconds ring: Rajdhani Regular (400), SIL Open Font License.
const DATE_FONT_FILE: &str = "faces/gauge-field/fonts-src/Rajdhani-Regular.ttf";
const DATE_CHARS: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ";
const DATE_CAP: f32 = 15.0;
// Small labels ("SEC" in the seconds ring): Rajdhani SemiBold (600), SIL Open Font License.
const LABEL_FONT_FILE: &str = "faces/gauge-field/fonts-src/Rajdhani-SemiBold.ttf";
const LABEL_CHARS: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+ "; // and the notification count
const LABEL_CAP: f32 = 12.0;
// C = corner values (20% smaller than L)

// H = the header under the top gauge (20% over S)
const SIZES: [(&str, f32); 5] = [("L", 23.0), ("C", 18.4), ("M", 19.0), ("S", 12.0), ("H", 14.4)];
const DEVICES: [(&str, f32); 3] = [("fenix843mm", 416.0), ("fenix847mm", 454.0), ("fenix8solar47mm", 260.0)];

fn main() {
    let app = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let bytes = std::fs::read(app.join(FONT_FILE)).expect("read the font file");
    let font = FontVec::try_from_vec(bytes).expect("parse the font");
    let date_font = FontVec::try_from_vec(std::fs::read(app.join(DATE_FONT_FILE)).expect("read the date font")).expect("parse the date font");
    let label_font = FontVec::try_from_vec(std::fs::read(app.join(LABEL_FONT_FILE)).expect("read the label font")).expect("parse the label font");
    for (dev, width) in DEVICES {
        let dir = app.join("faces/gauge-field").join(format!("resources-{dev}")).join("fonts");
        std::fs::create_dir_all(&dir).expect("make the fonts folder");
        // remove sheets of an earlier font
        for old in ["ocr_l", "ocr_m", "ocr_s"] {
            let _ = std::fs::remove_file(dir.join(format!("{old}.fnt")));
            let _ = std::fs::remove_file(dir.join(format!("{old}.png")));
        }
        let mut xml = String::from("<fonts>\n");
        for (key, cap) in SIZES {
            let cap_px = (cap * width / 454.0).round().max(6.0);
            let name = format!("num_{}", key.to_lowercase());
            build(&font, &dir, &name, cap_px, CHARS);
            xml.push_str(&format!("    <font id=\"Num{key}\" filename=\"{name}.fnt\" antialias=\"true\" />\n"));
        }
        // month and day: Rajdhani Regular, capitals and digits
        let date_px = (DATE_CAP * width / 454.0).round().max(6.0);
        build(&date_font, &dir, "date", date_px, DATE_CHARS);
        xml.push_str("    <font id=\"Date\" filename=\"date.fnt\" antialias=\"true\" />\n");
        // small labels: Rajdhani SemiBold capitals
        let label_px = (LABEL_CAP * width / 454.0).round().max(6.0);
        build(&label_font, &dir, "label", label_px, LABEL_CHARS);
        xml.push_str("    <font id=\"Label\" filename=\"label.fnt\" antialias=\"true\" />\n");
        xml.push_str("</fonts>\n");
        std::fs::write(dir.join("fonts.xml"), xml).expect("write fonts.xml");
        println!("{dev}: fonts written to {}", dir.display());
    }
}

/// The scale at which the digit "0" is `cap_px` pixels tall.
fn scale_for_cap(font: &FontVec, cap_px: f32) -> PxScale {
    let probe = PxScale::from(100.0);
    let g = font.glyph_id('0').with_scale_and_position(probe, ab_glyph::point(0.0, 0.0));
    let h = font.outline_glyph(g).map(|o| o.px_bounds().height()).unwrap_or(70.0);
    PxScale::from(100.0 * cap_px / h)
}

fn build(font: &FontVec, dir: &Path, name: &str, cap_px: f32, chars: &str) {
    let scale = scale_for_cap(font, cap_px);
    let sf = font.as_scaled(scale);
    let ascent = sf.ascent();
    let line_height = (sf.ascent() - sf.descent() + sf.line_gap()).ceil() as i32;
    let base = ascent.round() as i32;

    struct Cell {
        ch: char,
        w: u32,
        h: u32,
        cov: Vec<u8>,
        xoff: i32,
        yoff: i32,
        adv: i32,
    }
    let mut cells = Vec::new();
    for ch in chars.chars() {
        let id = font.glyph_id(ch);
        let adv = sf.h_advance(id).round() as i32;
        let glyph = id.with_scale_and_position(scale, ab_glyph::point(0.0, ascent));
        match font.outline_glyph(glyph) {
            Some(o) => {
                let b = o.px_bounds();
                let (w, h) = (b.width().ceil() as u32, b.height().ceil() as u32);
                let mut cov = vec![0u8; (w * h) as usize];
                o.draw(|x, y, c| {
                    if x < w && y < h {
                        cov[(y * w + x) as usize] = (c.clamp(0.0, 1.0) * 255.0).round() as u8;
                    }
                });
                cells.push(Cell { ch, w, h, cov, xoff: b.min.x.floor() as i32, yoff: b.min.y.floor() as i32, adv });
            }
            None => cells.push(Cell { ch, w: 1, h: 1, cov: vec![0], xoff: 0, yoff: 0, adv }),
        }
    }

    // one-row sheet with 1-pixel gaps, white glyphs on transparency
    let sheet_w: u32 = cells.iter().map(|c| c.w + 1).sum::<u32>() + 1;
    let sheet_h: u32 = cells.iter().map(|c| c.h).max().unwrap_or(1) + 2;
    let mut rgba = vec![0u8; (sheet_w * sheet_h * 4) as usize];
    let mut lines = Vec::new();
    let mut x = 1u32;
    for c in &cells {
        for yy in 0..c.h {
            for xx in 0..c.w {
                let i = (((yy + 1) * sheet_w + x + xx) * 4) as usize;
                rgba[i] = 255;
                rgba[i + 1] = 255;
                rgba[i + 2] = 255;
                rgba[i + 3] = c.cov[(yy * c.w + xx) as usize];
            }
        }
        lines.push(format!(
            "char id={} x={} y=1 width={} height={} xoffset={} yoffset={} xadvance={} page=0 chnl=15",
            c.ch as u32, x, c.w, c.h, c.xoff, c.yoff, c.adv
        ));
        x += c.w + 1;
    }

    let file = std::fs::File::create(dir.join(format!("{name}.png"))).expect("create png");
    let mut enc = png::Encoder::new(std::io::BufWriter::new(file), sheet_w, sheet_h);
    enc.set_color(png::ColorType::Rgba);
    enc.set_depth(png::BitDepth::Eight);
    enc.write_header().and_then(|mut w| w.write_image_data(&rgba)).expect("write png");

    let mut fnt = format!(
        "info face=\"GaugeNumbers\" size={line_height} bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1\n\
         common lineHeight={line_height} base={base} scaleW={sheet_w} scaleH={sheet_h} pages=1 packed=0\n\
         page id=0 file=\"{name}.png\"\n\
         chars count={}\n",
        lines.len()
    );
    for l in lines {
        fnt.push_str(&l);
        fnt.push('\n');
    }
    std::fs::write(dir.join(format!("{name}.fnt")), fnt).expect("write fnt");
}
