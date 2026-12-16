const fs = require('fs');
const path = require('path');

const DRAWABLES_DIR = path.join(__dirname, '..', 'resources', 'drawables');

function generateDialBackgroundSvg() {
    const W = 454;
    const H = 454;
    const cx = 227;
    const cy = 227;
    const rDial = 226;

    // Collinear flare coordinates
    const xTL = 80.1, yTL = 55.1;
    const xTR = 373.9, yTR = 55.1;
    const xBL = 80.1, yBL = 398.9;
    const xBR = 373.9, yBR = 398.9;

    return `<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  <defs>
    <!-- Master circular dial clip -->
    <clipPath id="dialClip">
      <circle cx="${cx}" cy="${cy}" r="${rDial}"/>
    </clipPath>

    <!-- Bronze panels clip (left & right) -->
    <clipPath id="leftBronzeClip">
      <rect x="0" y="166" width="127" height="121"/>
    </clipPath>
    <clipPath id="rightBronzeClip">
      <rect x="327" y="166" width="127" height="121"/>
    </clipPath>

    <!-- Top & Bottom wings clip -->
    <clipPath id="topLeftWingClip">
      <path d="M 0 166 L 127 166 L 127 110 L ${xTL} ${yTL} A ${rDial} ${rDial} 0 0 0 0 166 Z"/>
    </clipPath>
    <clipPath id="topRightWingClip">
      <path d="M 454 166 L 327 166 L 327 110 L ${xTR} ${yTR} A ${rDial} ${rDial} 0 0 1 454 166 Z"/>
    </clipPath>
    <clipPath id="bottomLeftWingClip">
      <path d="M 0 287 L 127 287 L 127 344 L ${xBL} ${yBL} A ${rDial} ${rDial} 0 0 1 0 287 Z"/>
    </clipPath>
    <clipPath id="bottomRightWingClip">
      <path d="M 454 287 L 327 287 L 327 344 L ${xBR} ${yBR} A ${rDial} ${rDial} 0 0 0 454 287 Z"/>
    </clipPath>

    <!-- 1. Slate Blue Base Gradient for 4 Corner Wings -->
    <radialGradient id="slateWingTL" cx="74" cy="124" r="76" fx="74" fy="124" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#283F54"/>
      <stop offset="55%" stop-color="#1B2B3A"/>
      <stop offset="100%" stop-color="#14202B"/>
    </radialGradient>
    <radialGradient id="slateWingTR" cx="380" cy="124" r="76" fx="380" fy="124" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#283F54"/>
      <stop offset="55%" stop-color="#1B2B3A"/>
      <stop offset="100%" stop-color="#14202B"/>
    </radialGradient>
    <radialGradient id="slateWingBL" cx="74" cy="326" r="76" fx="74" fy="326" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#283F54"/>
      <stop offset="55%" stop-color="#1B2B3A"/>
      <stop offset="100%" stop-color="#14202B"/>
    </radialGradient>
    <radialGradient id="slateWingBR" cx="380" cy="326" r="76" fx="380" fy="326" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#283F54"/>
      <stop offset="55%" stop-color="#1B2B3A"/>
      <stop offset="100%" stop-color="#14202B"/>
    </radialGradient>

    <!-- 2. Rich Brushed Metallic Bronze Gradient -->
    <linearGradient id="bronzeGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#5E2F22"/>
      <stop offset="25%" stop-color="#52271C"/>
      <stop offset="55%" stop-color="#4A251B"/>
      <stop offset="85%" stop-color="#3D1C13"/>
      <stop offset="100%" stop-color="#33160F"/>
    </linearGradient>

    <!-- 3. Center Hourglass Plate Gradient (Charcoal with subtle vertical metallic sheen) -->
    <linearGradient id="centerPlateGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#1C232C"/>
      <stop offset="15%" stop-color="#181C22"/>
      <stop offset="35%" stop-color="#141414"/>
      <stop offset="65%" stop-color="#141414"/>
      <stop offset="85%" stop-color="#181C22"/>
      <stop offset="100%" stop-color="#1C232C"/>
    </linearGradient>

    <!-- 4. Subdial Recessed Well Gradients -->
    <radialGradient id="subdialWellGrad" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#0E0806"/>
      <stop offset="70%" stop-color="#0A0604"/>
      <stop offset="100%" stop-color="#040201"/>
    </radialGradient>

    <!-- 5. Seconds Pod Base Gradient -->
    <radialGradient id="secPodGrad" cx="227" cy="358" r="54" fx="227" fy="358" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#10151C"/>
      <stop offset="60%" stop-color="#0A0E13"/>
      <stop offset="100%" stop-color="#05070A"/>
    </radialGradient>

    <!-- 6. Shadow Gradients for Seams & Elevated Center Plate -->
    <!-- Waist Left Shadow (casting onto left bronze block) -->
    <linearGradient id="waistLeftShadow" x1="100%" y1="0%" x2="0%" y2="0%">
      <stop offset="0%" stop-color="#000000" stop-opacity="0.88"/>
      <stop offset="45%" stop-color="#000000" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="0.0"/>
    </linearGradient>
    <!-- Waist Right Shadow (casting onto right bronze block) -->
    <linearGradient id="waistRightShadow" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#000000" stop-opacity="0.88"/>
      <stop offset="45%" stop-color="#000000" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="0.0"/>
    </linearGradient>

    <!-- Horizontal Seam Shadows -->
    <linearGradient id="topHorizShadow" x1="0%" y1="100%" x2="0%" y2="0%">
      <stop offset="0%" stop-color="#000000" stop-opacity="0.75"/>
      <stop offset="50%" stop-color="#000000" stop-opacity="0.30"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="0.0"/>
    </linearGradient>
    <linearGradient id="botHorizShadow" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#000000" stop-opacity="0.75"/>
      <stop offset="50%" stop-color="#000000" stop-opacity="0.30"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="0.0"/>
    </linearGradient>

    <!-- Outer Sapphire Crystal Rim Vignette -->
    <radialGradient id="crystalVignette" cx="${cx}" cy="${cy}" r="${rDial}" fx="${cx}" fy="${cy}" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#000000" stop-opacity="0.0"/>
      <stop offset="85%" stop-color="#000000" stop-opacity="0.0"/>
      <stop offset="94%" stop-color="#000000" stop-opacity="0.40"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="0.85"/>
    </radialGradient>
  </defs>

  <!-- ================= MASTER DIAL GROUP ================= -->
  <g clip-path="url(#dialClip)">

    <!-- 1. FOUR CORNER WINGS BASE (Deep Slate Metallic with Radial Sheen) -->
    <rect x="0" y="0" width="${W}" height="${H}" fill="#14202B"/>
    <!-- Top-Left Wing -->
    <rect x="0" y="0" width="227" height="166" fill="url(#slateWingTL)" clip-path="url(#topLeftWingClip)"/>
    <!-- Top-Right Wing -->
    <rect x="227" y="0" width="227" height="166" fill="url(#slateWingTR)" clip-path="url(#topRightWingClip)"/>
    <!-- Bottom-Left Wing -->
    <rect x="0" y="287" width="227" height="167" fill="url(#slateWingBL)" clip-path="url(#bottomLeftWingClip)"/>
    <!-- Bottom-Right Wing -->
    <rect x="227" y="287" width="227" height="167" fill="url(#slateWingBR)" clip-path="url(#bottomRightWingClip)"/>

    <!-- Wing Horizontal Seam Inner Shadows -->
    <rect x="0" y="144" width="127" height="22" fill="url(#topHorizShadow)" clip-path="url(#topLeftWingClip)"/>
    <rect x="327" y="144" width="127" height="22" fill="url(#topHorizShadow)" clip-path="url(#topRightWingClip)"/>
    <rect x="0" y="287" width="127" height="22" fill="url(#botHorizShadow)" clip-path="url(#bottomLeftWingClip)"/>
    <rect x="327" y="287" width="127" height="22" fill="url(#botHorizShadow)" clip-path="url(#bottomRightWingClip)"/>

    <!-- 2. MIDDLE TIER BRONZE/COPPER PANELS -->
    <rect x="0" y="166" width="127" height="121" fill="url(#bronzeGrad)"/>
    <rect x="327" y="166" width="127" height="121" fill="url(#bronzeGrad)"/>

    <!-- Specular Bevel Highlight along lower edge of bronze blocks -->
    <line x1="0" y1="287" x2="127" y2="287" stroke="#753C2A" stroke-width="1.8"/>
    <line x1="327" y1="287" x2="454" y2="287" stroke="#753C2A" stroke-width="1.8"/>

    <!-- Depth shadows on bronze panels cast outward from center waist -->
    <rect x="103" y="166" width="24" height="121" fill="url(#waistLeftShadow)"/>
    <rect x="327" y="166" width="24" height="121" fill="url(#waistRightShadow)"/>

    <!-- 3. CIRCULAR SUBDIAL RECESSED CAVITIES -->
    <!-- Left Subdial Cavity at (68, 227) -->
    <g id="leftSubdialCavity">
      <!-- Outer chamfer rim -->
      <circle cx="68" cy="227" r="54" fill="none" stroke="#25120B" stroke-width="2.2"/>
      <!-- Recessed base plate -->
      <circle cx="68" cy="227" r="53" fill="url(#subdialWellGrad)"/>
      <!-- Top-left recessed shadow arc (angles 45 to 225 deg) -->
      <path d="M 105.47 189.53 A 53 53 0 0 0 30.53 264.47" fill="none" stroke="#000000" stroke-opacity="0.80" stroke-width="3"/>
      <!-- Bottom-right specular reflection arc -->
      <path d="M 30.53 264.47 A 53 53 0 0 0 105.47 189.53" fill="none" stroke="#6E3C2C" stroke-opacity="0.40" stroke-width="1.5"/>
      <!-- Inactive Gauge Track Ring -->
      <circle cx="68" cy="227" r="47" fill="none" stroke="#1A0D07" stroke-width="8"/>
    </g>

    <!-- Right Subdial Cavity at (386, 227) -->
    <g id="rightSubdialCavity">
      <!-- Outer chamfer rim -->
      <circle cx="386" cy="227" r="54" fill="none" stroke="#25120B" stroke-width="2.2"/>
      <!-- Recessed base plate -->
      <circle cx="386" cy="227" r="53" fill="url(#subdialWellGrad)"/>
      <!-- Top-left recessed shadow arc -->
      <path d="M 423.47 189.53 A 53 53 0 0 0 348.53 264.47" fill="none" stroke="#000000" stroke-opacity="0.80" stroke-width="3"/>
      <!-- Bottom-right specular reflection arc -->
      <path d="M 348.53 264.47 A 53 53 0 0 0 423.47 189.53" fill="none" stroke="#6E3C2C" stroke-opacity="0.40" stroke-width="1.5"/>
      <!-- Inactive Gauge Track Ring -->
      <circle cx="386" cy="227" r="47" fill="none" stroke="#1A0D07" stroke-width="8"/>
    </g>

    <!-- 4. CENTER HOURGLASS COLUMN (Elevated Instrument Pod) -->
    <g id="centerHourglassPod">
      <!-- Hourglass Main Surface -->
      <path d="M ${xTL} ${yTL}
               A ${rDial} ${rDial} 0 0 1 ${xTR} ${yTR}
               L 327 110
               L 327 344
               L ${xBR} ${yBR}
               A ${rDial} ${rDial} 0 0 1 ${xBL} ${yBL}
               L 127 344
               L 127 110
               Z"
            fill="url(#centerPlateGrad)"/>
    </g>

    <!-- 5. BOTTOM SECONDS RECESSED DASHBOARD POD at (227, 358) -->
    <g id="secondsPod">
      <!-- Outer chamfer groove -->
      <circle cx="227" cy="358" r="51.5" fill="none" stroke="#040608" stroke-width="2.5"/>
      <!-- Recessed baseplate -->
      <circle cx="227" cy="358" r="50" fill="url(#secPodGrad)"/>
      <!-- Top-left inner bevel shadow -->
      <path d="M 262.35 322.65 A 50 50 0 0 0 191.65 393.35" fill="none" stroke="#000000" stroke-opacity="0.75" stroke-width="2.5"/>
      <!-- Bottom-right specular edge -->
      <path d="M 191.65 393.35 A 50 50 0 0 0 262.35 322.65" fill="none" stroke="#253545" stroke-opacity="0.30" stroke-width="1.2"/>
    </g>

    <!-- 6. SEAM GROOVE DIVIDER LINES (Structural Grooves) -->
    <g id="seamGrooves" stroke="#040608" stroke-width="2.5" stroke-linecap="round">
      <!-- Horizontal Dividers across Bronze Panels -->
      <line x1="0" y1="166" x2="127" y2="166"/>
      <line x1="327" y1="166" x2="454" y2="166"/>
      <line x1="0" y1="287" x2="127" y2="287"/>
      <line x1="327" y1="287" x2="454" y2="287"/>

      <!-- Vertical Waist Boundaries -->
      <line x1="127" y1="110" x2="127" y2="344"/>
      <line x1="327" y1="110" x2="327" y2="344"/>

      <!-- Diagonal Flare Seams -->
      <line x1="127" y1="110" x2="${xTL}" y2="${yTL}"/>
      <line x1="327" y1="110" x2="${xTR}" y2="${yTR}"/>
      <line x1="127" y1="344" x2="${xBL}" y2="${yBL}"/>
      <line x1="327" y1="344" x2="${xBR}" y2="${yBR}"/>
    </g>

    <!-- 7. OUTER BEZEL SAPPHIRE CRYSTAL VIGNETTE -->
    <rect x="0" y="0" width="${W}" height="${H}" fill="url(#crystalVignette)"/>
  </g>
</svg>
`;
}

const svgContent = generateDialBackgroundSvg();
const targetPath = path.join(DRAWABLES_DIR, 'dial_background.svg');
fs.writeFileSync(targetPath, svgContent, 'utf8');
console.log(`dial_background.svg successfully generated at: ${targetPath}`);
