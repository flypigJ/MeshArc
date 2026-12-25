import assert from 'node:assert/strict';
import test from 'node:test';
import { createMemoryFileIo, loadEtsModules } from './helpers/ets-vm-loader.mjs';

const cacheDir = '/data/storage/el2/base/haps/entry/cache';
const filesDir = '/data/storage/el2/base/haps/entry/files';
const requestPath = filesDir + '/taildrop-send-request.json';
const peer = { key: 'peer-0123456789abcdef', name: 'Receiver', online: true };

function fixture() {
  const mem = createMemoryFileIo();
  const dirs = new Set();
  const { fileIo, files, descriptors } = mem;
  Object.assign(fileIo, {
    accessSync: path => dirs.has(path) || files.has(path),
    access: async path => dirs.has(path) || files.has(path),
    mkdir: async (path, recursive) => {
      if (!recursive && dirs.has(path)) throw Error('already exists');
      dirs.add(path);
    },
    rmdirSync: path => dirs.delete(path),
    open: async (path, mode) => {
      const resolved = path.replace(/^file:\/\//, '');
      if (mode === fileIo.OpenMode.READ_ONLY) {
        if (!files.has(resolved)) throw Error('no source');
        return { fd: 100, name: resolved.split('/').pop(), path: resolved };
      }
      return fileIo.openSync(path, mode);
    },
    write: async (fd, data) => fileIo.writeSync(fd, data),
    close: async file => { if (descriptors.has(file.fd)) fileIo.closeSync(file); },
    lstat: async path => fileIo.statSync(path)
  });
  const scope = { fileIo, fileUri: { getUriFromPath: path => 'file://' + path }, Date };
  loadEtsModules([
    'services/AtomicFileStore', 'services/RecoverableCachePaths', 'services/TaildropContentGateway',
    'services/TaildropReceiveGateway', 'services/TaildropSendGateway', 'services/TaildropSessionController'
  ], scope);
  const state = { text: '', visible: false, preparing: false, transfer: { state: 'idle' },
    peers: [peer], toasts: [], events: [], generation: 1, epoch: 1 };
  const ctrl = new scope.TaildropSessionController({
    getFilesDir: () => filesDir, getCacheDir: () => cacheDir, getServerFilesRoot: () => filesDir,
    getAbilityContext: () => ({ cacheDir, filesDir }),
    getLifecycleGeneration: () => state.generation, getControlServerEpoch: () => state.epoch,
    isAppShellReady: () => true,
    isAppLockRequired: () => false, isAppLockAuthenticating: () => false,
    isConnected: () => true, getTaildropState: () => 'ready',
    getTaildropTargets: () => state.peers, isTaildropReceiveInProgress: () => false,
    getTaildropTransfer: () => state.transfer, setTaildropTransfer: value => { state.transfer = value; },
    setTaildropTransferRate() {}, setTaildropTransferEtaSeconds() {}, onCacheContentsChanged() {},
    isTaildropPreparing: () => state.preparing, setTaildropPreparing: v => { state.preparing = v; },
    getTaildropTextInput: () => state.text, setTaildropTextInput: v => { state.text = v; },
    setTaildropTextInputCanSend() {}, isTaildropTextEditorVisible: () => state.visible,
    setTaildropTextEditorVisible: value => { state.visible = value; },
    showTaildropToast: msg => state.toasts.push(msg),
    recordDiagnosticEvent: (...args) => state.events.push(args)
  });
  ctrl.chooseTaildropText(peer);
  return { ...mem, dirs, state, ctrl };
}

const settle = () => new Promise(resolve => setImmediate(resolve));

test('sending the typed text stages just the UTF-8 payload and queues a standard Taildrop request', async () => {
  const f = fixture();
  const text = '  你好 🛰️\nMeshArc\r\n';
  f.state.text = text;
  f.ctrl.sendTaildropText();
  f.ctrl.sendTaildropText();
  await settle();
  assert.deepEqual(f.state.toasts, []);
  assert.equal(f.state.transfer.state, 'queued');
  assert.equal(f.state.visible, false);
  assert.equal(f.state.preparing, false);
  const request = JSON.parse(f.files.get(requestPath));
  const outbox = cacheDir + '/taildrop-outbox';
  assert.equal(request.targetKey, peer.key);
  assert.equal(request.outboxRoot, outbox);
  assert.equal(request.files.length, 1);
  const [file] = request.files;
  assert.equal(file.path, outbox + '/' + request.requestId + '/0.taildrop');
  assert.equal(file.name, 'taildrop-text-' + request.requestId + '.txt');
  assert.equal(file.size, Buffer.byteLength(text));
  assert.equal(f.files.get(file.path), text);
  assert.equal(f.files.size, 2);
  assert.equal(f.descriptors.size, 0);
  assert.deepEqual(f.state.events, [['taildrop_send_queued', 'transfer']]);
  assert.ok(!f.files.get(requestPath).includes('你好'));
});

test('a short text write cleans partial data, keeps the draft and allows a retry', async () => {
  const f = fixture();
  f.state.text = '中文🔑';
  f.setFailure('short_write');
  f.ctrl.sendTaildropText();
  await settle();
  assert.equal(f.files.size, 0);
  assert.equal(f.descriptors.size, 0);
  assert.equal(f.state.preparing, false);
  assert.equal(f.state.visible, true);
  assert.equal(f.state.text, '中文🔑');
  assert.deepEqual(f.state.toasts, ['transfer_text_prepare_failed']);
  f.setFailure('');
  f.ctrl.sendTaildropText();
  await settle();
  assert.equal(f.state.transfer.state, 'queued');
  assert.equal(f.state.visible, false);
});

test('blank drafts and peers that disappear during staging never leave a request or payload', async () => {
  const f = fixture();
  f.state.text = '  \n ';
  f.ctrl.sendTaildropText();
  assert.equal(f.state.preparing, false);
  assert.equal(f.files.size, 0);
  f.state.text = 'test';
  f.ctrl.sendTaildropText();
  f.state.peers = [];
  await settle();
  assert.equal(f.files.size, 0);
  assert.equal(f.descriptors.size, 0);
  assert.equal(f.state.preparing, false);
  assert.equal(f.state.transfer.state, 'idle');
  assert.equal(f.state.visible, true);
});

test('switching profiles while the write is pending discards the text before IPC', async () => {
  const f = fixture();
  f.state.text = 'Draft for original profile';
  f.ctrl.sendTaildropText();
  f.state.epoch++;
  await settle();
  assert.equal(f.files.size, 0);
  assert.equal(f.descriptors.size, 0);
  assert.equal(f.state.transfer.state, 'idle');
  assert.equal(f.state.preparing, false);
});

test('a picker URI pointing to a private cache file is still refused, even with the text filename', async () => {
  const f = fixture();
  const path = cacheDir + '/taildrop-text-42.txt';
  f.files.set(path, 'private');
  f.ctrl.closeTaildropTextEditor();
  assert.equal(await f.ctrl.queueTaildropFiles(peer, ['file://' + path]), false);
  assert.deepEqual(f.state.toasts, ['transfer_file_copy_failed']);
  assert.equal(f.files.get(path), 'private');
  assert.equal(f.files.size, 1);
});
