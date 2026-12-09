const { chromium } = require('playwright');
const fs = require('fs');
// Renders the PNGs in assets/brand from its SVGs, with the preinstalled
// Playwright Chromium: node tool/render_brand.js
const path = require('path');
const root = path.join(__dirname, '..', 'assets', 'brand') + '/';
// [svgFile, outFile, canvasPx, artPx, bg, square]
const jobs = [
  ['candle.svg', 'icon.png', 1024, 1024, 'transparent', true],
  ['candle.svg', 'icon_ios.png', 1024, 1024, '#0B0F16', true],
  ['candle_mark.svg', 'icon_foreground.png', 1024, 760, 'transparent'],
  ['candle.svg', 'splash.png', 768, 768, 'transparent'],
  ['candle_mark.svg', 'splash_android12.png', 960, 720, 'transparent'],
];
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  for (const [svg, out, canvas, art, bg, square] of jobs) {
    let src = fs.readFileSync(root + svg, 'utf8');
    if (square) src = src.replace('rx="26"', bg === 'transparent' ? 'rx="26"' : 'rx="0"');
    await p.setViewportSize({ width: canvas, height: canvas });
    await p.setContent(`<html><body style="margin:0;background:${bg};display:flex;align-items:center;justify-content:center;width:${canvas}px;height:${canvas}px">
      <div style="width:${art}px;height:${art}px">${src.replace('<svg ', `<svg width="${art}" height="${art}" `)}</div></body></html>`);
    await p.screenshot({ path: root + out, omitBackground: bg === 'transparent' });
  }
  await b.close();
})();
