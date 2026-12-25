import assert from 'node:assert/strict';
import test from 'node:test';
import { loadEtsModules } from './helpers/ets-vm-loader.mjs';

function fixture(present=true) {
  let resetCount=0, reads=0;
  const fileIo = {
    accessSync: () => present,
    readTextSync: () => { reads++; return 'HarmonyOS VPN Extension destroyed'; }
  };
  const vpn = loadEtsModules('services/VpnSessionController', { fileIo });
  const transfer = loadEtsModules('services/TaildropSessionController', { fileIo });
  const sandbox = {
    refreshVpnProbeStatus: vpn.VpnSessionController.prototype.refreshVpnProbeStatus,
    refreshPeerSnapshot: vpn.VpnSessionController.prototype.refreshPeerSnapshot,
    refreshTaildropSnapshot: transfer.TaildropSessionController.prototype.refreshTaildropSnapshot
  };
  const c={vpnStatus:'HarmonyOS VPN Extension Stopped', vpnAutoRecovery: { wanted: () => false },
    isConnected(){return this.vpnStatus.includes('state=Running');},preserveConfirmedVpnStatus:()=>false,
    processVpnBackendHandoffRequest(){}, resetTrafficMetrics(){},
    taildropTargets:[{key:'peer-test'}],taildropState:'ready',
    maybeExpireTaildropCache(){},taildropSnapshotFilePath:()=>'/files/targets'};
  c.host={
    getFilesDir:()=>'/files',
    isConnected:()=>c.isConnected(),
    getVpnStatus:()=>c.vpnStatus,
    setVpnStatus:v=>{c.vpnStatus=v;},
    resetTaildropSnapshot:()=>{resetCount++;c.taildropTargets=[];c.taildropState='disconnected';},
    resetStreamingStatesForDisconnect(){},
    syncHomeTitleCompact(){},
    isConnectInProgress:()=>false,
    isControlServerConfirmed:()=>true
  };
  c.connectedHomeLayoutActive=()=>false;
  return {c,sandbox,resets:()=>resetCount,reads:()=>reads};
}
test('repeated offline health probes never clear the UI backend target list',()=>{
  const f=fixture();
  for(let i=0;i<10;i++) {
    assert.equal(f.sandbox.refreshVpnProbeStatus.call(f.c),false);
    assert.equal(f.c.taildropTargets.length,1);
    assert.equal(f.c.taildropState,'ready');
  }
  assert.equal(f.resets(),0);
});
test('a real disconnect clears extension state once, even when its status file is absent',()=>{
  for(const present of [true,false]) {
    const f=fixture(present);f.c.vpnStatus='state=Running | tun=true';
    f.sandbox.refreshVpnProbeStatus.call(f.c);
    assert.equal(f.resets(),1);
    assert.equal(f.c.vpnStatus, present ? 'HarmonyOS VPN Extension destroyed' : 'HarmonyOS VPN Extension Stopped');
    f.c.taildropTargets=[{key:'backend-target'}];f.c.taildropState='ready';
    f.sandbox.refreshVpnProbeStatus.call(f.c);
    assert.equal(f.resets(),1);assert.equal(f.c.taildropTargets.length,1);
  }
});
test('offline service refresh cannot read stale extension snapshots or replace backend state with loading',()=>{
  const f=fixture();
  f.sandbox.refreshTaildropSnapshot.call(f.c,false);
  // A service refresh started while connected may complete after disconnect.
  f.sandbox.refreshTaildropSnapshot.call(f.c,true);
  f.sandbox.refreshPeerSnapshot.call(f.c);
  assert.equal(f.reads(),0);assert.equal(f.c.taildropState,'ready');assert.equal(f.c.taildropTargets.length,1);
});
