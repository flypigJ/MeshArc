import assert from 'node:assert/strict';
import test from 'node:test';
import { loadEtsModules } from './helpers/ets-vm-loader.mjs';

function desktop(mode) {
  const f = { prompts: 0, minimized: 0, messages: [], events: [], stored: mode, listeners: new Map() };
  const sandbox = {
    AtomicFileStore: {
      readTextBounded: () => f.stored,
      writeAtomic: (path, content) => {
        assert.equal(path, '/files/desktop-close-action');
        if (f.readOnly) return false;
        f.stored = content;
        return true;
      }
    },
    window: { WindowEventType: { WINDOW_HIDDEN: 4, WINDOW_SHOWN: 1 } },
    AppStorage: { setOrCreate: (key, value) => { f.preference = [key, value]; } },
    $r: id => id
  };
  loadEtsModules(['services/DesktopWindowController'], sandbox,
    { Controller: 'DesktopWindowController', Preferences: 'DesktopClosePreferences' });
  const main = {
    on: (name, fn) => f.listeners.set(name, fn),
    off: (name, fn) => { assert.equal(f.listeners.get(name), fn); f.listeners.delete(name); },
    minimize: async () => { if (f.reject) throw Error('unsupported'); f.minimized++; }
  };
  const ask = () => new Promise(resolve => {
    f.prompts++;
    f.choose = (mode, remember = false) => resolve({ mode, remember });
  });
  f.controller = new sandbox.Controller(main, '/files', ask, v => f.events.push(v), m => f.messages.push(m));
  f.controller.attach();
  f.preferences = sandbox.Preferences;
  f.close = f.listeners.get('windowWillClose');
  f.event = f.listeners.get('windowEvent');
  return f;
}

test('first close prompts once, dismissing leaves the window and stored selection unchanged', async () => {
  const f = desktop('corrupt');
  const pending = f.close();
  assert.equal(await f.close(), true);
  assert.equal(f.prompts, 1);
  f.choose('ask');
  assert.equal(await pending, true);
  assert.equal(f.minimized, 0);
  assert.equal(f.stored, 'corrupt');
});

test('the remembered action is reversible and exit is left to the OS', async () => {
  const f = desktop();
  const first = f.close();
  f.choose('minimize', true);
  assert.equal(await first, true);
  assert.deepEqual(f.preference, ['desktopCloseMode', 'minimize']);
  assert.equal(await f.close(), true);
  assert.equal(f.minimized, 2);
  assert.equal(f.prompts, 1);
  assert.equal(f.preferences.save('/files', 'ask'), true);
  const third = f.close();
  f.choose('exit', false);
  assert.equal(await third, false);
  assert.equal(f.stored, 'ask');
  assert.equal(await desktop('exit').close(), false);
});

test('unsupported minimization keeps the window open and releases a remembered mode', async () => {
  const f = desktop('minimize');
  f.reject = true;
  assert.equal(await f.close(), true);
  assert.equal(f.stored, 'ask');
  assert.equal(f.messages[0], 'app.string.desktop_minimize_failed');
});

test('a failed save does not advertise a persisted choice', async () => {
  const f = desktop();
  f.readOnly = true;
  const pending = f.close();
  f.choose('minimize', true);
  assert.equal(await pending, true);
  assert.equal(f.minimized, 1);
  assert.equal(f.preference, undefined);
  assert.equal(f.messages[0], 'app.string.desktop_preference_failed');
});

test('visibility follows both window and ability, ignoring focus loss and duplicate notifications', () => {
  const f = desktop();
  f.event(3);
  assert.deepEqual(f.events, []);
  f.event(4);
  f.event(4);
  f.controller.onAbilityVisibility(false);
  f.event(1);
  assert.deepEqual(f.events, [false]);
  f.controller.onAbilityVisibility(true);
  f.controller.onAbilityVisibility(true);
  f.event(4);
  f.event(1);
  assert.deepEqual(f.events, [false, true, false, true]);
});

test('a decision belonging to a destroyed window is discarded', async () => {
  const f = desktop();
  const pending = f.close();
  f.controller.detach();
  f.event(4);
  f.choose('minimize', true);
  assert.equal(await pending, true);
  assert.equal(f.minimized, 0);
  assert.equal(f.stored, undefined);
  assert.equal(f.listeners.size, 0);
  assert.deepEqual(f.events, []);
});
