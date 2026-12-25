import { SignInActions, SignInPanel } from './SignInPanel';
import { SignInFailure, SignInStep } from './SignInPresentation';
import { DEFAULT_CONTROL_SERVER_URL } from '../services/ControlServerConfig';

interface PreviewScenario extends SelectOption {
  step: SignInStep;
  failed?: boolean;
}

// This screen owns its drafts. No account, persistence, VPN or browser action
// from the application is available to this component.
@Component
export struct SignInPreview {
  @State private step: SignInStep = 'ready';
  @State private failure: SignInFailure = 'none';
  @State private server: string = DEFAULT_CONTROL_SERVER_URL;
  @State private draft: string = DEFAULT_CONTROL_SERVER_URL;
  @State private sampleKey: string = 'sample-device-key';
  @State private accountIndex: number = 0;
  @Prop compact: boolean = false;
  private readonly scenarios: PreviewScenario[] = [
    { step: 'ready', value: $r('app.string.signin_preview_ready') },
    { step: 'confirm', value: $r('app.string.signin_preview_setup') },
    { step: 'edit', value: $r('app.string.signin_server_title') },
    { step: 'key', value: $r('app.string.signin_preview_key') },
    { step: 'browser', value: $r('app.string.signin_preview_browser') },
    { step: 'ready', failed: true, value: $r('app.string.signin_preview_failed') },
    { step: 'retry', value: $r('app.string.signin_preview_retry') },
    { step: 'checking', value: $r('app.string.signin_preview_check') },
    { step: 'approval', value: $r('app.string.signin_approval_title') }
  ];

  private previewIndex(): number {
    return Math.max(0, this.scenarios.findIndex((item: PreviewScenario) =>
      item.step === this.step && (item.failed ?? false) === (this.failure !== 'none')));
  }

  private show(step: SignInStep, failed: boolean = false): void {
    this.step = step;
    this.failure = failed ? 'browser' : 'none';
    this.draft = this.server;
  }

  private readonly previewActions: SignInActions = {
    editServer: () => this.show(this.step === 'edit' ? 'ready' : 'edit'),
    clearServerError: () => {},
    saveServer: () => {
      this.server = this.draft.trim();
      this.show('ready');
    },
    pickServer: (index: number) => {
      this.server = index === 0 ? DEFAULT_CONTROL_SERVER_URL : 'https://headscale.example.org';
      this.show('ready');
    },
    pickAccount: (index: number) => { this.accountIndex = index; },
    addAccount: () => this.show('ready'),
    openBrowser: () => this.show('browser'),
    stopWaiting: () => this.show('ready'),
    toggleKey: () => this.show(this.step === 'key' ? 'ready' : 'key'),
    clearKeyError: () => {},
    submitKey: () => this.show('approval'),
    retry: () => this.show('ready')
  };

  build() {
    Scroll() {
      Column({ space: 8 }) {
        Row({ space: 12 }) {
          Text($r('app.string.signin_preview_hint'))
            .fontSize(14).fontColor($r('sys.color.font_secondary')).layoutWeight(1)
          Select(this.scenarios)
            .id('signin-preview-scenario')
            .selected(this.previewIndex())
            .value(this.scenarios[this.previewIndex()].value)
            .height(44)
            .constraintSize({ maxWidth: '56%' })
            .onSelect((index: number) => {
              if (index >= 0 && index < this.scenarios.length) {
                this.show(this.scenarios[index].step, this.scenarios[index].failed ?? false);
              }
            })
        }
        .width('100%')
        SignInPanel({
          serverInput: $draft,
          authKeyInput: $sampleKey,
          step: this.step,
          server: this.server,
          serverOptions: [{ value: 'Tailscale' }, { value: 'https://headscale.example.org' }],
          serverIndex: this.server === DEFAULT_CONTROL_SERVER_URL ? 0 : 1,
          accounts: [{ value: 'Demo' }],
          accountIndex: this.accountIndex,
          failure: this.failure,
          compact: this.compact,
          sampleKeyOnly: true,
          actions: this.previewActions
        })
      }
      .width('100%').constraintSize({ maxWidth: 480 }).padding(16)
    }
    .width('100%').height('100%').align(Alignment.Top)
  }
}
