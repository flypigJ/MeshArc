// The initial account lookup and an expired session have different actions.
// Only an explicit NeedsLogin response permits a login prompt.
export type SignInStep = 'confirm' | 'edit' | 'checking' | 'retry' | 'ready' | 'opening' |
  'browser' | 'key' | 'switching' | 'approval';

export interface SignInState {
  confirmed: boolean;
  editing: boolean;
  switching: boolean;
  loginRequired: boolean;
  loginBusy: boolean;
  browserOpened: boolean;
  keyVisible: boolean;
  needsApproval: boolean;
  retryAvailable: boolean;
}

export function signInStep(state: SignInState): SignInStep {
  if (state.switching) return 'switching';
  if (state.editing) return 'edit';
  if (!state.confirmed) return 'confirm';
  if (state.needsApproval) return 'approval';
  if (state.keyVisible) return 'key';
  if (state.loginBusy) return state.browserOpened ? 'browser' : 'opening';
  if (state.retryAvailable) return 'retry';
  return state.loginRequired ? 'ready' : 'checking';
}

export type SignInFailure = 'none' | 'browser' | 'timeout' | 'login';

export function signInFailure(status: string): SignInFailure {
  if (!status.startsWith('FAILED')) return 'none';
  if (status.includes('secure browser handoff')) return 'browser';
  if (status.includes('timed out')) return 'timeout';
  return 'login';
}
