import { window } from '@kit.ArkUI';
import { AtomicFileStore } from './AtomicFileStore';

export type DesktopCloseMode = 'ask' | 'minimize' | 'exit';

export interface DesktopCloseChoice {
  mode: DesktopCloseMode;
  remember: boolean;
}

export class DesktopClosePreferences {
  static load(filesDir: string): DesktopCloseMode {
    const stored: string | undefined = AtomicFileStore.readTextBounded(filesDir + '/desktop-close-action', 32);
    return stored === 'minimize' || stored === 'exit' ? stored : 'ask';
  }

  static save(filesDir: string, mode: DesktopCloseMode): boolean {
    if (!AtomicFileStore.writeAtomic(filesDir + '/desktop-close-action', mode)) return false;
    AppStorage.setOrCreate('desktopCloseMode', mode);
    return true;
  }
}

// The 2-in-1 window can hide without the Ability entering the background.
// Treat either condition as hidden. Focus loss alone must not pause the UI.
export class DesktopWindowController {
  private active: boolean = true;
  private deciding: boolean = false;
  private abilityVisible: boolean = true;
  private windowVisible: boolean = true;
  private uiVisible: boolean = true;

  private readonly main: window.Window;
  private readonly filesDir: string;
  private readonly ask: () => Promise<DesktopCloseChoice>;
  private readonly visibility: (visible: boolean) => void;
  private readonly notify: (message: Resource) => void;

  constructor(main: window.Window, filesDir: string, ask: () => Promise<DesktopCloseChoice>,
    visibility: (visible: boolean) => void, notify: (message: Resource) => void) {
    this.main = main;
    this.filesDir = filesDir;
    this.ask = ask;
    this.visibility = visibility;
    this.notify = notify;
  }

  attach(): void {
    this.main.on('windowEvent', this.onWindowEvent);
    try {
      this.main.on('windowWillClose', this.onClose);
    } catch (_error) {
      // Some window modes do not support interception. Visibility is still useful.
    }
  }

  detach(): void {
    this.active = false;
    try { this.main.off('windowEvent', this.onWindowEvent); } catch (_error) {}
    try { this.main.off('windowWillClose', this.onClose); } catch (_error) {}
  }

  onAbilityVisibility(visible: boolean): void {
    this.abilityVisible = visible;
    this.syncVisibility();
  }

  private readonly onWindowEvent = (event: window.WindowEventType): void => {
    if (event === window.WindowEventType.WINDOW_HIDDEN) this.windowVisible = false;
    else if (event === window.WindowEventType.WINDOW_SHOWN) this.windowVisible = true;
    else return;
    this.syncVisibility();
  };

  private syncVisibility(): void {
    const visible: boolean = this.windowVisible && this.abilityVisible;
    if (!this.active || this.uiVisible === visible) return;
    this.uiVisible = visible;
    this.visibility(visible);
  }

  // windowWillClose resolves true to veto closing, false to let the system close.
  private readonly onClose = async (): Promise<boolean> => {
    if (!this.active) return false;
    if (this.deciding) return true;
    this.deciding = true;
    try {
      const mode: DesktopCloseMode = DesktopClosePreferences.load(this.filesDir);
      const choice: DesktopCloseChoice = mode === 'ask' ? await this.ask() : { mode: mode, remember: false };
      if (!this.active || choice.mode === 'ask') return true;
      if (choice.mode === 'minimize') {
        try {
          await this.main.minimize();
        } catch (_error) {
          if (this.active) {
            if (mode === 'minimize') DesktopClosePreferences.save(this.filesDir, 'ask');
            this.notify($r('app.string.desktop_minimize_failed'));
          }
          return true;
        }
      }
      if (this.active && choice.remember && !DesktopClosePreferences.save(this.filesDir, choice.mode)) {
        this.notify($r('app.string.desktop_preference_failed'));
      }
      return choice.mode !== 'exit';
    } catch (_error) {
      // A failed prompt must not discard the user's running session.
      if (this.active) this.notify($r('app.string.desktop_prompt_failed'));
      return true;
    } finally {
      this.deciding = false;
    }
  };
}
