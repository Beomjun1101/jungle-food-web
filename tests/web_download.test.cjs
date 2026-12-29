// node --test tests/web_download.test.cjs
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const vm = require('node:vm');

const page = readFileSync(join(__dirname, '../tools/web/page.html'), 'utf8');
const source = page.slice(page.indexOf('async function part('), page.indexOf('// Six at a time'));
function loader() {
  const calls = [], timers = new Map();
  let now = 0;
  const context = {
    moved: 0, got: {}, loaded() {}, navigator: {onLine: true}, AbortController,
    Date: {now: () => now},
    setTimeout(fn, delay) { timers.set(fn, now + delay); return fn; },
    clearTimeout(fn) { timers.delete(fn); },
    fetch(name, {signal}) {
      return new Promise((resolve, reject) => {
        signal.addEventListener('abort', () => reject(new Error('idle')));
        calls.push({signal, finish: () => resolve(new Response('ok'))});
      });
    }
  };
  vm.runInNewContext(source, context);
  async function advance(ms) {
    now += ms;
    for (const [fn, at] of timers) if (at <= now) { timers.delete(fn); fn(); }
    await new Promise(resolve => setImmediate(resolve));
  }
  return {context, advance, calls, timers};
}

test('a part can wait behind an active engine download for over 90 seconds', async () => {
  const {context, advance, calls, timers} = loader();
  const part = context.part(['queued.bin', 2]);
  for (let i = 1; i <= 6; i++) {
    await advance(20000);
    context.moved = context.Date.now();
    assert.equal(calls[0].signal.aborted, false);
  }
  calls[0].finish();
  assert.deepEqual(Array.from(await part), [111, 107]);
  assert.equal(timers.size, 0);
});

test('no progress still triggers a retry after 30 seconds', async () => {
  const {context, advance, calls, timers} = loader();
  const part = context.part(['stalled.bin', 2]);
  await advance(30000);
  assert.equal(calls[0].signal.aborted, true);
  await advance(1500);
  calls[1].finish();
  assert.deepEqual(Array.from(await part), [111, 107]);
  assert.equal(timers.size, 0);
});
