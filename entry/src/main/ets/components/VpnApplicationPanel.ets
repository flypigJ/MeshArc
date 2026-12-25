import { VpnApplicationMode, VpnApplicationPolicy, VpnApplicationStore } from '../services/VpnApplicationPolicy';
import { UiTokens } from './UiTokens';

@Component
export struct VpnApplicationPanel {
  @Prop @Watch('reload') scope: string = '';
  @Prop editable: boolean = false;
  @Prop cardColor: ResourceColor = $r('sys.color.comp_background_primary');
  @Require resolveRoot: () => string;
  @State private mode: VpnApplicationMode = 'default';
  @State private input: string = '';
  @State private changed: boolean = false;
  @State private saved: boolean = false;
  @State private error: ResourceStr = '';
  private loadedRoot: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    this.loadedRoot = '';
    this.mode = 'default';
    this.input = '';
    this.changed = false;
    this.saved = false;
    this.error = '';
    try {
      this.loadedRoot = this.resolveRoot();
      const policy: VpnApplicationPolicy = VpnApplicationStore.load(this.loadedRoot);
      this.mode = policy.mode;
      this.input = policy.bundles.join('\n');
    } catch (_error) {
      this.error = $r('app.string.vpn_apps_damaged');
      this.changed = true;
    }
  }

  private edited(): void {
    this.changed = true;
    this.saved = false;
    this.error = '';
  }

  private save(): void {
    if (!this.editable || !this.changed) return;
    const policy: VpnApplicationPolicy = VpnApplicationStore.fromInput(this.mode, this.input);
    switch (VpnApplicationStore.problem(policy)) {
      case 'empty': this.error = $r('app.string.vpn_apps_missing'); return;
      case 'limit': this.error = $r('app.string.vpn_apps_limit'); return;
      case 'self': this.error = $r('app.string.vpn_apps_self'); return;
      case '': break;
      default: this.error = $r('app.string.vpn_apps_invalid'); return;
    }
    try {
      if (this.loadedRoot && this.resolveRoot() === this.loadedRoot &&
        VpnApplicationStore.save(this.loadedRoot, policy)) {
        this.input = policy.bundles.join('\n');
        this.changed = false;
        this.saved = true;
        this.error = '';
        return;
      }
    } catch (_error) {}
    this.error = $r('app.string.vpn_apps_failed');
  }

  private modeLabel(): Resource {
    if (this.mode === 'only') return $r('app.string.vpn_apps_only');
    if (this.mode === 'exclude') return $r('app.string.vpn_apps_exclude');
    return $r('app.string.vpn_apps_default');
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text($r('app.string.vpn_apps_scope')).fontSize(UiTokens.BODY_SIZE)
          .fontColor($r('sys.color.font_primary')).layoutWeight(1)
        Select([{ value: $r('app.string.vpn_apps_default') }, { value: $r('app.string.vpn_apps_only') },
          { value: $r('app.string.vpn_apps_exclude') }])
          .id('vpn-apps-mode').height(44).enabled(this.editable)
          .accessibilityText($r('app.string.vpn_apps_scope'))
          .selected(this.mode === 'default' ? 0 : (this.mode === 'only' ? 1 : 2))
          .value(this.modeLabel())
          .onSelect((index: number) => {
            const mode: VpnApplicationMode = index === 1 ? 'only' : (index === 2 ? 'exclude' : 'default');
            if (mode !== this.mode) {
              this.mode = mode;
              this.edited();
            }
          })
      }.width('100%')
      Text(this.mode === 'default' ? (this.changed ? $r('app.string.vpn_apps_clear') :
        $r('app.string.vpn_apps_default_detail')) : $r('app.string.vpn_apps_edit_detail'))
        .fontSize(14).fontColor($r('sys.color.font_secondary')).width('100%')
      if (this.mode !== 'default') {
        TextArea({ text: this.input, placeholder: $r('app.string.vpn_apps_hint') })
          .id('vpn-apps-input').enabled(this.editable)
          .accessibilityText($r('app.string.vpn_apps_input'))
          .fontSize(15).width('100%').height(120).maxLength(36 * 1024)
          .onChange((text: string) => {
            if (this.input !== text) {
              this.input = text;
              this.edited();
            }
          })
      }
      if (this.error !== '') {
        Text(this.error).fontSize(14).fontColor($r('sys.color.warning')).width('100%')
      } else if (this.saved) {
        Text($r('app.string.vpn_apps_saved')).fontSize(14)
          .fontColor($r('sys.color.font_secondary')).width('100%')
      }
      if (!this.editable) {
        Text($r('app.string.vpn_apps_locked')).fontSize(14)
          .fontColor($r('sys.color.font_secondary')).width('100%')
      } else if (this.changed) {
        Button($r('app.string.vpn_apps_save'), { buttonStyle: ButtonStyleMode.NORMAL })
          .id('vpn-apps-save').height(48).width('100%').onClick(() => this.save())
      }
    }
    .width('100%').padding(UiTokens.CARD_PADDING)
    .backgroundColor(this.cardColor).borderRadius(UiTokens.CARD_RADIUS)
  }
}
