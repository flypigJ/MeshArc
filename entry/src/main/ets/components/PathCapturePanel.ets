import { common } from '@kit.AbilityKit';
import { PathCaptureSummary, PathDiagnosticService } from '../services/PathDiagnosticService';
import { UiTokens } from './UiTokens';

export interface PathTarget {
  key: string;
  name: string;
}

interface CaptureAction {
  id: string;
  label: Resource;
  primary: boolean;
  enabled: boolean;
  run: () => void;
}

@Component
export struct PathCapturePanel {
  @Prop @Watch('refreshCapture') active: boolean = false;
  @Prop @Watch('refreshCapture') connected: boolean = false;
  @Prop busy: boolean = false;
  @Prop reportBusy: boolean = false;
  @Prop targets: PathTarget[] = [];
  @Prop status: string = '';
  @Prop @Watch('refreshCapture') revision: number = 0;
  @Require canRun: () => boolean;
  @Require request: (action: string, target?: string) => void;
  @Require stopAndShare: () => void;
  @State private targetKey: string = '';
  @State private remaining: number = 0;
  @State private capture: PathCaptureSummary = { deadlineMs: 0, probe: '', latencyMs: 0, dropped: false };
  private timer: number = -1;
  private checkProbeAt: number = 0;

  aboutToAppear(): void {
    this.refreshCapture();
  }

  aboutToDisappear(): void {
    this.stopClock();
  }

  private stopClock(): void {
    if (this.timer >= 0) clearInterval(this.timer);
    this.timer = -1;
  }

  private refreshCapture(): void {
    this.stopClock();
    if (!this.active) return;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.capture = PathDiagnosticService.summary(context.filesDir);
    this.remaining = Math.max(0, Math.ceil((this.capture.deadlineMs - Date.now()) / 1000));
    if (this.remaining === 0 || !this.connected) return;
    // The native probe runs asynchronously with a 12-second deadline.
    // Refresh once after the budget, without polling the extension every second.
    this.checkProbeAt = this.status === 'probe: probe_started' || this.status.endsWith(': probe_busy') ||
      this.capture.probe === 'pending' ? Date.now() + 13000 : 0;
    this.timer = setInterval(() => {
      const now: number = Date.now();
      this.remaining = Math.max(0, Math.ceil((this.capture.deadlineMs - now) / 1000));
      if (this.remaining === 0) this.stopClock();
      if (!this.connected || !this.canRun() || this.busy || this.reportBusy) return;
      if (this.remaining === 0 || (this.checkProbeAt > 0 && now >= this.checkProbeAt)) {
        this.checkProbeAt = 0;
        this.request('snapshot');
      }
    }, 1000);
  }

  private targetIndex(): number {
    if (this.targetKey === '') return 0;
    const index: number = this.targets.findIndex((peer: PathTarget) => peer.key === this.targetKey);
    return index < 0 ? -1 : index + 1;
  }

  private options(): SelectOption[] {
    const choices: SelectOption[] = [{ value: $r('app.string.path_target_auto') }];
    for (const peer of this.targets) choices.push({ value: peer.name });
    return choices;
  }

  private selection(): ResourceStr {
    const index: number = this.targetIndex();
    if (index < 0) return $r('app.string.path_target_missing');
    return index === 0 ? $r('app.string.path_target_auto') : this.targets[index - 1].name;
  }

  private probe(): void {
    if (!this.connected || this.remaining <= 0 || this.targetIndex() < 0 || this.busy) return;
    this.request('probe', this.targetKey === '' ? undefined : this.targetKey);
  }

  private resultText(): ResourceStr {
    if (this.status.endsWith(': probe_rate_limited')) return $r('app.string.path_rate_limit');
    if (this.status.endsWith(': probe_busy') || this.status === 'probe: probe_started') {
      if (!this.connected || this.remaining === 0) return $r('app.string.path_probe_incomplete');
      return $r('app.string.path_probe_running');
    }
    if (this.status.endsWith(': capture_disabled')) return $r('app.string.path_not_active');
    if (this.status !== '' && !this.status.endsWith(': ok')) return $r('app.string.path_failed');
    if (this.status === 'clear: ok') return $r('app.string.path_cleared');
    switch (this.capture.probe) {
      case 'direct': return $r('app.string.path_probe_direct', this.capture.latencyMs);
      case 'peer_relay': return $r('app.string.path_probe_peer_relay', this.capture.latencyMs);
      case 'derp': return $r('app.string.path_probe_derp', this.capture.latencyMs);
      case 'complete': return $r('app.string.path_probe_complete');
      case 'pending': return this.remaining > 0 ? $r('app.string.path_probe_running') :
        $r('app.string.path_probe_incomplete');
      case 'no_target': return $r('app.string.path_target_missing');
      case 'no_reply': return $r('app.string.path_probe_no_response');
      case 'incomplete':
      case 'error':
      case 'timeout': return $r('app.string.path_probe_incomplete');
      default: return this.status === 'stop: ok' ? $r('app.string.path_stopped') : '';
    }
  }

  @Builder
  private Action($$: CaptureAction) {
    Button($$.label, { type: ButtonType.Capsule,
      buttonStyle: $$.primary ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL })
      .id($$.id).width('100%').height(48).fontSize(15)
      .enabled($$.enabled && !this.busy && !this.reportBusy && this.connected)
      .onClick(() => $$.run())
  }

  build() {
    Column({ space: 12 }) {
      Text($r('app.string.path_diag_title'))
        .fontSize(UiTokens.SECTION_TITLE_SIZE).fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary')).width('100%')
      Text($r('app.string.path_diag_description'))
        .fontSize(14).fontColor($r('sys.color.font_secondary')).width('100%')
      if (this.connected) {
        Select(this.options())
          .selected(this.targetIndex())
          .value(this.selection())
          .accessibilityText($r('app.string.path_target_label'))
          .id('path-diag-target').height(48).width('100%')
          .enabled(!this.busy && (this.remaining === 0 || this.status !== 'probe: probe_started'))
          .onSelect((index: number, value?: string) => {
            if (index === 0) {
              this.targetKey = '';
            } else if (index > 0 && index <= this.targets.length && this.targets[index - 1].name === value) {
              this.targetKey = this.targets[index - 1].key;
            }
          })
        if (this.remaining > 0) {
          Text($r('app.string.path_countdown', this.remaining))
            .id('path-diag-countdown').fontSize(14).fontColor($r('sys.color.font_emphasize')).width('100%')
          this.Action({ id: 'path-diag-probe', label: $r('app.string.path_diag_probe'), primary: false,
            enabled: this.targetIndex() >= 0 && this.targets.length > 0 && this.status !== 'probe: probe_started',
            run: () => this.probe() })
          this.Action({ id: 'path-diag-stop-export', label: $r('app.string.path_stop_export'), primary: true,
            enabled: !this.reportBusy, run: () => this.stopAndShare() })
          this.Action({ id: 'path-diag-stop', label: $r('app.string.path_diag_stop'), primary: false,
            enabled: true, run: () => this.request('stop') })
        } else {
          this.Action({ id: 'path-diag-start', label: $r('app.string.path_diag_start'), primary: false,
            enabled: true, run: () => this.request('start') })
        }
        Button($r('app.string.path_diag_clear'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .id('path-diag-clear').height(44).enabled(!this.busy && !this.reportBusy)
          .onClick(() => this.request('clear'))
      } else {
        Text($r('app.string.path_connect_first'))
          .fontSize(14).fontColor($r('sys.color.font_secondary')).width('100%')
      }
      if (this.resultText() !== '') {
        Text(this.resultText()).id('path-diag-status').fontSize(14).width('100%')
          .fontColor($r('sys.color.font_primary'))
      }
      if (this.capture.dropped) {
        Text($r('app.string.path_sampled')).fontSize(13).width('100%')
          .fontColor($r('sys.color.font_secondary'))
      }
    }.width('100%')
  }
}
