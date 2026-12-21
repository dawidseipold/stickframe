// Renders frames of the v44 dump with v44's own drawing code (body only: effects muted) into PNGs,
// the reference for the stick model's raster (#228).
//   NODE_PATH=$(npm root -g) node tools/legacy_import/dump_v44_pixels.js docs/legacy/Stickframe-44.html tools/legacy_import/v44_red.json OUT_DIR [every]
// Writes OUT_DIR/<source>_<frame>.png for every [every]-th frame (default 1) of every clip.
const {chromium} = require('playwright');
const fs = require('fs');
const path = require('path');

(async () => {
  const [src, dump, outDir, everyArg] = process.argv.slice(2);
  const every = Number(everyArg || 1);
  const data = JSON.parse(fs.readFileSync(dump, 'utf8'));
  fs.mkdirSync(outDir, {recursive: true});
  const browser = await chromium.launch();
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.error('page error:', e.message));
  await page.goto('file://' + path.resolve(src));
  await page.waitForFunction(() => typeof pixels === 'function' && typeof chars !== 'undefined' && chars[1]);
  let n = 0;
  for (const clip of data.clips) {
    const picks = [];
    clip.frames.forEach((f, j) => { if (j % every === 0) picks.push(j); });
    const pngs = await page.evaluate(([frames, hex, picks]) => picks.map((j) => {
      const f = Object.assign({}, frames[j], {muteArt: true});
      const buf = pixels(f, hex, j);
      const c = document.createElement('canvas');
      c.width = f.W || 128; c.height = f.H || 64;
      c.getContext('2d').putImageData(new ImageData(buf, c.width, c.height), 0, 0);
      return c.toDataURL('image/png').split(',')[1];
    }), [clip.frames, data.hex, picks]);
    pngs.forEach((b64, i) => {
      fs.writeFileSync(path.join(outDir, `${clip.source}_${picks[i]}.png`), Buffer.from(b64, 'base64'));
      n++;
    });
  }
  console.log(`${n} frames -> ${outDir}`);
  await browser.close();
})();
