// Opens the browser version like a visitor, begins a life, takes pictures, and fails on any script error.
//   . tools/dev/env.sh; node tools/dev/web_check.js build/web shots        or an address in place of the folder
const { chromium } = require('playwright'); const http = require('http'), fs = require('fs'), path = require('path');
const [,, where, out] = process.argv; fs.mkdirSync(out, { recursive: true });
(async () => {
  let url = where, srv;
  if (!/^http/.test(where)) {
    const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.jpg': 'image/jpeg' };
    srv = http.createServer((q, r) => { const f = path.join(where, q.url.split('?')[0].replace(/\/$/, '/index.html')); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream', 'content-length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); }).listen(8123);
    url = 'http://localhost:8123/';
  }
  const slow = { timeout: 240000 };      // drawn without a graphics card, one picture can take a minute
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); const errors = []; p.setDefaultTimeout(240000);
  // On a very slow computer the click is too old when the game asks for the mouse. The game then plays without holding it, so that is no fault.
  p.on('pageerror', e => { if (!e.message.includes('user gesture is required to request Pointer Lock')) errors.push('PAGE ' + e.message); });
  p.on('console', m => { if (m.type() === 'error' || /SCRIPT ERROR/.test(m.text())) errors.push(m.text().slice(0, 300)); });
  await p.goto(url); await p.waitForFunction(() => document.getElementById('cover').hidden, null, { timeout: 400000 });
  await p.waitForTimeout(4000); await p.screenshot({ path: out + '/1-title.png', ...slow });
  for (const [x, y, wait] of [[130, 648, 4000], [120, 378, 8000], [640, 360, 20000]]) { await p.mouse.click(x, y); await p.waitForTimeout(wait); }      // no speed check, new life, click to begin
  await p.screenshot({ path: out + '/2-game.png', ...slow });
  await b.close(); srv && srv.close();
  if (errors.length) { console.log('BROWSER ERRORS', JSON.stringify(errors.slice(0, 10), null, 1)); process.exit(1); }
  console.log('BROWSER GOOD. Look at the pictures in ' + out + ': is there sky, light and an animal?');
})().catch(e => { console.error('FAILED', e.message); process.exit(1); });
