// Writes the SVG artwork of the Gauge Field face into faces/gauge-field/resources/drawables:
//   dial_bg.svg            static background (shaded slate, centre column, warm plates, dial recesses, bezel)
//   hour_0..9.svg          big hour digits (brushed silver) - an original chamfered digit set
//   min_0..9.svg           big minute digits (orange)
//   ico_*.svg              small icons (mountain, flame, stairs, thermometer, battery)
// Garmin's resource compiler turns each SVG into a bitmap, scaled to the screen (drawables.xml).
// Usage: node tools/make_gauge_field_svgs.js
//
// The face now uses the background (dial_bg.svg) and digit artwork (hour_*, min_*) from the
// person's own Iron Fist project, copied into the drawables folder. This script leaves those
// files alone unless run with --own-artwork, which writes the earlier Gauge Field versions.
const fs = require("fs");
const path = require("path");

const out = path.join(__dirname, "..", "faces", "gauge-field", "resources", "drawables");
fs.mkdirSync(out, { recursive: true });
const ownArtwork = process.argv.includes("--own-artwork");
const keep = (name) => !ownArtwork && (name === "dial_bg.svg" || /^(hour|min)_\d\.svg$/.test(name));
const write = (name, body) => { if (!keep(name)) fs.writeFileSync(path.join(out, name), body.trim() + "\n"); };

// ---------------------------------------------------------------- background
// Drawn on a 1000 x 1000 canvas: centre (500, 500), radius 500. All positions match
// the fractions of the radius used in GaugeFieldView.mc.
const C = 500;
const R = 500;
const f = (v) => (C + v * R).toFixed(1);
function recess(cx, cy, rad, rim) {
  return `
  <circle cx="${cx}" cy="${cy}" r="${rad + 7}" fill="#050607"/>
  <circle cx="${cx}" cy="${cy}" r="${rad + 9}" fill="none" stroke="${rim}" stroke-width="2.5"/>
  <circle cx="${cx}" cy="${cy}" r="${rad}" fill="url(#face)"/>`;
}
const hw = 0.31 * R, top = C - 0.86 * R, bot = C + 0.86 * R, ch = 0.12 * R;
const column = [
  [C - hw, top + ch], [C - hw + ch, top], [C + hw - ch, top], [C + hw, top + ch],
  [C + hw, bot - ch], [C + hw - ch, bot], [C - hw + ch, bot], [C - hw, bot - ch],
].map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ");
const pt = C - 0.215 * R, pb = C + 0.215 * R, inner = hw + 0.025 * R, bev = 0.06 * R;
const plate = (s) => [
  [C - s * R, pt], [C - s * (inner + bev), pt], [C - s * inner, pt + bev],
  [C - s * inner, pb - bev], [C - s * (inner + bev), pb], [C - s * R, pb],
].map((p) => p.map((v) => v.toFixed(1)).join(",")).join(" ");
const dialX = 0.64 * R, dialR = 0.205 * R, secY = C + 0.6 * R, secR = 0.155 * R;

write("dial_bg.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1000" viewBox="0 0 1000 1000">
  <defs>
    <radialGradient id="slate" cx="500" cy="470" r="500" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#26364A"/>
      <stop offset="0.55" stop-color="#18232F"/>
      <stop offset="1" stop-color="#0A0F15"/>
    </radialGradient>
    <linearGradient id="column" x1="0" y1="${top}" x2="0" y2="${bot}" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#191F26"/>
      <stop offset="1" stop-color="#08090B"/>
    </linearGradient>
    <linearGradient id="plate" x1="0" y1="${pt}" x2="0" y2="${pb}" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#3B271B"/>
      <stop offset="0.45" stop-color="#26180F"/>
      <stop offset="1" stop-color="#100A06"/>
    </linearGradient>
    <radialGradient id="face" cx="0.5" cy="0.35" r="0.7">
      <stop offset="0" stop-color="#171B21"/>
      <stop offset="1" stop-color="#0A0C0F"/>
    </radialGradient>
    <clipPath id="dial"><circle cx="500" cy="500" r="500"/></clipPath>
  </defs>
  <rect width="1000" height="1000" fill="#000000"/>
  <g clip-path="url(#dial)">
    <circle cx="500" cy="500" r="497" fill="url(#slate)"/>
    <polygon points="${column}" fill="url(#column)"/>
    <line x1="${C - hw}" y1="${f(-0.62)}" x2="${C - hw}" y2="${f(0.44)}" stroke="#3A4757" stroke-width="3"/>
    <line x1="${C + hw}" y1="${f(-0.62)}" x2="${C + hw}" y2="${f(0.44)}" stroke="#3A4757" stroke-width="3"/>
    <polygon points="${plate(1)}" fill="url(#plate)"/>
    <polygon points="${plate(-1)}" fill="url(#plate)"/>
    <line x1="0" y1="${pt}" x2="${C - inner - bev}" y2="${pt}" stroke="#8A5A3C" stroke-width="2.5"/>
    <line x1="${C + inner + bev}" y1="${pt}" x2="1000" y2="${pt}" stroke="#8A5A3C" stroke-width="2.5"/>
    <line x1="0" y1="${pb}" x2="${C - inner - bev}" y2="${pb}" stroke="#050302" stroke-width="2.5"/>
    <line x1="${C + inner + bev}" y1="${pb}" x2="1000" y2="${pb}" stroke="#050302" stroke-width="2.5"/>
    ${recess(C - dialX, C, dialR, "#4A3020")}
    ${recess(C + dialX, C, dialR, "#4A3020")}
    ${recess(C, secY, secR, "#33404C")}
    <circle cx="500" cy="500" r="${R - 0.05 * R}" fill="none" stroke="#000000" stroke-width="${0.12 * R}"/>
    <circle cx="500" cy="500" r="${0.885 * R}" fill="none" stroke="#2A323B" stroke-width="2"/>
  </g>
</svg>`);

// ---------------------------------------------------------------- digits
// An original tall digit set: monoline strokes on a 40 x 92 grid with softly rounded
// corners (stadium-shaped bowls). Each digit carries a soft drop shadow and a
// brushed-metal gradient with a bright top, a darker horizon and a light rim below.
const L = 12, Rt = 52, T = 12, M = 58, B = 104, K = 14; // K: corner radius
const skeleton = {
  0: `M${L + K},${T} H${Rt - K} Q${Rt},${T} ${Rt},${T + K} V${B - K} Q${Rt},${B} ${Rt - K},${B} H${L + K} Q${L},${B} ${L},${B - K} V${T + K} Q${L},${T} ${L + K},${T} Z`,
  1: `M${L + 10},${T + 14} L${Rt - 10},${T} V${B}`,
  2: `M${L},${T + K} Q${L},${T} ${L + K},${T} H${Rt - K} Q${Rt},${T} ${Rt},${T + K} V${M - K} Q${Rt},${M} ${Rt - K},${M} H${L + K} Q${L},${M} ${L},${M + K} V${B} H${Rt}`,
  3: `M${L},${T} H${Rt - K} Q${Rt},${T} ${Rt},${T + K} V${B - K} Q${Rt},${B} ${Rt - K},${B} H${L} M${L + 12},${M} H${Rt}`,
  4: `M${L + 4},${T} L${L},${M + 8} H${Rt} M${Rt - 10},${T + 26} V${B}`,
  5: `M${Rt},${T} H${L} V${M} H${Rt - K} Q${Rt},${M} ${Rt},${M + K} V${B - K} Q${Rt},${B} ${Rt - K},${B} H${L}`,
  6: `M${Rt},${T} H${L + K} Q${L},${T} ${L},${T + K} V${B - K} Q${L},${B} ${L + K},${B} H${Rt - K} Q${Rt},${B} ${Rt},${B - K} V${M + K} Q${Rt},${M} ${Rt - K},${M} H${L}`,
  7: `M${L},${T} H${Rt} V${T + 18} L${L + 14},${B}`,
  8: `M${L + K},${T} H${Rt - K} Q${Rt},${T} ${Rt},${T + K} V${B - K} Q${Rt},${B} ${Rt - K},${B} H${L + K} Q${L},${B} ${L},${B - K} V${T + K} Q${L},${T} ${L + K},${T} Z M${L},${M} H${Rt}`,
  9: `M${Rt},${M} H${L + K} Q${L},${M} ${L},${M - K} V${T + K} Q${L},${T} ${L + K},${T} H${Rt - K} Q${Rt},${T} ${Rt},${T + K} V${B - K} Q${Rt},${B} ${Rt - K},${B} H${L}`,
};
function digit(d, stops) {
  const p = skeleton[d];
  const stopTags = stops.map(([o, c]) => `<stop offset="${o}" stop-color="${c}"/>`).join("");
  return `
<svg xmlns="http://www.w3.org/2000/svg" width="68" height="122" viewBox="0 0 68 122">
  <defs>
    <linearGradient id="g" x1="0" y1="${T - 6}" x2="0" y2="${B + 6}" gradientUnits="userSpaceOnUse">${stopTags}</linearGradient>
  </defs>
  <path d="${p}" transform="translate(3,4)" fill="none" stroke="#000000" stroke-opacity="0.7" stroke-width="16" stroke-linejoin="round" stroke-linecap="butt"/>
  <path d="${p}" fill="none" stroke="url(#g)" stroke-width="15" stroke-linejoin="round" stroke-linecap="butt"/>
</svg>`;
}
const silver = [[0, "#FFFFFF"], [0.42, "#D9DFE5"], [0.5, "#8C97A2"], [0.58, "#B9C2CB"], [1, "#EEF1F4"]];
const orange = [[0, "#FFC896"], [0.42, "#FF8338"], [0.5, "#D9480C"], [0.58, "#F2661C"], [1, "#FFA05A"]];
for (let d = 0; d <= 9; d++) {
  write(`hour_${d}.svg`, digit(d, silver));
  write(`min_${d}.svg`, digit(d, orange));
}

// ---------------------------------------------------------------- icons (48 x 48, orange)
const icon = (name, body) => write(`ico_${name}.svg`, `
<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
  <defs>
    <linearGradient id="o" x1="0" y1="0" x2="0" y2="48" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FF9A55"/><stop offset="1" stop-color="#E2550F"/>
    </linearGradient>
  </defs>
  ${body}
</svg>`);
icon("mountain", `<path d="M2,42 L18,10 L26,24 L32,16 L46,42 Z" fill="url(#o)"/><path d="M18,10 L22,18 L18,16 L14,18 Z" fill="#FFE2CC"/>`);
icon("flame", `<path d="M24,3 C30,14 40,18 38,31 C37,40 31,45 24,45 C17,45 11,40 10,31 C9,23 15,19 17,11 C20,17 22,18 24,3 Z" fill="url(#o)"/><path d="M24,24 C27,30 31,32 30,37 C29,41 27,42 24,42 C21,42 18,40 18,36 C18,32 22,30 24,24 Z" fill="#2A1508"/>`);
icon("stairs", `<path d="M4,44 V34 H16 V24 H28 V14 H40 V4 H46 V44 Z" fill="url(#o)"/>`);
icon("thermo", `<rect x="19" y="3" width="10" height="30" rx="5" fill="url(#o)"/><circle cx="24" cy="36" r="9" fill="url(#o)"/><circle cx="24" cy="36" r="4" fill="#2A1508"/><path d="M31,9 H37 M31,15 H35 M31,21 H37" stroke="#FF9A55" stroke-width="2"/>`);
// icons for the selectable readings (original line-art shapes)
icon("steps", `<path d="M10,30 C8,20 12,8 18,8 C23,8 23,17 21,24 C20,28 19,31 19,34 Z" fill="url(#o)"/><ellipse cx="15" cy="40" rx="5" ry="4" fill="url(#o)"/><path d="M38,22 C40,12 36,4 30,4 C25,4 25,13 27,20 C28,24 29,27 29,30 Z" fill="url(#o)"/><ellipse cx="33" cy="36" rx="5" ry="4" fill="url(#o)"/>`);
icon("heart", `<path d="M24,43 L7,26 C2,21 3,12 10,9 C16,7 21,10 24,15 C27,10 32,7 38,9 C45,12 46,21 41,26 Z" fill="url(#o)"/><path d="M9,24 H18 L21,18 L26,30 L29,24 H39" fill="none" stroke="#2A1508" stroke-width="3" stroke-linejoin="round"/>`);
icon("route", `<circle cx="11" cy="37" r="6" fill="url(#o)"/><path d="M11,37 C11,24 36,30 36,16" fill="none" stroke="url(#o)" stroke-width="4" stroke-dasharray="5,4"/><path d="M36,4 C42,4 45,9 43,14 L36,26 L29,14 C27,9 30,4 36,4 Z" fill="url(#o)"/><circle cx="36" cy="12" r="3" fill="#2A1508"/>`);
icon("bolt", `<path d="M28,2 L9,27 H22 L18,46 L39,19 H26 Z" fill="url(#o)"/>`);
icon("bell", `<path d="M24,5 C32,5 36,12 36,20 V30 L41,36 H7 L12,30 V20 C12,12 16,5 24,5 Z" fill="url(#o)"/><circle cx="24" cy="41" r="4.5" fill="url(#o)"/>`);
icon("cell", `<rect x="13" y="6" width="22" height="38" rx="4" fill="none" stroke="url(#o)" stroke-width="4"/><rect x="19" y="2" width="10" height="5" rx="1.5" fill="url(#o)"/><rect x="17" y="24" width="14" height="16" rx="2" fill="url(#o)"/>`);
icon("vigor", `<rect x="13" y="6" width="22" height="38" rx="4" fill="url(#o)"/><rect x="19" y="2" width="10" height="5" rx="1.5" fill="url(#o)"/><path d="M27,11 L18,26 H24 L21,39 L30,22 H24 Z" fill="#2A1508"/>`);
icon("wave", `<path d="M3,26 H11 L15,14 L21,38 L27,8 L32,30 L35,22 H45" fill="none" stroke="url(#o)" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>`);
icon("gauge", `<path d="M5,34 A19,19 0 0 1 43,34" fill="none" stroke="url(#o)" stroke-width="5" stroke-linecap="round"/><path d="M24,34 L34,18" stroke="url(#o)" stroke-width="4" stroke-linecap="round"/><circle cx="24" cy="34" r="5" fill="url(#o)"/>`);
// icons for the metric provider's other readings (swim, run and bike history, sunrise/sunset,
// the date, VO2 max)
icon("swim", `<circle cx="34" cy="11" r="5" fill="url(#o)"/><path d="M7,27 L19,17 L27,23 L37,20" fill="none" stroke="url(#o)" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><path d="M4,35 Q9,30 14,35 T24,35 T34,35 T44,35" fill="none" stroke="url(#o)" stroke-width="4" stroke-linecap="round"/><path d="M4,43 Q9,38 14,43 T24,43 T34,43 T44,43" fill="none" stroke="url(#o)" stroke-width="4" stroke-linecap="round"/>`);
icon("run", `<circle cx="30" cy="7" r="5" fill="url(#o)"/><path d="M27,15 L21,29 L29,35 L26,45 M21,29 L11,37 M13,21 L22,15 L31,22 L39,19" fill="none" stroke="url(#o)" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>`);
icon("bike", `<circle cx="11" cy="33" r="8" fill="none" stroke="url(#o)" stroke-width="4"/><circle cx="37" cy="33" r="8" fill="none" stroke="url(#o)" stroke-width="4"/><path d="M11,33 L18,19 L31,19 L37,33 M18,19 L25,33 L31,19 M15,13 H22 M29,13 L31,19" fill="none" stroke="url(#o)" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>`);
{
  // a sun on the horizon, with rays
  let rays = "";
  for (let k = 0; k <= 6; k++) {
    const a = Math.PI + (Math.PI * k) / 6;
    const p = (r) => `${(24 + r * Math.cos(a)).toFixed(1)},${(36 + r * Math.sin(a)).toFixed(1)}`;
    rays += `M${p(16)} L${p(21)} `;
  }
  icon("sun", `<path d="M12,36 A12,12 0 0 1 36,36 Z" fill="url(#o)"/><path d="${rays.trim()}" fill="none" stroke="url(#o)" stroke-width="3.5" stroke-linecap="round"/><path d="M3,42 H45" stroke="url(#o)" stroke-width="4" stroke-linecap="round"/>`);
}
icon("calendar", `<rect x="5" y="9" width="38" height="35" rx="4" fill="none" stroke="url(#o)" stroke-width="4"/><rect x="5" y="9" width="38" height="10" rx="3" fill="url(#o)"/><rect x="13" y="3" width="4" height="10" rx="2" fill="url(#o)"/><rect x="31" y="3" width="4" height="10" rx="2" fill="url(#o)"/><rect x="12" y="24" width="6" height="5" fill="url(#o)"/><rect x="21" y="24" width="6" height="5" fill="url(#o)"/><rect x="30" y="24" width="6" height="5" fill="url(#o)"/><rect x="12" y="33" width="6" height="5" fill="url(#o)"/><rect x="21" y="33" width="6" height="5" fill="url(#o)"/>`);
icon("lungs", `<path d="M24,4 V22 M24,18 L19,23 M24,18 L29,23" fill="none" stroke="url(#o)" stroke-width="4" stroke-linecap="round"/><path d="M20,15 C13,10 6,18 5,30 C4,40 8,44 14,42 C19,40 20,36 20,30 Z" fill="url(#o)"/><path d="M28,15 C35,10 42,18 43,30 C44,40 40,44 34,42 C29,40 28,36 28,30 Z" fill="url(#o)"/>`);
// status icons beside the title (white: the face tints them with the theme's accent)
write("stat_bt.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">
  <path d="M9,10 L23,22 L16,28.5 V3.5 L23,10 L9,22" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linejoin="round" stroke-linecap="round"/>
</svg>`);
write("stat_bt_off.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">
  <path d="M9,10 L23,22 L16,28.5 V3.5 L23,10 L9,22" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linejoin="round" stroke-linecap="round" stroke-opacity="0.55"/>
  <path d="M5,27 L27,5" stroke="#FFFFFF" stroke-width="3.4" stroke-linecap="round"/>
</svg>`);
// the message bubble: room for one or two digits, and a wider one for "99+"
write("stat_msg.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="40" height="32" viewBox="0 0 40 32">
  <path d="M7,2 H33 Q38,2 38,7 V21 Q38,26 33,26 H16 L8,31 L10,26 H7 Q2,26 2,21 V7 Q2,2 7,2 Z" fill="#FFFFFF"/>
</svg>`);
write("stat_msg_wide.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="54" height="32" viewBox="0 0 54 32">
  <path d="M7,2 H47 Q52,2 52,7 V21 Q52,26 47,26 H16 L8,31 L10,26 H7 Q2,26 2,21 V7 Q2,2 7,2 Z" fill="#FFFFFF"/>
</svg>`);
write("ico_battery.svg", `
<svg xmlns="http://www.w3.org/2000/svg" width="48" height="26" viewBox="0 0 48 26">
  <rect x="1.5" y="1.5" width="40" height="23" rx="4" fill="none" stroke="#B8C0C8" stroke-width="3"/>
  <rect x="43" y="8" width="4" height="10" rx="1.5" fill="#B8C0C8"/>
</svg>`);


// ---------------------------------------------------------------- colour themes
// Every theme past the first is derived from the orange art above (the Iron Fist background
// and minute digits, and the icons) by turning the hue of its warm colours, keeping their
// lightness and saturation, so shading, gradients and depth stay the same. Slate and black
// colours are left alone. Also writes resources/drawables/themes.xml (the theme pictures)
// and source/ThemeArt.mc (which pictures each theme uses), so the face code never lists them.
const hex = (n) => n.toString(16).padStart(2, "0");
const parse = (c) => [parseInt(c.slice(1, 3), 16), parseInt(c.slice(3, 5), 16), parseInt(c.slice(5, 7), 16)];
function rgbToHsl(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  let h = max === r ? (g - b) / d + (g < b ? 6 : 0) : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [h * 60, s, l];
}
function hslToRgb(h, s, l) {
  const k = (n) => (n + h / 30) % 12;
  const a = s * Math.min(l, 1 - l);
  const f = (n) => l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1)));
  return [f(0) * 255, f(8) * 255, f(4) * 255];
}
function recolour(text, map) {
  return text.replace(/#([0-9a-fA-F]{6})\b/g, (m) => {
    const out = map(...parse(m));
    return out ? "#" + out.map((v) => hex(Math.max(0, Math.min(255, Math.round(v))))).join("").toUpperCase() : m;
  });
}
// turn warm colours (red clearly above blue) to the theme's hue, optionally lifting saturation
const toHue = (hue, satMul = 1, lightAdd = 0) => (r, g, b) => {
  if (r <= b + 12) return null;
  const [, s, l] = rgbToHsl(r, g, b);
  return hslToRgb(hue, Math.min(1, s * satMul), Math.min(0.95, l + lightAdd));
};

// The cool (slate blue) colours of the side panels, turned to another hue and saturation
// (saturation 0 = neutral grey), keeping their lightness.
const toWing = (hue, satMul) => (r, g, b) => {
  if (b <= r + 12) return null;
  const [h, s, l] = rgbToHsl(r, g, b);
  return hslToRgb(hue === null ? h : hue, Math.min(1, s * satMul), l);
};
// both at once: warm parts follow the accent, cool parts the panel colour
const both = (warm, cool) => (r, g, b) => warm(r, g, b) || cool(r, g, b);

// Each theme: suffix, display name, accent hue (null = the orange art as is) with saturation and
// lightness changes, side-panel hue and saturation (null hue + 1 = the slate blue as is), whether
// it reuses the orange minute digits and icons ("reuse"), and the accent and dial-track colours
// the face code draws with. Colour pairings are generic (e.g. orange with blue, purple with cream).
const THEMES = [
  { key: "", name: "Orange", hue: null, accent: "0xFF5500", track: "0x2A150D" },
  { key: "c", name: "Cyan", hue: 188, accent: "0x00E5FF", track: "0x0B2228" },
  { key: "g", name: "Green", hue: 135, accent: "0x3DDC6E", track: "0x0E2414" },
  { key: "r", name: "Red", hue: 355, accent: "0xFF2E3F", track: "0x2A0C10" },
  { key: "y", name: "Gold", hue: 42, accent: "0xF2B233", track: "0x2A200C" },
  { key: "v", name: "Violet", hue: 268, accent: "0xA779FF", track: "0x1C1230" },
  { key: "t", name: "Teal Blue", hue: 165, accent: "0x22D6B0", track: "0x0A2620" },
  { key: "l", name: "Lemon Blue", hue: 54, accent: "0xF5E04A", track: "0x2A260A" },
  { key: "p", name: "Plum Cream", hue: 285, accent: "0xB86BE8", track: "0x22142C", wingHue: 38, wingSat: 0.45 },
  { key: "o", name: "Olive Camo", hue: 78, sat: 0.7, accent: "0xA8B545", track: "0x1E220C", wingHue: 95, wingSat: 0.55 },
  { key: "n", name: "Neon Pink", hue: 318, accent: "0xFF3EC8", track: "0x2A0C22", wingHue: 262, wingSat: 1.3 },
  { key: "s", name: "Sky Blue", hue: 205, accent: "0x3BA8FF", track: "0x0C1C2A" },
  { key: "m", name: "Monochrome", hue: 0, sat: 0, light: 0.22, accent: "0xE6E8EB", track: "0x202326", wingHue: null, wingSat: 0 },
  { key: "k", name: "Terminal", hue: 122, accent: "0x33FF66", track: "0x0C2410", wingHue: 140, wingSat: 0.7 },
  { key: "b", name: "Bubblegum", hue: 335, sat: 0.85, light: 0.08, accent: "0xFF77B4", track: "0x2A1020", wingHue: 178, wingSat: 0.7 },
  { key: "h", name: "Hi-Vis Yellow", hue: 58, light: 0.04, accent: "0xFFE81A", track: "0x26240A", wingHue: null, wingSat: 0 },
  { key: "x", name: "Orange Black", hue: null, reuse: "", accent: "0xFF5500", track: "0x2A150D", wingHue: null, wingSat: 0 },
  { key: "i", name: "Ice", hue: 195, sat: 0.6, light: 0.15, accent: "0xA8E6FF", track: "0x10202A", wingHue: 205, wingSat: 0.6 },
  // line style: black background, the panels as thin outlines, no shadows, and two-colour
  // gradients (c1 at the top, c2 at the bottom) on outlines, digits and icons
  { key: "e", name: "Line Neon", style: "line", c1: "#3EE8FF", c2: "#FF3EC8", accent: "0x3EE8FF", accent2: "0xFF3EC8", track: "0x101820" },
  { key: "u", name: "Line Sunset", style: "line", c1: "#FFA23E", c2: "#FF3E8A", accent: "0xFFA23E", accent2: "0xFF3E8A", track: "0x201014" },
  // Optional fields of the themes below:
  //   text       the colour of the corner numbers (default: the accent colours)
  //   rings      "dashed": the side dials' rings as dashes instead of a solid ring
  //   minTop/minBottom  minute digits with this top-to-bottom gradient (shading and shadow kept)
  //   minSilver  minute digits in the same silver as the hours
  //   (icons are drawn in the accent colour)
  //   outline    (line style) hours and minutes as outlined digits in this colour on black
  //   iconC1/iconC2  (line style) the icons' colours, apart from the outlines
  { key: "a", name: "Line White", style: "line", c1: "#FFFFFF", c2: "#FFFFFF", outline: "#FFFFFF", iconC1: "#FF5A3C", iconC2: "#FF2E2E", accent: "0xFF3B30", accent2: "0xFF3B30", text: "0xFFFFFF", track: "0x2A0E0C" },
  { key: "d", name: "Line Lime", style: "line", c1: "#8CFF3C", c2: "#5EE02A", accent: "0x8CFF3C", accent2: "0x5EE02A", track: "0x14240C" },
  { key: "w", name: "Steel Teal", hue: 196, sat: 0.55, light: 0.05, accent: "0x7FC8DA", accent2: "0xE0B47A", text: "0x8FD3E3", track: "0x0E2229", wingHue: 198, wingSat: 1.15, minTop: "#9ED6E4", minBottom: "#D9B47E" },
  { key: "z", name: "Royal Chrome", hue: 224, sat: 1.0, accent: "0xFFFFFF", track: "0x24305A", wingHue: 224, wingSat: 2.2, minSilver: true, iconHue: 220, iconSat: 0, iconLight: 0.5, text: "0xFFFFFF", rings: "dashed" },
  { key: "q", name: "Cobalt", hue: 218, sat: 0.8, light: 0.06, accent: "0x6FA2FF", track: "0x101C33", text: "0xE8EEF6" },
];

// ---------------------------------------------------------------- line style art
// The background: only the outlines of the panels (the same shapes as the Iron Fist layout),
// drawn with a top-to-bottom gradient stroke on black; nothing filled, no shadows.
// rings = false leaves out the dial, pod and edge circles (the always-on display's background).
function lineBackground(c1, c2, rings = true) {
  return `
<svg xmlns="http://www.w3.org/2000/svg" width="454" height="454" viewBox="0 0 454 454">
  <defs>
    <linearGradient id="ln" gradientUnits="userSpaceOnUse" x1="0" y1="20" x2="0" y2="434">
      <stop offset="0" stop-color="${c1}"/><stop offset="1" stop-color="${c2}"/>
    </linearGradient>
    <clipPath id="dial"><circle cx="227" cy="227" r="223"/></clipPath>
  </defs>
  <rect width="454" height="454" fill="#000000"/>
  <g clip-path="url(#dial)" fill="none" stroke="url(#ln)" stroke-width="2.4" stroke-linejoin="round">
    <!-- centre column -->
    <path d="M 80.1 55.1 L 127 110 L 127 344 L 80.1 398.9 M 373.9 55.1 L 327 110 L 327 344 L 373.9 398.9"/>
    <!-- side plates (top and bottom edges) -->
    <path d="M 0 166 L 127 166 M 0 287 L 127 287 M 327 166 L 454 166 M 327 287 L 454 287"/>
    ${rings ? `<!-- side dials and seconds pod -->
    <circle cx="66" cy="227" r="58"/>
    <circle cx="388" cy="227" r="58"/>
    <circle cx="227" cy="365" r="49"/>` : ""}
  </g>
  ${rings ? `<!-- the dial edge -->
  <circle cx="227" cy="227" r="223" fill="none" stroke="url(#ln)" stroke-width="1.6" stroke-opacity="0.55"/>` : ""}
</svg>`;
}
// A digit or icon in two colours: its gradient's stops become c1 (top) to c2 (bottom),
// dark details turn black and the drop shadow goes.
function twoTone(text, top, bottom) {
  let first = true;
  return text
    .replace(/(<linearGradient\b[^>]*>)([\s\S]*?)(<\/linearGradient>)/, (m, open, _stops, close) => {
      if (!first) return m;
      first = false;
      return `${open}<stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bottom}"/>${close}`;
    })
    .replace(/ filter="url\(#shadow\)"/g, "")
    .replace(/#2A1508/gi, "#000000");
}
// A digit with its gradient replaced by a top-to-bottom one, keeping its shadow.
function gradientStops(text, top, bottom) {
  return text.replace(/(<linearGradient\b[^>]*>)([\s\S]*?)(<\/linearGradient>)/, (m, open, _stops, close) =>
    `${open}<stop offset="0%" stop-color="${top}"/><stop offset="55%" stop-color="${mixHex(top, bottom, 0.45)}"/><stop offset="100%" stop-color="${bottom}"/>${close}`);
}
function mixHex(a, b, t) {
  const pa = parse(a), pb = parse(b);
  return "#" + pa.map((v, i) => hex(Math.round(v + (pb[i] - v) * t))).join("").toUpperCase();
}
// An outlined digit: the glyph stroked in the colour, its inside black. Drawn as a wide stroke
// under a black fill of the same shape, so only the outer half of the stroke shows and parts
// that overlap (the foot of the 1) leave no line inside.
function outlineDigit(text, colour) {
  return text
    .replace(/<path d="([^"]+)"[^>]*\/>/, (m, d) =>
      `<path d="${d}" fill="${colour}" stroke="${colour}" stroke-width="6" stroke-linejoin="round"/>` +
      `<path d="${d}" fill="#000000" fill-rule="nonzero"/>`)
    .replace(/ filter="url\(#shadow\)"/g, "");
}
const writeFrom = (from, to, fn) => {
  const src = path.join(out, from);
  if (fs.existsSync(src)) fs.writeFileSync(path.join(out, to), fn(fs.readFileSync(src, "utf8")));
};
const lineVariant = (from, to, top, bottom) => {
  const src = path.join(out, from);
  if (fs.existsSync(src)) fs.writeFileSync(path.join(out, to), twoTone(fs.readFileSync(src, "utf8"), top, bottom));
};
// the icon set, in the order the face's iconIndex() expects (MetricProvider icon symbols)
const ICONS = ["steps", "heart", "flame", "mountain", "stairs", "thermo", "route", "bolt", "bell", "cell", "vigor", "wave", "gauge", "swim", "run", "bike", "sun", "calendar", "lungs"];
const cap = (s) => s[0].toUpperCase() + s.slice(1);
const variant = (from, to, map) => {
  const src = path.join(out, from);
  if (fs.existsSync(src)) fs.writeFileSync(path.join(out, to), recolour(fs.readFileSync(src, "utf8"), map));
};

// One set of icons for every theme, in white and light grey (dark details black): the face
// draws them tinted with the theme's accent (Dc.drawBitmap2 :tintColor), so no theme needs
// its own copies (they used to cost code and memory for each theme).
const toGrey = (r, g, b) => {
  if (r <= b + 12) return null;
  if (r < 0x40) return [0, 0, 0]; // the dark details
  const [, , l] = rgbToHsl(r, g, b);
  const v = 255 * Math.min(1, 0.25 + l * 1.1);
  return [v, v, v];
};
for (const n of ICONS) variant(`ico_${n}.svg`, `icow_${n}.svg`, toGrey);

// Sheets: same-size pictures side by side in one SVG, each centred in a cell `cell` units wide.
// The face loads one picture and cuts the one it needs out of it (Dc.drawBitmap2 :bitmapX...):
// every loaded picture costs about 300 bytes of the watch face's memory on its own, so one
// sheet instead of 10 or 19 pictures saves several kilobytes.
function sheet(files, to, w, h, cell) {
  const parts = files.map((f, i) => {
    const src = fs.readFileSync(path.join(out, f), "utf8");
    const inner = src.replace(/^[\s\S]*?<svg\b[^>]*>/, "").replace(/<\/svg>\s*$/, "");
    // ids made unique per picture, so one picture's gradient doesn't stand in for another's
    const body = inner.replace(/\bid="([^"]+)"/g, `id="p${i}_$1"`).replace(/url\(#([^)]+)\)/g, `url(#p${i}_$1)`);
    // clipped to its own w x h box, as on its own (a shadow never reaches the next picture)
    return `  <g transform="translate(${i * cell + (cell - w) / 2},0)"><clipPath id="cut${i}"><rect x="0" y="0" width="${w}" height="${h}"/></clipPath><g clip-path="url(#cut${i})">${body.trim()}</g></g>`;
  });
  const W = cell * files.length;
  fs.writeFileSync(path.join(out, to), `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${h}" viewBox="0 0 ${W} ${h}">\n${parts.join("\n")}\n</svg>\n`);
}
const DIGIT_SCALE = `scaleX="223%" scaleY="29.89%"`; // 10 digits, each 22.3% x 29.89% of the screen
const digitSheet = (prefix) => sheet([...Array(10).keys()].map((d) => `${prefix}_${d}.svg`), `${prefix}_sheet.svg`, 88, 118, 88);
// the icons: 48 x 48 in 56-unit cells (a margin, so rounding a cell's edge never clips one)
sheet(ICONS.map((n) => `icow_${n}.svg`), "icow_sheet.svg", 48, 48, 56);
const ICON_SCALE = `scaleX="${(5.5 * 56 * ICONS.length / 48).toFixed(4)}%" scaleY="5.5%"`;
// pictures of the earlier per-theme icons are no longer used
for (const f of fs.readdirSync(out)) {
  if (/^ico_[a-z]+_[a-z]\.svg$/.test(f)) fs.unlinkSync(path.join(out, f));
}

const xml = ["<drawables>", "    <!-- colour theme pictures, written by tools/make_gauge_field_svgs.js -->"];
// the always-on display's background: the panel outlines in white, no rings
fs.writeFileSync(path.join(out, "dial_bg_aod.svg"), lineBackground("#FFFFFF", "#FFFFFF", false).trim() + "\n");
xml.push(`    <bitmap id="DialBgAod" filename="dial_bg_aod.svg" dithering="none" scaleX="100%" scaleY="100%" scaleRelativeTo="screen" />`);
// the icons, all in one sheet, in ICONS order (white: drawn tinted with the accent)
xml.push(`    <bitmap id="IcoSheet" filename="icow_sheet.svg" packingFormat="png" ${ICON_SCALE} scaleRelativeTo="screen" />`);
// the shared digit sheets: silver hours, orange minutes
digitSheet("hour");
digitSheet("min");
xml.push(`    <bitmap id="HourSheet" filename="hour_sheet.svg" packingFormat="png" ${DIGIT_SCALE} scaleRelativeTo="screen" />`);
xml.push(`    <bitmap id="MinSheet" filename="min_sheet.svg" packingFormat="png" ${DIGIT_SCALE} scaleRelativeTo="screen" />`);
// small copies of the icons for the header under the top gauge (one loaded at a time)
xml.push("    <!-- the icons, small, for the header under the top gauge (white, drawn tinted) -->");
for (const n of ICONS) xml.push(`    <bitmap id="IcoSm${cap(n)}" filename="icow_${n}.svg" packingFormat="png" scaleX="3.8%" scaleY="3.8%" scaleRelativeTo="screen" />`);
const mc = [
  "import Toybox.Lang;",
  "import Toybox.WatchUi;",
  "",
  "//! Written by tools/make_gauge_field_svgs.js: the colour themes and their pictures.",
  "module ThemeArt {",
  `    const NAMES = [${THEMES.map((t) => `"${t.name}"`).join(", ")}];`,
  `    const ACCENTS = [${THEMES.map((t) => t.accent).join(", ")}];`,
  `    const TRACKS = [${THEMES.map((t) => t.track).join(", ")}];`,
  "    //! the second colour of two-colour gradients (the same as the accent for one-colour themes)",
  `    const ACCENTS2 = [${THEMES.map((t) => t.accent2 || t.accent).join(", ")}];`,
  "    //! 0 = filled panels with shading, 1 = line style (outlines on black, no shadows)",
  `    const STYLES = [${THEMES.map((t) => (t.style === "line" ? 1 : 0)).join(", ")}];`,
  "    //! the corner numbers' colour (-1 = the accent colours)",
  `    const TEXTS = [${THEMES.map((t) => t.text || "-1").join(", ")}];`,
  "    //! the theme whose art (white outlines, outlined digits) the always-on display uses",
  `    const AOD_THEME = ${THEMES.findIndex((t) => t.key === "a")};`,
  "    //! the side dials' rings: 0 = solid, 1 = dashed",
  `    const RINGS = [${THEMES.map((t) => (t.rings === "dashed" ? 1 : 0)).join(", ")}];`,
  "",
  "    //! Icon i of the icon sheet (Rez.Drawables.IcoSheet), small (the header under the top gauge).",
  "    function smallIcon(i as Number) as ResourceId {",
  `        var all = [${ICONS.map((n) => `Rez.Drawables.IcoSm${cap(n)}`).join(", ")}];`,
  "        return all[(i >= 0 && i < all.size()) ? i : 0] as ResourceId;",
  "    }",
  "",
  "    //! [background, minute digit sheet, hour digit sheet or null for the shared silver one]",
  "    //! resource ids of theme t (a digit sheet holds 0-9 side by side).",
  "    function ids(t as Number) as Array {",
  "        switch (t) {",
];
THEMES.forEach((t, i) => {
  const K = t.key.toUpperCase();
  // digits and icons: the theme's own, or those of the theme it reuses
  const artK = (t.reuse !== undefined ? t.reuse : t.key).toUpperCase();
  const bgId = `DialBg${K}`;
  const minId = `MinSheet${artK}`;
  const line = t.style === "line";
  // hour digits: the shared silver ones (null), or a line theme's own two-colour ones
  const hourId = `HourSheet${K}`;
  const rez = (id) => `Rez.Drawables.${id}`;
  if (line) {
    fs.writeFileSync(path.join(out, `dial_bg_${t.key}.svg`), lineBackground(t.c1, t.c2).trim() + "\n");
    xml.push(`    <bitmap id="${bgId}" filename="dial_bg_${t.key}.svg" dithering="floyd_steinberg" scaleX="100%" scaleY="100%" scaleRelativeTo="screen" />`);
    for (let d = 0; d <= 9; d++) {
      if (t.outline) {
        // outlined digits on black
        writeFrom(`hour_${d}.svg`, `hour${t.key}_${d}.svg`, (s) => outlineDigit(s, t.outline));
        writeFrom(`hour_${d}.svg`, `min${t.key}_${d}.svg`, (s) => outlineDigit(s, t.outline));
      } else {
        // hours run c1 -> c2 and minutes c2 -> c1, so the two rows meet in the same colour
        lineVariant(`hour_${d}.svg`, `hour${t.key}_${d}.svg`, t.c1, t.c2);
        lineVariant(`min_${d}.svg`, `min${t.key}_${d}.svg`, t.c2, t.c1);
      }
    }
    digitSheet(`hour${t.key}`);
    digitSheet(`min${t.key}`);
    xml.push(`    <bitmap id="${hourId}" filename="hour${t.key}_sheet.svg" packingFormat="png" ${DIGIT_SCALE} scaleRelativeTo="screen" />`);
    xml.push(`    <bitmap id="${minId}" filename="min${t.key}_sheet.svg" packingFormat="png" ${DIGIT_SCALE} scaleRelativeTo="screen" />`);
    mc.push(`            case ${i}: return [${rez(bgId)}, ${rez(minId)}, ${rez(hourId)}];`);
    return;
  }
  const accentMap = t.hue !== null ? toHue(t.hue, t.sat === undefined ? 1 : t.sat, t.light || 0) : () => null;
  const wingChange = t.wingHue !== undefined || t.wingSat !== undefined;
  const wingMap = wingChange ? toWing(t.wingHue === undefined ? null : t.wingHue, t.wingSat === undefined ? 1 : t.wingSat) : () => null;
  if (t.key !== "") {
    // background: warm plates follow the accent (a little less saturated), cool panels the panel colour
    const plateMap = t.hue !== null ? toHue(t.hue, 0.9 * (t.sat === undefined ? 1 : t.sat), t.light ? t.light / 2 : 0) : () => null;
    variant("dial_bg.svg", `dial_bg_${t.key}.svg`, both(plateMap, wingMap));
    xml.push(`    <bitmap id="${bgId}" filename="dial_bg_${t.key}.svg" dithering="floyd_steinberg" scaleX="100%" scaleY="100%" scaleRelativeTo="screen" />`);
  }
  if (t.key !== "" && t.reuse === undefined) {
    for (let d = 0; d <= 9; d++) {
      if (t.minSilver) writeFrom(`hour_${d}.svg`, `min${t.key}_${d}.svg`, (s) => s);
      else if (t.minTop) writeFrom(`min_${d}.svg`, `min${t.key}_${d}.svg`, (s) => gradientStops(s, t.minTop, t.minBottom));
      else variant(`min_${d}.svg`, `min${t.key}_${d}.svg`, accentMap);
    }
    digitSheet(`min${t.key}`);
    xml.push(`    <bitmap id="${minId}" filename="min${t.key}_sheet.svg" packingFormat="png" ${DIGIT_SCALE} scaleRelativeTo="screen" />`);
  }
  mc.push(`            case ${i}: return [${rez(bgId)}, ${rez(minId)}, null];`);
});
mc.push("        }", "        return [Rez.Drawables.DialBg, Rez.Drawables.MinSheet, null];", "    }", "}", "");
xml.push("</drawables>");
fs.writeFileSync(path.join(out, "themes.xml"), xml.join("\n") + "\n");
fs.writeFileSync(path.join(out, "..", "..", "source", "ThemeArt.mc"), mc.join("\n"));
// clean up pictures of themes that no longer exist
const keys = new Set(THEMES.map((t) => t.key).filter(Boolean));
for (const f of fs.readdirSync(out)) {
  const m = f.match(/^(?:dial_bg_|ico_[a-z]+_)([a-z])\.svg$|^min([a-z])_(?:\d|sheet)\.svg$/);
  if (m && !keys.has(m[1] || m[2])) fs.unlinkSync(path.join(out, f));
}

console.log("wrote", fs.readdirSync(out).filter((n) => n.endsWith(".svg")).length, "SVG files and", THEMES.length, "themes to", out);
