// Extracts red's clips from the v44 browser prototype into JSON for the legacy importer (#226).
//   NODE_PATH=$(npm root -g) node tools/legacy_import/dump_v44.js docs/legacy/Stickframe-44.html tools/legacy_import/v44_red.json
// Needs Playwright with Chromium. Camera fields are left out; of the effects only the weapon fire
// (`fire`, the clip's `physics`) and whether trails are off come along (#228).
const {chromium} = require('playwright');
const fs = require('fs');
const path = require('path');

const KEEP = ['p', 'a', 'w', 'lock', 'free', 'size', 'both', 'rate', 'W', 'H', 'worldX', 'step',
  'gaze', 'lookY33', 'nod', 'bend', 'toes', 'left33', 'mirrorFeet', 'turnDepth', 'frontProp', 'arm', 'leg', 'behind24', 'air',
  'phase', 'part35', 'cutIn', 'cutOut', 'airCut', 'return36', 'cancel36', 'impact', 'wall31', 'lip31', 'fire', 'muteArt', 'hidden', 'cutMotion'];

(async () => {
  const [src, out] = process.argv.slice(2);
  const browser = await chromium.launch();
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.error('page error:', e.message));
  await page.goto('file://' + path.resolve(src));
  await page.waitForFunction(() => typeof chars !== 'undefined' && chars[1] && chars[1].clips.length > 0);
  const data = await page.evaluate((keep) => {
    const who = chars[1];
    return {
      character: who.name, hex: who.hex,
      clips: who.clips.map((k) => ({
        source: k.source, name: k.name, fps: k.fps, physics: k.physics || {}, edgeOff: !!k.edgeOff,
        frames: k.frames.map((f) => {
          const o = {ms: frameMS(f, k.fps)};
          for (const key of keep) if (f[key] !== undefined && f[key] !== null) o[key] = f[key];
          return o;
        }),
      })),
    };
  }, KEEP);
  // Three decimals are far below a v44 pixel and keep the file small.
  fs.writeFileSync(out, JSON.stringify(data, (k, v) => (typeof v === 'number' ? Math.round(v * 1000) / 1000 : v)));
  console.log(`${data.clips.length} clips -> ${out}`);
  await browser.close();
})();
