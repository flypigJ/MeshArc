import { AtomicFileStore } from './AtomicFileStore';

export const VPN_BUNDLE_NAME: string = 'io.github.tailscaleohos';
export type VpnApplicationMode = 'default' | 'only' | 'exclude';
export interface VpnApplicationPolicy {
  mode: VpnApplicationMode;
  bundles: string[];
}

const POLICY_FILE: string = '/vpn-application-policy.json';
const MAX_BYTES: number = 36 * 1024;
const MAX_APPLICATIONS: number = 256;

// Store the user's policy separately from the core's address/route snapshot.
// An absent policy keeps the original behavior. A damaged policy must not
// quietly turn a restricted VPN into one that accepts all applications.
export class VpnApplicationStore {
  static fromInput(mode: VpnApplicationMode, text: string): VpnApplicationPolicy {
    const bundles: string[] = mode === 'default' ? [] :
      Array.from(new Set<string>(text.split(/[\s,，]+/).filter((name: string) => name.length > 0)));
    return { mode: mode, bundles: bundles };
  }

  static problem(policy: VpnApplicationPolicy): string {
    if (!policy || !Array.isArray(policy.bundles)) return 'invalid';
    if (policy.mode === 'default') return policy.bundles.length === 0 ? '' : 'invalid';
    if (policy.mode !== 'only' && policy.mode !== 'exclude') return 'invalid';
    if (policy.bundles.length === 0) return 'empty';
    // The exclusion list always reserves one slot for MeshArc itself.
    const max: number = policy.mode === 'only' ? MAX_APPLICATIONS : MAX_APPLICATIONS - 1;
    if (policy.bundles.length > max) return 'limit';
    for (const name of policy.bundles) {
      if (typeof name !== 'string' || name.length < 7 || name.length > 128 ||
        !/^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9][A-Za-z0-9_]*){2,}$/.test(name) ||
        name.includes('_.') || name.endsWith('_')) return 'invalid';
      if (name === VPN_BUNDLE_NAME) return 'self';
    }
    return '';
  }

  static load(root: string): VpnApplicationPolicy {
    if (!root) throw new Error('vpn_apps_scope');
    const raw = AtomicFileStore.readTextBoundedOrThrow(root + POLICY_FILE, MAX_BYTES);
    if (raw === undefined) return { mode: 'default', bundles: [] };
    const policy: VpnApplicationPolicy = JSON.parse(raw) as VpnApplicationPolicy;
    if (VpnApplicationStore.problem(policy)) throw new Error('vpn_apps_invalid');
    return { mode: policy.mode, bundles: policy.bundles.slice() };
  }

  static save(root: string, policy: VpnApplicationPolicy): boolean {
    if (!root || VpnApplicationStore.problem(policy)) return false;
    return AtomicFileStore.writeAtomic(root + POLICY_FILE, JSON.stringify({
      mode: policy.mode, bundles: policy.bundles
    }));
  }
}
