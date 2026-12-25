import { common } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { DesktopCloseMode, DesktopClosePreferences } from '../services/DesktopWindowController';
import { ExperimentalBackgroundMode, ExperimentalBackgroundService } from '../services/ExperimentalBackgroundService';
import { LightAppearance } from './LightAppearance';
import { ResponsiveLayout } from './ResponsiveLayout';
import { UiTokens } from './UiTokens';

interface BackgroundModeRowData {
  mode: ExperimentalBackgroundMode;
  title: Resource;
  detail: ResourceStr;
  icon: Resource;
  isOn: boolean;
  busy: boolean;
  glowLevel: number;
}

@Component
export struct BackgroundRunningSettings {
  contentScroller: Scroller = new Scroller();
  @Prop contentMargin: number = 16;
  @Prop bottomInset: number = 120;
  @Prop glowLevel: number = 3;
  @Prop canvasBackground: ResourceColor = $r('sys.color.background_secondary');
  @Prop groupBackground: ResourceColor = $r('sys.color.comp_background_primary');
  @StorageLink('desktopCloseMode') closeMode: DesktopCloseMode = 'ask';
  @State pipEnabled: boolean = false;
  @State audioEnabled: boolean = false;
  @State downloadEnabled: boolean = false;
  @State busy: boolean = false;
  @State errorCode: number = 0;
  private service: ExperimentalBackgroundService = ExperimentalBackgroundService.instance();
  private changed: () => void = () => this.refresh();

  aboutToAppear(): void {
    if (deviceInfo.deviceType === '2in1') {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.closeMode = DesktopClosePreferences.load(context.filesDir);
    }
    this.service.subscribe(this.changed);
    this.refresh();
  }

  aboutToDisappear(): void { this.service.unsubscribe(this.changed); }

  private modeEnabled(mode: ExperimentalBackgroundMode): boolean {
    if (mode === 'pip') return this.pipEnabled;
    if (mode === 'audio') return this.audioEnabled;
    return this.downloadEnabled;
  }

  private setModeEnabled(mode: ExperimentalBackgroundMode, value: boolean): void {
    if (mode === 'pip') this.pipEnabled = value;
    else if (mode === 'audio') this.audioEnabled = value;
    else this.downloadEnabled = value;
  }

  private onToggleChange(mode: ExperimentalBackgroundMode, value: boolean): void {
    if (this.busy || value === this.modeEnabled(mode) || value === this.service.isActive(mode)) return;
    void this.change(mode, value);
  }

  private refresh(): void {
    this.pipEnabled = this.service.isActive('pip');
    this.audioEnabled = this.service.isActive('audio');
    this.downloadEnabled = this.service.isActive('download');
    this.errorCode = this.service.lastError();
  }

  private async change(mode: ExperimentalBackgroundMode, enabled: boolean): Promise<void> {
    if (this.busy || enabled === this.service.isActive(mode)) {
      this.refresh();
      return;
    }
    this.setModeEnabled(mode, enabled);
    this.busy = true;
    try {
      await this.service.setEnabled(mode, enabled, this.getUIContext());
    } finally {
      this.refresh();
      this.busy = false;
    }
  }

  @Builder
  private BuiltInProtectionCard() {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(UiTokens.ICON_LIST_LEADING)
          .fontColor([$r('app.color.emphasize')])
      }
      .width(UiTokens.ICON_LIST_CONTAINER)
      .height(UiTokens.ICON_LIST_CONTAINER)
      .borderRadius(UiTokens.ICON_LIST_CONTAINER_RADIUS)
      .backgroundColor($r('sys.color.comp_background_tertiary'))

      Column({ space: 4 }) {
        Text($r('app.string.background_running_builtin_title'))
          .fontSize(UiTokens.BODY_SIZE)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Text($r('app.string.background_running_builtin_body'))
          .fontSize(UiTokens.CAPTION_SIZE)
          .lineHeight(18)
          .fontColor($r('sys.color.font_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .alignItems(VerticalAlign.Center)
    .width('100%')
    .padding(UiTokens.CARD_PADDING)
    .backgroundColor(this.groupBackground)
    .borderRadius(UiTokens.CARD_RADIUS)
  }

  @Builder
  private SectionHeader(title: Resource) {
    Text(title)
      .fontSize(UiTokens.SECTION_TITLE_SIZE)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_primary'))
      .width('100%')
      .padding({ top: 4, bottom: 2 })
  }

  @Builder
  private ModeRow($$: BackgroundModeRowData) {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph($$.icon)
          .fontSize(UiTokens.ICON_LIST_LEADING)
          .fontColor([$r('app.color.emphasize')])
      }
      .width(UiTokens.ICON_LIST_CONTAINER)
      .height(UiTokens.ICON_LIST_CONTAINER)
      .borderRadius(UiTokens.ICON_LIST_CONTAINER_RADIUS)
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      Column({ space: 4 }) {
        Text($$.title)
          .fontSize(UiTokens.BODY_SIZE)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Text($$.detail)
          .fontSize(UiTokens.CAPTION_SIZE)
          .lineHeight(18)
          .fontColor($r('sys.color.font_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: $$.isOn })
        .enabled(!$$.busy)
        .selectedColor($r('app.color.emphasize'))
        .systemMaterial(LightAppearance.control($$.glowLevel))
        .accessibilityText($$.title)
        .id('background-running-' + $$.mode)
        .onChange((value: boolean) => { this.onToggleChange($$.mode, value); })
    }
    .width('100%')
    .constraintSize({ minHeight: 72 })
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
  }

  private closeModeLabel(): Resource {
    if (this.closeMode === 'minimize') return $r('app.string.desktop_minimize');
    if (this.closeMode === 'exit') return $r('app.string.desktop_exit');
    return $r('app.string.desktop_close_ask');
  }

  @Builder
  private DesktopCloseSettings() {
    Row({ space: 12 }) {
      Text($r('app.string.desktop_close_setting'))
        .fontSize(UiTokens.BODY_SIZE).fontColor($r('sys.color.font_primary')).layoutWeight(1)
      Select([{ value: $r('app.string.desktop_close_ask') }, { value: $r('app.string.desktop_minimize') },
        { value: $r('app.string.desktop_exit') }])
        .id('desktop-close-mode').height(44)
        .selected(this.closeMode === 'ask' ? 0 : (this.closeMode === 'minimize' ? 1 : 2))
        .value(this.closeModeLabel())
        .accessibilityText($r('app.string.desktop_close_setting'))
        .onSelect((index: number) => {
          const mode: DesktopCloseMode = index === 1 ? 'minimize' : (index === 2 ? 'exit' : 'ask');
          const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
          if (!DesktopClosePreferences.save(context.filesDir, mode)) {
            this.getUIContext().getPromptAction().showToast({ message: $r('app.string.desktop_preference_failed') });
          }
        })
    }
    .width('100%').padding({ left: 16, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.groupBackground)
    .borderRadius(UiTokens.CARD_RADIUS)
  }

  build() {
    Scroll(this.contentScroller) {
      Column({ space: UiTokens.GROUP_GAP }) {
        this.BuiltInProtectionCard()
        if (deviceInfo.deviceType === '2in1') {
          this.DesktopCloseSettings()
        }

        this.SectionHeader($r('app.string.background_running_experiments_header'))

        Column() {
          this.ModeRow({
            mode: 'pip',
            title: $r('app.string.background_running_pip'),
            detail: $r('app.string.background_running_pip_detail'),
            icon: $r('sys.symbol.play_circle'),
            isOn: this.pipEnabled,
            busy: this.busy,
            glowLevel: this.glowLevel
          })
          Divider().color($r('sys.color.comp_divider')).margin({ left: 66, right: 16 })
          this.ModeRow({
            mode: 'audio',
            title: $r('app.string.background_running_audio'),
            detail: $r('app.string.background_running_audio_detail'),
            icon: $r('sys.symbol.speaker_wave_2'),
            isOn: this.audioEnabled,
            busy: this.busy,
            glowLevel: this.glowLevel
          })
          Divider().color($r('sys.color.comp_divider')).margin({ left: 66, right: 16 })
          this.ModeRow({
            mode: 'download',
            title: $r('app.string.background_running_download'),
            detail: $r('app.string.background_running_download_detail'),
            icon: $r('sys.symbol.arrow_down_circle'),
            isOn: this.downloadEnabled,
            busy: this.busy,
            glowLevel: this.glowLevel
          })
        }
        .width('100%')
        .backgroundColor(this.groupBackground)
        .borderRadius(UiTokens.CARD_RADIUS)

        if (this.errorCode !== 0) {
          Column() {
            Text($r('app.string.background_running_error', this.errorCode.toString()))
              .fontSize(UiTokens.CAPTION_SIZE)
              .lineHeight(19)
              .fontColor($r('sys.color.warning'))
              .width('100%')
          }
          .width('100%')
          .padding(12)
          .backgroundColor(this.groupBackground)
          .borderRadius(UiTokens.INSET_RADIUS)
          .id('background-running-error-banner')
        }

        Text($r('app.string.background_running_tips'))
          .fontSize(UiTokens.CAPTION_SIZE)
          .lineHeight(18)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .padding({ left: 4, right: 4 })
      }
      .width('100%')
      .constraintSize({ maxWidth: ResponsiveLayout.SETTINGS_CONTENT_MAX_WIDTH })
      .padding({ left: this.contentMargin, right: this.contentMargin, top: 8, bottom: this.bottomInset })
      .justifyContent(FlexAlign.Start)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.canvasBackground)
    .edgeEffect(EdgeEffect.Spring)
    .scrollBar(BarState.Auto)
    .align(Alignment.Top)
    .id('background-running-settings')
  }
}
