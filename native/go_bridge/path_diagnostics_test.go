package main

import (
	"encoding/json"
	"net/netip"
	"strings"
	"testing"

	"tailscale.com/ipn/ipnstate"
	"tailscale.com/tailcfg"
	"tailscale.com/types/key"
)

func TestDiagnosticTargetNeverFallsBackToAnotherPeer(t *testing.T) {
	status := &ipnstate.Status{Peer: make(map[key.NodePublic]*ipnstate.PeerStatus)}
	for _, id := range []string{"first", "second", "third", "fourth", "chosen"} {
		peer := &ipnstate.PeerStatus{ID: tailcfg.StableNodeID(id), Online: true,
			TailscaleIPs: []netip.Addr{netip.MustParseAddr("fd7a:115c:a1e0::1"), netip.MustParseAddr("100.90.90.90")}}
		status.Peer[key.NewNode().Public()] = peer
	}
	if got := len(diagnosticTargets(status, "")); got != 3 {
		t.Fatalf("automatic diagnostic probed %d peers", got)
	}
	target := peerStableKey("chosen")
	selected := diagnosticTargets(status, target)
	if len(selected) != 1 || selected[0].ID != "chosen" || !probeAddress(selected[0]).Is4() {
		t.Fatal("did not select the requested peer and its primary address")
	}
	peer := selected[0]
	peer.TailscaleIPs = peer.TailscaleIPs[:1]
	if !probeAddress(peer).Is6() {
		t.Fatal("did not preserve the IPv6-only destination")
	}
	peer.Online = false
	if len(diagnosticTargets(status, target)) != 0 {
		t.Fatal("an offline target was silently replaced")
	}
	peer.Online = true
	peer.TailscaleIPs = nil
	if len(diagnosticTargets(status, target)) != 0 || len(diagnosticTargets(status, peerStableKey("removed"))) != 0 {
		t.Fatal("unexpected destination for a missing target or address")
	}
}

func TestDiagnosticCommandRejectsInvalidTargetWithoutIncludingItInReport(t *testing.T) {
	controller := &backendController{}
	text := controller.pathDiagnostic(`{"action":"probe","peerKey":"private-host.example.org"}`)
	var report pathDiagnosticEnvelope
	if json.Unmarshal([]byte(text), &report) != nil || report.Result != "invalid_command" ||
		strings.Contains(text, "private-host") || strings.Contains(text, "peerKey") {
		t.Fatal("unsafe diagnostic command response")
	}
}

func TestObservedPeerPathMatchesTheActualSample(t *testing.T) {
	for _, tc := range []struct {
		reply        ipnstate.PingResult
		path, region string
		ms           int
	}{
		{ipnstate.PingResult{PeerRelay: "relay", LatencySeconds: .025}, "peerRelay", "", 25},
		{ipnstate.PingResult{DERPRegionID: 1, DERPRegionCode: "abc", LatencySeconds: .093}, "derp", "abc", 93},
		{ipnstate.PingResult{Endpoint: "direct", LatencySeconds: .0059}, "direct", "", 6},
		{ipnstate.PingResult{LatencySeconds: .0059}, "unknown", "", 6},
	} {
		path, region, latency := observedPeerPath(&tc.reply)
		if path != tc.path || region != tc.region || latency != tc.ms {
			t.Fatalf("got (%q, %q, %d), want (%q, %q, %d)", path, region, latency, tc.path, tc.region, tc.ms)
		}
	}
}
