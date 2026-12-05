// Renders the picked sound-board recipes to WAV files with OfflineAudioContext.
// Usage: node tools/render_sounds.js <out-dir>   (needs Playwright + Chromium)
// Then convert to assets/audio/<style>/<name>.ogg with ffmpeg (libvorbis): SFX
// at volume=2.0 -q:a 4, music normalised to a -6 dB peak at -q:a 5.
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');
const OUT = process.argv[2];
const PICKS = {
  nebula: {throw: 2, land: 2, merge: 1, combo: 0, star: 0, hole: 0, danger: 1, over: 1, ui: 1, music: 1},
  pixel:  {throw: 1, land: 1, merge: 1, combo: 2, star: 0, hole: 1, danger: 0, over: 0, ui: 1, music: 1},
};
// Loop length of each picked music recipe: one full chord cycle (4 bars).
const LOOP = {nebula: [16, 12.8], pixel: [12.8, 14.4]};
const BARS_PER_CYCLE = 4;
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  // The board's script is one block; expose an eval inside it to reach its engine.
  const html = fs.readFileSync(path.join(__dirname, 'sound_board.html'), 'utf8')
    .replace('<script>\n{\n', '<script>\n{\nwindow.__ev = src => eval(src);\n');
  await p.setContent(html);
  const jobs = [];
  for (const fam of ['nebula', 'pixel']) {
    for (const [id, i] of Object.entries(PICKS[fam])) {
      if (id === 'music') { jobs.push({fam, id, i, music: true}); continue; }
      const pitched = ['land', 'merge'].includes(id);
      if (pitched) for (let t = 0; t < 11; t++) jobs.push({fam, id, i, tier: t});
      else jobs.push({fam, id, i});
    }
  }
  for (const j of jobs) {
    const res = await p.evaluate(({j, LOOP, BARS_PER_CYCLE, src}) => window.__ev('(' + src + ')')(j, LOOP, BARS_PER_CYCLE), {j, LOOP, BARS_PER_CYCLE, src: (async (j, LOOP, BARS_PER_CYCLE) => {
      const SR = 44100;
      const cycle = j.music ? LOOP[j.fam][j.i] : 0;
      const dur = j.music ? cycle * 3 : 7;
      ac = new OfflineAudioContext(2, Math.ceil(SR * dur), SR);
      for (const k in PULSE) delete PULSE[k];
      NOISE = null; live = [];
      master = ac.createGain(); master.gain.value = .7; master.connect(ac.destination);
      verb = ac.createConvolver(); const len = SR * 2.4, ir = ac.createBuffer(2, len, SR);
      for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 3); }
      verb.buffer = ir; const vg = ac.createGain(); vg.gain.value = .5; verb.connect(vg); vg.connect(master);
      delay = ac.createDelay(1); delay.delayTime.value = .28; const fb = ac.createGain(); fb.gain.value = .32; const dg = ac.createGain(); dg.gain.value = .35;
      delay.connect(fb); fb.connect(delay); delay.connect(dg); dg.connect(master);
      if (j.music) { const mb = bus(.5, .15); mb.gain.value = .9; MUSIC[j.fam][j.i][2](mb, 0, BARS_PER_CYCLE * 3); }
      else { const s = SOUNDS.find(x => x.id === j.id); s[j.fam][j.i][2](0.005, j.tier ?? 0); }
      const buf = await ac.startRendering();
      let L = buf.getChannelData(0), R = buf.getChannelData(1);
      if (j.music) { const a = Math.round(cycle * SR), n = Math.round(cycle * SR); L = L.slice(a, a + n); R = R.slice(a, a + n); }
      else {
        // Trim the silent tail (below -66 dB) and fade the last 20 ms.
        let end = L.length; const th = 0.0005;
        while (end > 1 && Math.abs(L[end - 1]) < th && Math.abs(R[end - 1]) < th) end--;
        end = Math.min(L.length, end + Math.round(SR * .01));
        L = L.slice(0, end); R = R.slice(0, end);
        const f = Math.min(end, Math.round(SR * .02));
        for (let k = 0; k < f; k++) { const g = k / f; L[end - 1 - k] *= g; R[end - 1 - k] *= g; }
      }
      let peak = 0; for (let k = 0; k < L.length; k++) peak = Math.max(peak, Math.abs(L[k]), Math.abs(R[k]));
      const n = L.length, bytes = new Uint8Array(44 + n * 4), dv = new DataView(bytes.buffer);
      const w = (o, s) => { for (let k = 0; k < s.length; k++) bytes[o + k] = s.charCodeAt(k); };
      w(0, 'RIFF'); dv.setUint32(4, 36 + n * 4, true); w(8, 'WAVEfmt '); dv.setUint32(16, 16, true); dv.setUint16(20, 1, true); dv.setUint16(22, 2, true);
      dv.setUint32(24, SR, true); dv.setUint32(28, SR * 4, true); dv.setUint16(32, 4, true); dv.setUint16(34, 16, true); w(36, 'data'); dv.setUint32(40, n * 4, true);
      const cl = v => Math.max(-1, Math.min(1, v)) * 32767;
      for (let k = 0; k < n; k++) { dv.setInt16(44 + k * 4, cl(L[k]), true); dv.setInt16(46 + k * 4, cl(R[k]), true); }
      let s = ''; for (let k = 0; k < bytes.length; k += 32768) s += String.fromCharCode.apply(null, bytes.subarray(k, k + 32768));
      return {b64: btoa(s), peak, secs: n / SR};
    }).toString()});
    const name = j.music ? 'music' : j.id + (j.tier != null ? '_' + String(j.tier).padStart(2, '0') : '');
    const dir = path.join(OUT, j.fam); fs.mkdirSync(dir, {recursive: true});
    fs.writeFileSync(path.join(dir, name + '.wav'), Buffer.from(res.b64, 'base64'));
    console.log(j.fam, name, 'peak', res.peak.toFixed(3), 'secs', res.secs.toFixed(2));
  }
  console.log('errors', JSON.stringify(errs));
  await b.close();
})();
