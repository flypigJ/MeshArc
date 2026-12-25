import { fileIo } from '@kit.CoreFileKit';
import { PeerSummary } from '@tailscale/common';
import { AtomicFileStore } from './AtomicFileStore';

const MAX_PIN_BYTES: number = 64 * 1024;

// The caller supplies the active server/profile root. Only opaque, stable
// peer IDs go on disk. A missing device can still return on the next sync.
export class PinnedPeers {
  static read(root: string): string[] {
    const path: string = root + '/pinned-peers.json';
    if (!fileIo.accessSync(path)) return [];
    if (fileIo.statSync(path).size > MAX_PIN_BYTES) throw new Error('pin_limit');
    const keys: string[] = JSON.parse(fileIo.readTextSync(path)) as string[];
    if (!Array.isArray(keys) || !keys.every((key: string) => PinnedPeers.validKey(key))) {
      throw new Error('invalid_pins');
    }
    return keys;
  }

  static toggle(root: string, key: string): string[] {
    if (!PinnedPeers.validKey(key)) throw new Error('invalid_peer');
    const keys: string[] = PinnedPeers.read(root);
    const next: string[] = keys.includes(key) ? keys.filter((item: string) => item !== key) : keys.concat(key);
    AtomicFileStore.writeAtomicOrThrow(root + '/pinned-peers.json', JSON.stringify(next),
      { owner: 'pinned-peers', maxBytes: MAX_PIN_BYTES });
    return next;
  }

  static ordered(peers: PeerSummary[], keys: string[]): PeerSummary[] {
    if (keys.length === 0) return peers;
    const pins: Set<string> = new Set(keys);
    return peers.filter((peer: PeerSummary) => pins.has(peer.key))
      .concat(peers.filter((peer: PeerSummary) => !pins.has(peer.key)));
  }

  private static validKey(key: string): boolean {
    return typeof key === 'string' && /^peer-[0-9a-f]{16}$/.test(key);
  }
}
