package main

import (
	"context"
	"encoding/json"
	"runtime"
	"sync"
	"time"

	"tailscale.com/ipn/ipnstate"
	"tailscale.com/tailcfg"
	"tailscale.com/util/mesharcdiag"
)

// Supplied by build-go.ps1 from the reviewed source manifest, never a key.
var pathDiagnosticBuild = "working-tree-unrecorded"

var pathProbeGate struct {
	sync.Mutex
	running bool
	last    time.Time
}

type pathDiagnosticCommand struct {
	ProtectionCode int64  `json:"protectionCode"`
	Action         string `json:"action"`
	PeerKey        string `json:"peerKey,omitempty"`
	Seconds        int    `json:"seconds"`
	Stage          int64  `json:"stage"`
	Code           int64  `json:"code"`
	Generation     int64  `json:"generation"`
	Revision       int64  `json:"revision"`
	NetID          int64  `json:"netId"`
	Interface      string `json:"interface"`
	Bearer         int64  `json:"bearer"`
	IPv4Count      int64  `json:"ipv4Count"`
	IPv6Count      int64  `json:"ipv6Count"`
	Protection     int64  `json:"protection"`
}

type pathDiagnosticEnvelope struct {
	Schema      int                  `json:"schema"`
	Result      string               `json:"result"`
	BuildSource string               `json:"buildSource"`
	Core        string               `json:"core"`
	Go          string               `json:"go"`
	ExportedMS  int64                `json:"exportedMs"`
	Trace       mesharcdiag.Snapshot `json:"trace"`
}

func (b *backendController) pathDiagnostic(input string) string {
	result := "ok"
	var cmd pathDiagnosticCommand
	if len(input) > 2048 || json.Unmarshal([]byte(input), &cmd) != nil {
		result = "invalid_command"
	} else {
		switch cmd.Action {
		case "start":
			b.mu.Lock()
			ready := b.server != nil && b.externalTun && !b.starting
			b.mu.Unlock()
			if !ready {
				result = "vpn_unavailable"
			} else if mesharcdiag.Start(cmd.Seconds) != nil {
				result = "random_unavailable"
			} else {
				b.mu.Lock()
				server := b.server
				b.mu.Unlock()
				if server != nil {
					server.PathDiagnosticSnapshot()
				}
			}
		case "stop":
			mesharcdiag.Stop()
		case "clear":
			mesharcdiag.Clear()
		case "snapshot":
			if mesharcdiag.Enabled() {
				b.mu.Lock()
				server := b.server
				b.mu.Unlock()
				if server != nil {
					server.PathDiagnosticSnapshot()
				}
			}
		case "host":
			if mesharcdiag.Enabled() {
				reason := "other"
				if cmd.Bearer == 1 {
					reason = "wifi"
				}
				if cmd.Bearer == 2 {
					reason = "cellular"
				}
				if cmd.Bearer == 3 {
					reason = "offline"
				}
				mesharcdiag.Record("host_network", reason, 0, "", cmd.Interface, nil, nil, cmd.NetID, cmd.Generation, cmd.Revision, cmd.IPv4Count, cmd.IPv6Count, cmd.Stage, cmd.Code)
				protectionReason := "unknown"
				if cmd.Protection == 1 {
					protectionReason = "protected"
				}
				if cmd.Protection == 2 {
					protectionReason = "fallback"
				}
				mesharcdiag.Record("host_protection", protectionReason, 0, "", "", nil, nil, cmd.Protection, cmd.ProtectionCode, 1)
			}
		case "probe":
			result = b.startPathDiagnosticProbe(cmd.PeerKey)
		default:
			result = "invalid_command"
		}
	}
	envelope := pathDiagnosticEnvelope{Schema: 1, Result: result, BuildSource: pathDiagnosticBuild, Core: "1.104.5", Go: runtime.Version(), ExportedMS: time.Now().UnixMilli(), Trace: mesharcdiag.Read()}
	encoded, err := json.Marshal(envelope)
	if err != nil {
		return `{"schema":1,"result":"serialization_failed"}`
	}
	return string(encoded)
}

// An explicitly selected target must never fall back to an unrelated device.
// The empty key preserves the original bounded, multi-device diagnostic.
func diagnosticTargets(status *ipnstate.Status, peerKey string) []*ipnstate.PeerStatus {
	if status == nil {
		return nil
	}
	selected := make([]*ipnstate.PeerStatus, 0, 3)
	for _, peer := range status.Peer {
		if peer == nil || !peer.Online || !probeAddress(peer).IsValid() {
			continue
		}
		if peerKey != "" && (peer.ID == "" || peerStableKey(peer.ID) != peerKey) {
			continue
		}
		selected = append(selected, peer)
		if peerKey != "" || len(selected) == 3 {
			break
		}
	}
	return selected
}

func (b *backendController) startPathDiagnosticProbe(peerKey string) string {
	if peerKey != "" && !validPeerKey(peerKey) {
		return "invalid_command"
	}
	if !mesharcdiag.Enabled() {
		return "capture_disabled"
	}
	pathProbeGate.Lock()
	if pathProbeGate.running {
		pathProbeGate.Unlock()
		return "probe_busy"
	}
	if time.Since(pathProbeGate.last) < 30*time.Second {
		pathProbeGate.Unlock()
		return "probe_rate_limited"
	}
	pathProbeGate.running = true
	pathProbeGate.last = time.Now()
	pathProbeGate.Unlock()
	// Bind cancellation to this capture before launching; a new capture cannot
	// inherit an old probe's authority or results.
	sessionContext := mesharcdiag.Context()
	ctx, cancel := context.WithTimeout(sessionContext, 12*time.Second)
	go func() {
		defer cancel()
		defer func() { pathProbeGate.Lock(); pathProbeGate.running = false; pathProbeGate.Unlock() }()
		guardGoroutine("pathDiagnostics.activeProbe", nil, func() {
			if ctx.Err() != nil {
				return
			}
			b.mu.Lock()
			client, server := b.client, b.server
			b.mu.Unlock()
			if client == nil || server == nil {
				return
			}
			var targeted int64
			if peerKey != "" {
				targeted = 1
			}
			mesharcdiag.RecordIn(sessionContext, "active_probe", "start", 0, "", "", nil, nil, targeted)
			err := server.RequestPathDiagnosticSTUN()
			mesharcdiag.RecordIn(sessionContext, "restun", mesharcdiag.Result(err), 0, "", "", nil, err)
			status, err := client.Status(ctx)
			if err != nil {
				mesharcdiag.RecordIn(sessionContext, "active_probe", "error", 0, "", "", nil, err)
				return
			}
			count := 0
			for _, peer := range diagnosticTargets(status, peerKey) {
				if ctx.Err() != nil {
					break
				}
				count++
				target := probeAddress(peer)
				for attempt := 0; attempt < 3; attempt++ {
					// Immediate relay responses can all finish before a direct
					// endpoint has time to reply. Space out a targeted probe.
					if attempt > 0 && peerKey != "" {
						select {
						case <-ctx.Done():
						case <-time.After(time.Second):
						}
					}
					if ctx.Err() != nil {
						break
					}
					pingCtx, pingCancel := context.WithTimeout(ctx, 1200*time.Millisecond)
					r, e := client.Ping(pingCtx, target, tailcfg.PingDisco)
					pingCancel()
					if ctx.Err() != nil {
						break
					}
					reason, endpoint, latency := "error", "", 0
					if e == nil && r != nil && r.Err == "" {
						reason, _, latency = observedPeerPath(r)
						if reason == "peerRelay" {
							reason = "peer_relay"
						}
						endpoint = r.Endpoint
					}
					mesharcdiag.RecordIn(sessionContext, "active_probe", reason, 0, string(peer.ID), endpoint, nil, e, int64(attempt+1), int64(latency))
					if reason == "direct" {
						break
					}
				}
			}
			if ctx.Err() == nil {
				mesharcdiag.RecordIn(sessionContext, "active_probe", "complete", 0, "", "", nil, nil, int64(count))
			} else if sessionContext.Err() == nil {
				mesharcdiag.RecordIn(sessionContext, "active_probe", "timeout", 0, "", "", nil, ctx.Err())
			}
		})
	}()
	return "probe_started"
}
