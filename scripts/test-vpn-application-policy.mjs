import assert from 'node:assert/strict';
import test from 'node:test';
import { loadEtsModules } from './helpers/ets-vm-loader.mjs';

function processUsing(files) {
  const sandbox = {
    AtomicFileStore: {
      readTextBoundedOrThrow: (path, limit) => {
        const text = files.get(path);
        if (text && Buffer.byteLength(text) > limit) throw Error('oversize');
        return text;
      },
      writeAtomic: (path, text) => { files.set(path, text); return true; }
    }
  };
  loadEtsModules(['services/VpnApplicationPolicy'], sandbox, { store: 'VpnApplicationStore' });
  return sandbox.store;
}

test('a new extension process gets only the saved server/profile list, and reset is explicit', () => {
  const files = new Map(), ui = processUsing(files);
  const one = '/files/server-a/p1', two = '/files/server-a/p2', other = '/files/server-b/p1';
  const input = ui.fromInput('only', 'com.example.reader\ncom.example.reader，com.example.cam');
  assert.deepEqual([...input.bundles], ['com.example.reader', 'com.example.cam']);
  assert.equal(ui.save(one, input), true);
  assert.equal(ui.save(two, ui.fromInput('exclude', 'com.example.else')), true);
  const extension = processUsing(files);
  assert.equal(extension.load(other).mode, 'default');
  assert.equal(extension.load(two).mode, 'exclude');
  assert.deepEqual([...extension.load(one).bundles], [...input.bundles]);
  assert.equal(ui.save(one, ui.fromInput('default', 'com.example.reader')), true);
  assert.equal(extension.load(one).mode, 'default');
  assert.deepEqual([...extension.load(one).bundles], []);
  assert.equal(extension.load(two).mode, 'exclude');
});

test('invalid edits cannot replace a valid policy, including self and empty allow lists', () => {
  const svc = processUsing(new Map());
  assert.equal(svc.save('/a', svc.fromInput('only', 'com.example.a')), true);
  for (const raw of ['', 'io.github.tailscaleohos', 'X', 'a.b.c', 'com.example.', '.org.sample.reader',
    'com._bad.name', 'com.example.a_', 'com.example.bad-name', '123.example.cam', 'com.example.' + 'x'.repeat(117)]) {
    assert.equal(svc.save('/a', svc.fromInput('only', raw)), false, raw);
  }
  assert.deepEqual([...svc.load('/a').bundles], ['com.example.a']);
  assert.throws(() => svc.load(''));
  assert.equal(svc.save('', svc.fromInput('default', '')), false);
});

test('the platform limit includes the reserved MeshArc exclusion slot', () => {
  const svc = processUsing(new Map());
  const entries = n => Array.from({ length: n }, (_, index) => 'com.example.app' + index);
  for (const [mode, max] of [['only', 256], ['exclude', 255]]) {
    assert.equal(svc.save('/p', { mode, bundles: entries(max) }), true);
    assert.equal(svc.save('/p', { mode, bundles: entries(max + 1) }), false);
    assert.equal(svc.load('/p').bundles.length, max);
  }
});

test('malformed, truncated and oversized saved policies never become the default', () => {
  const files = new Map(), svc = processUsing(files);
  for (const raw of ['{', 'null', '{"mode":"only","bundles":[1]}', '{"mode":"xyz","bundles":[]}',
    '{"mode":"default","bundles":["com.example.reader"]}', ' '.repeat(37000)]) {
    files.set('/x/vpn-application-policy.json', raw);
    assert.throws(() => svc.load('/x'));
  }
});
