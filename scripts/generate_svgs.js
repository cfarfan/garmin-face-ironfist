const fs = require('fs');
const path = require('path');

const DRAWABLES_DIR = path.join(__dirname, '..', 'resources', 'drawables');

const hourGradientStops = `
      <stop offset="0%" stop-color="#ffffff"/>
      <stop offset="12%" stop-color="#f5f7f9"/>
      <stop offset="25%" stop-color="#e1e7ef"/>
      <stop offset="42%" stop-color="#afb5bf"/>
      <stop offset="58%" stop-color="#858f9e"/>
      <stop offset="75%" stop-color="#64748b"/>
      <stop offset="92%" stop-color="#506075"/>
      <stop offset="100%" stop-color="#465569"/>`;

const minGradientStops = `
      <stop offset="0%" stop-color="#fe784e"/>
      <stop offset="15%" stop-color="#fd714c"/>
      <stop offset="33%" stop-color="#fb684a"/>
      <stop offset="50%" stop-color="#fa6548"/>
      <stop offset="67%" stop-color="#f3573d"/>
      <stop offset="83%" stop-color="#ed4c35"/>
      <stop offset="100%" stop-color="#eb4932"/>`;

const digitPaths = {
    '0': `M 26 7 H 62 A 16 16 0 0 1 78 23 V 89 A 16 16 0 0 1 62 105 H 26 A 16 16 0 0 1 10 89 V 23 A 16 16 0 0 1 26 7 Z M 31 22 H 57 A 6 6 0 0 1 63 28 V 84 A 6 6 0 0 1 57 90 H 31 A 6 6 0 0 1 25 84 V 28 A 6 6 0 0 1 31 22 Z`,
    
    '1': `M 18 14 L 25 7 L 52 7 L 52 90 L 74 90 L 74 105 L 14 105 L 14 90 L 37 90 L 37 22 L 18 22 Z`,
    
    '2': `M 10 23 A 16 16 0 0 1 26 7 L 62 7 A 16 16 0 0 1 78 23 L 78 63.5 L 25 63.5 L 25 90 L 72 90 A 6 6 0 0 1 78 96 L 78 105 L 10 105 L 10 48.5 L 63 48.5 L 63 28 A 6 6 0 0 0 57 22 L 25 22 L 10 22 Z`,
    
    '3': `M 10 22 L 10 13 A 16 16 0 0 1 26 7 L 62 7 A 16 16 0 0 1 78 23 L 78 89 A 16 16 0 0 1 62 105 L 26 105 A 16 16 0 0 1 10 99 L 10 90 L 57 90 A 6 6 0 0 0 63 84 L 63 69.5 A 6 6 0 0 0 57 63.5 L 32 63.5 L 32 48.5 L 57 48.5 A 6 6 0 0 0 63 42.5 L 63 28 A 6 6 0 0 0 57 22 Z`,
    
    '4': `M 10 15 A 8 8 0 0 1 18 7 L 25 7 L 25 48.5 L 63 48.5 L 63 15 A 8 8 0 0 1 71 7 L 70 7 A 8 8 0 0 1 78 15 L 78 97 A 8 8 0 0 1 70 105 L 63 105 A 8 8 0 0 1 55 97 L 55 63.5 L 10 63.5 Z`,
    
    '5': `M 78 22 L 78 13 A 16 16 0 0 0 62 7 L 26 7 A 16 16 0 0 0 10 23 L 10 63.5 L 63 63.5 L 63 90 L 26 90 A 6 6 0 0 1 20 96 L 10 105 L 62 105 A 16 16 0 0 0 78 89 L 78 48.5 L 25 48.5 L 25 28 A 6 6 0 0 1 31 22 Z`,
    
    '6': `M 72 7 A 6 6 0 0 1 78 13 L 78 22 L 31 22 A 6 6 0 0 0 25 28 L 25 48.5 L 62 48.5 A 16 16 0 0 1 78 64.5 L 78 89 A 16 16 0 0 1 62 105 L 26 105 A 16 16 0 0 1 10 89 L 10 23 A 16 16 0 0 1 26 7 Z M 31 63.5 H 57 A 6 6 0 0 1 63 69.5 V 84 A 6 6 0 0 1 57 90 H 31 A 6 6 0 0 1 25 84 V 69.5 A 6 6 0 0 1 31 63.5 Z`,
    
    '7': `M 10 35 L 10 23 A 16 16 0 0 1 26 7 L 62 7 A 16 16 0 0 1 78 23 L 78 97 A 8 8 0 0 1 70 105 L 63 105 A 8 8 0 0 1 55 97 L 55 22 L 25 22 L 25 35 Z`,
    
    '8': `M 26 7 H 62 A 16 16 0 0 1 78 23 V 89 A 16 16 0 0 1 62 105 H 26 A 16 16 0 0 1 10 89 V 23 A 16 16 0 0 1 26 7 Z M 31 22 H 57 A 6 6 0 0 1 63 28 V 42.5 A 6 6 0 0 1 57 48.5 H 31 A 6 6 0 0 1 25 42.5 V 28 A 6 6 0 0 1 31 22 Z M 31 63.5 H 57 A 6 6 0 0 1 63 69.5 V 84 A 6 6 0 0 1 57 90 H 31 A 6 6 0 0 1 25 84 V 69.5 A 6 6 0 0 1 31 63.5 Z`,
    
    '9': `M 26 7 L 62 7 A 16 16 0 0 1 78 23 L 78 89 A 16 16 0 0 1 62 105 L 16 105 A 6 6 0 0 1 10 99 L 10 90 L 57 90 A 6 6 0 0 0 63 84 L 63 63.5 L 26 63.5 A 16 16 0 0 1 10 47.5 L 10 23 A 16 16 0 0 1 26 7 Z M 31 22 H 57 A 6 6 0 0 1 63 28 V 42.5 A 6 6 0 0 1 57 48.5 H 31 A 6 6 0 0 1 25 42.5 V 28 A 6 6 0 0 1 31 22 Z`
};

function generateSvg(digit, isHour) {
    const stops = isHour ? hourGradientStops : minGradientStops;
    const pathD = digitPaths[digit];
    return `<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="88" height="118" viewBox="0 0 88 118">
  <defs>
    <linearGradient id="grad" x1="0%" y1="0%" x2="0%" y2="100%">${stops}
    </linearGradient>
    <filter id="shadow" x="-30%" y="-30%" width="160%" height="160%">
      <feGaussianBlur in="SourceAlpha" stdDeviation="4"/>
      <feOffset dx="0" dy="3"/>
      <feComponentTransfer>
        <feFuncA type="linear" slope="0.70"/>
      </feComponentTransfer>
      <feMerge>
        <feMergeNode/>
        <feMergeNode in="SourceGraphic"/>
      </feMerge>
    </filter>
  </defs>
  <path d="${pathD}"
        fill="url(#grad)"
        fill-rule="evenodd"
        filter="url(#shadow)"
        stroke="#000000"
        stroke-opacity="0.35"
        stroke-width="0.8"/>
</svg>
`;
}

// Generate all 20 SVG files
for (let d = 0; d <= 9; d++) {
    const hSvg = generateSvg(String(d), true);
    fs.writeFileSync(path.join(DRAWABLES_DIR, `hour_${d}.svg`), hSvg, 'utf8');
    console.log(`Generated hour_${d}.svg`);

    const mSvg = generateSvg(String(d), false);
    fs.writeFileSync(path.join(DRAWABLES_DIR, `min_${d}.svg`), mSvg, 'utf8');
    console.log(`Generated min_${d}.svg`);
}

console.log('All 20 SVG files generated successfully!');
