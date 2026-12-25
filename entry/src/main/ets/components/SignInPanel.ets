import { AccountTextField } from './AccountTextField';
import { LightAppearance } from './LightAppearance';
import { UiTokens } from './UiTokens';
import { SignInFailure, SignInStep } from './SignInPresentation';
import { DEFAULT_CONTROL_SERVER_URL } from '../services/ControlServerConfig';

interface SignInAction {
  id: string;
  label: ResourceStr;
  style: ButtonStyleMode;
  enabled: boolean;
  loading?: boolean;
  activate: () => void;
}

interface SignInNotice {
  id: string;
  message: ResourceStr;
}

export interface SignInActions {
  editServer: () => void;
  clearServerError: () => void;
  saveServer: () => void;
  pickServer: (index: number) => void;
  pickAccount: (index: number) => void;
  addAccount: () => void;
  openBrowser: () => void;
  stopWaiting: () => void;
  toggleKey: () => void;
  clearKeyError: () => void;
  submitKey: () => void;
  retry: () => void;
}

@Component
export struct SignInPanel {
  @Link serverInput: string;
  @Link authKeyInput: string;
  @Prop step: SignInStep = 'confirm';
  @Prop server: string = DEFAULT_CONTROL_SERVER_URL;
  @Prop serverOptions: SelectOption[] = [];
  @Prop serverIndex: number = 0;
  @Prop accounts: SelectOption[] = [];
  @Prop accountIndex: number = 0;
  @Prop canSwitch: boolean = true;
  @Prop loginBusy: boolean = false;
  @Prop loginPrompt: ResourceStr = '';
  @Prop failure: SignInFailure = 'none';
  @Prop serverError: ResourceStr = '';
  @Prop keyNotice: ResourceStr = '';
  @Prop accountFailed: boolean = false;
  @Prop compact: boolean = false;
  @State private actionAreaWidth: number = 0;
  @Prop sampleKeyOnly: boolean = false;
  @Prop glowLevel: number = 0;
  @Prop solidBackground: boolean = false;
  @Require actions: SignInActions;

  private title(): ResourceStr {
    switch (this.step) {
      case 'confirm': return $r('app.string.signin_setup_title');
      case 'edit': return $r('app.string.signin_server_title');
      case 'checking': return $r('app.string.signin_check_title');
      case 'switching': return $r('app.string.control_server_switching');
      case 'retry': return $r('app.string.signin_retry_title');
      case 'browser': return $r('app.string.signin_wait_title');
      case 'approval': return $r('app.string.signin_approval_title');
      case 'key': return $r('app.string.signin_key_title');
      default: return $r('app.string.signin_ready_title');
    }
  }

  private explanation(): ResourceStr {
    switch (this.step) {
      case 'confirm': return $r('app.string.signin_setup_hint');
      case 'edit': return $r('app.string.signin_server_hint');
      case 'retry': return $r('app.string.signin_retry_hint');
      case 'browser': return $r('app.string.signin_wait_hint');
      case 'approval': return $r('app.string.auth_key_needs_approval');
      case 'key': return $r('app.string.signin_key_hint');
      case 'ready':
      case 'opening': return $r('app.string.signin_ready_hint');
      default: return '';
    }
  }

  private loginError(): Resource {
    if (this.failure === 'browser') return $r('app.string.signin_browser_error');
    if (this.failure === 'timeout') return $r('app.string.signin_timeout_error');
    return $r('app.string.signin_login_error');
  }

  @Builder
  private Heading() {
    Column({ space: 8 }) {
      if (this.step === 'checking' || this.step === 'switching') {
        LoadingProgress()
          .width(40).height(40)
          .color($r('sys.color.icon_emphasize'))
          .margin({ bottom: 8 })
      } else if (!this.compact && this.step !== 'edit' && this.step !== 'key') {
        Image($r('app.media.app_icon'))
          .width(80).height(80).objectFit(ImageFit.Contain)
          .borderRadius(21).clip(true)
          .margin({ bottom: 12 })
          .accessibilityLevel('no')
      }
      Text(this.title())
        .fontSize(this.compact ? 20 : 24)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.Center)
        .width('100%')
        .id('sign-in-title')
      if (this.explanation() !== '') {
        Text(this.explanation())
          .fontSize(14).fontColor($r('sys.color.font_secondary'))
          .textAlign(TextAlign.Center)
          .width('100%')
      }
    }
    .width('100%')
  }

  // ArkUI tracks builder inputs by reference only for a single object literal.
  // In particular, the submit button has to follow each edit to the key draft.
  @Builder
  private Action($$: SignInAction) {
    Button({ type: ButtonType.Capsule, buttonStyle: $$.style, controlSize: ControlSize.NORMAL }) {
      Row({ space: 8 }) {
        if ($$.loading) {
          LoadingProgress().width(20).height(20).color($r('sys.color.font_on_primary'))
        }
        Text($$.label)
          .fontSize(16).fontWeight(FontWeight.Medium)
          .fontColor($$.style === ButtonStyleMode.EMPHASIZED ? $r('sys.color.font_on_primary') :
            ($$.style === ButtonStyleMode.NORMAL ? $r('sys.color.font_primary') : $r('sys.color.font_emphasize')))
          .textAlign(TextAlign.Center).padding({ top: 10, bottom: 10 })
          .flexShrink(1)
      }
      .justifyContent(FlexAlign.Center)
      .width('100%')
    }
    .id($$.id)
    .constraintSize({ minHeight: 48 })
    .width(this.sideBySide() ? 'calc(50% - 6vp)' : '100%')
    .enabled($$.enabled)
    .onClick(() => $$.activate())
  }

  private sideBySide(): boolean {
    // Two 194 vp buttons and the 12 vp gap must fit inside the optional card.
    const usable: number = this.actionAreaWidth - (this.solidBackground ? 32 : 0);
    if (!this.compact || usable < 400) return false;
    if (this.step === 'edit') return this.serverInput === DEFAULT_CONTROL_SERVER_URL;
    return this.step === 'key' || this.step === 'ready' || this.step === 'opening';
  }

  @Builder
  private ActionPair() {
    if (this.sideBySide()) {
      Row({ space: 12 }) {
        this.PairContent()
      }
      .reverse(true)
      .width('100%')
    } else {
      this.PairContent()
    }
  }

  @Builder
  private PairContent() {
    if (this.step === 'edit') {
      this.Action({ id: 'control-server-save', label: $r('app.string.control_server_save'),
        style: ButtonStyleMode.EMPHASIZED, enabled: this.canSwitch && this.serverInput.trim().length > 0,
        activate: () => this.actions.saveServer() })
      this.Action({ id: 'control-server-cancel', label: $r('app.string.cancel_action'),
        style: ButtonStyleMode.TEXTUAL, enabled: this.canSwitch, activate: () => this.actions.editServer() })
    } else if (this.step === 'key') {
      this.Action({ id: 'auth-key-submit', style: ButtonStyleMode.EMPHASIZED,
        label: this.loginBusy ? $r('app.string.auth_key_loading') : $r('app.string.auth_key_submit'),
        enabled: !this.loginBusy && this.authKeyInput.trim().length > 0, loading: this.loginBusy,
        activate: () => this.actions.submitKey() })
      this.Action({ id: 'auth-key-cancel', label: $r('app.string.cancel_action'),
        style: ButtonStyleMode.TEXTUAL, enabled: !this.loginBusy, activate: () => this.actions.toggleKey() })
    } else {
      this.Action({ id: 'account-login', style: ButtonStyleMode.EMPHASIZED,
        label: this.loginBusy ? this.loginPrompt : (this.failure === 'none' ?
          $r('app.string.signin_open_browser') : $r('app.string.signin_retry_login')),
        enabled: !this.loginBusy, loading: this.loginBusy, activate: () => this.actions.openBrowser() })
      this.Action({ id: 'account-auth-key-login', label: $r('app.string.auth_key_login_action'),
        style: ButtonStyleMode.NORMAL, enabled: !this.loginBusy, activate: () => this.actions.toggleKey() })
    }
  }

  @Builder
  private Notice($$: SignInNotice) {
    Text($$.message)
      .id($$.id)
      .fontSize(14).fontColor($r('app.color.status_error'))
      .width('100%')
  }

  @Builder
  private ServerRow() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        SymbolGlyph($r('sys.symbol.link'))
          .fontSize(22).fontColor([$r('sys.color.icon_primary')])
        Column({ space: 3 }) {
          Text(this.server === DEFAULT_CONTROL_SERVER_URL ? 'Tailscale' : $r('app.string.signin_server_custom'))
            .fontSize(16).fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(this.server)
            .fontSize(13).fontColor($r('sys.color.font_secondary'))
            .wordBreak(WordBreak.BREAK_ALL)
            .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        if (this.canSwitch) {
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16).fontColor([$r('sys.color.icon_secondary')])
        }
      }
      .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
    }
    .id('control-server-manage')
    .width('100%')
    .padding(0)
    .borderRadius(0)
    .backgroundColor(Color.Transparent)
    .accessibilityDescription($r('app.string.signin_change_server'))
    .enabled(this.canSwitch)
    .onClick(() => this.actions.editServer())
  }

  @Builder
  private ServerEditor() {
    Column({ space: 12 }) {
      if (this.serverOptions.length > 1) {
        Select(this.serverOptions)
          .id('control-server-presets')
          .accessibilityText($r('app.string.signin_server_title'))
          .selected(this.serverIndex)
          .value(this.server === DEFAULT_CONTROL_SERVER_URL ? 'Tailscale' : this.server)
          .width('100%').height(48)
          .enabled(this.canSwitch)
          .systemMaterial(LightAppearance.control(this.glowLevel))
          .menuSystemMaterial(LightAppearance.menu(this.glowLevel))
          .onSelect((index: number) => this.actions.pickServer(index))
      }
      AccountTextField({
        value: $serverInput,
        fieldId: 'control-server-input',
        inputFontSize: 16,
        placeholder: DEFAULT_CONTROL_SERVER_URL,
        inputEnabled: this.canSwitch,
        onEdited: (): void => this.actions.clearServerError()
      })
      if (this.serverError !== '') {
        this.Notice({ id: 'control-server-error', message: this.serverError })
      }
      if (this.serverInput !== DEFAULT_CONTROL_SERVER_URL) {
        this.Action({ id: 'control-server-default', label: $r('app.string.signin_server_default'),
          style: ButtonStyleMode.TEXTUAL, enabled: this.canSwitch, activate: () => {
            this.serverInput = DEFAULT_CONTROL_SERVER_URL;
            this.actions.clearServerError();
          } })
      }
      this.ActionPair()
    }
    .width('100%')
  }

  private accountChoices(): SelectOption[] {
    const options: SelectOption[] = this.accounts.slice();
    if (options.length < 16) {
      options.push({ value: $r('app.string.account_profile_add') });
    }
    return options;
  }

  @Builder
  private AccountOptions() {
    Row({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.person'))
        .fontSize(22).fontColor([$r('sys.color.icon_primary')])
      Text($r('app.string.account_title'))
        .fontSize(16)
        .fontColor($r('sys.color.font_primary'))
      Blank().layoutWeight(1)
      Select(this.accountChoices())
        .id('account-profile-select')
        .selected(this.accountIndex)
        .accessibilityText($r('app.string.account_title'))
        .value(this.accounts[this.accountIndex]?.value ?? $r('app.string.account_profile_add'))
        .font({ size: 14 }).fontColor($r('sys.color.font_secondary'))
        .enabled(this.canSwitch)
        .height(48)
        .constraintSize({ maxWidth: '62%' })
        .menuSystemMaterial(LightAppearance.menu(this.glowLevel))
        .onSelect((index: number) => {
          if (index === this.accounts.length && index < 16) this.actions.addAccount();
          else if (index >= 0 && index < this.accounts.length) this.actions.pickAccount(index);
        })
    }
    .width('100%').constraintSize({ minHeight: 56 })
    .padding({ left: 16, right: 8, top: 4, bottom: 4 })
  }

  @Builder
  private ServerAndAccount() {
    Column() {
      this.ServerRow()
      if (this.step !== 'confirm') {
        Divider().color($r('sys.color.comp_divider')).margin({ left: 50, right: 16 })
        this.AccountOptions()
      }
    }
    .width('100%')
    .backgroundColor(this.solidBackground ? $r('sys.color.comp_background_secondary') :
      $r('sys.color.comp_background_primary'))
    .borderRadius(UiTokens.CARD_RADIUS).clip(true)
    if (this.accountFailed) {
      this.Notice({ id: 'account-profile-failed', message: $r('app.string.account_profile_failed') })
    }
  }

  @Builder
  private AuthKeyLoginForm() {
    Column({ space: 12 }) {
      Text(this.server)
        .fontSize(14).fontColor($r('sys.color.font_primary'))
        .wordBreak(WordBreak.BREAK_ALL).width('100%')
      AccountTextField({
        value: $authKeyInput,
        fieldId: 'auth-key-input',
        inputFontSize: 16,
        placeholder: $r('app.string.auth_key_placeholder'),
        password: true,
        inputEnabled: !this.loginBusy && !this.sampleKeyOnly,
        onEdited: (): void => this.actions.clearKeyError()
      })
      if (this.keyNotice !== '') {
        this.Notice({ id: 'auth-key-login-status', message: this.keyNotice })
      }
      Text($r('app.string.auth_key_privacy'))
        .fontSize(13).fontColor($r('sys.color.font_secondary')).width('100%')
      this.ActionPair()
    }
    .width('100%')
  }

  @Builder
  private LoginActions() {
    Column({ space: 12 }) {
      if (this.failure !== 'none') {
        this.Notice({ id: 'login-handoff-status', message: this.loginError() })
      }
      this.ActionPair()
    }
    .width('100%')
  }

  build() {
    Column({ space: this.compact ? 16 : 24 }) {
      this.Heading()
      if (this.step === 'edit') {
        this.ServerEditor()
      } else if (this.step === 'key') {
        this.AuthKeyLoginForm()
      } else if (this.step === 'browser') {
        this.Action({ id: 'account-profile-stop-login', label: $r('app.string.account_profile_stop_login'),
          style: ButtonStyleMode.NORMAL, enabled: true, activate: () => this.actions.stopWaiting() })
      } else if (this.step === 'ready' || this.step === 'opening' || this.step === 'confirm' || this.step === 'retry') {
        this.ServerAndAccount()
        if (this.step === 'confirm') {
          if (this.serverError !== '') {
            this.Notice({ id: 'control-server-error', message: this.serverError })
          }
          this.Action({ id: 'control-server-save', label: $r('app.string.signin_server_confirm'),
            style: ButtonStyleMode.EMPHASIZED, enabled: this.canSwitch, activate: () => this.actions.saveServer() })
        } else if (this.step === 'retry') {
          this.Action({ id: 'account-backend-retry', label: $r('app.string.backend_start_retry'),
            style: ButtonStyleMode.EMPHASIZED, enabled: !this.loginBusy, activate: () => this.actions.retry() })
        } else {
          this.LoginActions()
        }
      }
    }
    .width('100%')
    .constraintSize({ maxWidth: 448 })
    .padding({ top: this.compact ? 16 : 32, bottom: 16,
      left: this.solidBackground ? 16 : 0, right: this.solidBackground ? 16 : 0 })
    .borderRadius(UiTokens.CARD_RADIUS)
    .backgroundColor(this.solidBackground ? $r('sys.color.comp_background_primary') : Color.Transparent)
    .id('sign-in-panel')
    .onAreaChange((_old: Area, area: Area) => {
      this.actionAreaWidth = Number(area.width);
    })
  }
}
