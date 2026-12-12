export class ScaleManager {
  private rotateOverlay: HTMLElement | null;
  private isPausedByPortrait = false;
  private onPauseChange?: (paused: boolean) => void;

  constructor(onPauseChange?: (paused: boolean) => void) {
    this.rotateOverlay = document.getElementById("rotate-overlay");
    this.onPauseChange = onPauseChange;
    window.addEventListener("resize", () => this.checkOrientation());
    window.addEventListener("orientationchange", () => this.checkOrientation());
    this.checkOrientation();
  }

  public isPortrait(): boolean {
    const isTouch = navigator.maxTouchPoints > 0;
    return isTouch && window.innerHeight > window.innerWidth;
  }

  public checkOrientation(): void {
    const portrait = this.isPortrait();
    if (this.rotateOverlay) {
      this.rotateOverlay.classList.toggle("active", portrait);
    }
    if (portrait !== this.isPausedByPortrait) {
      this.isPausedByPortrait = portrait;
      this.onPauseChange?.(portrait);
    }
  }

  public async requestLandscapeFullscreen(): Promise<void> {
    const docEl = document.documentElement as HTMLElement & {
      webkitRequestFullscreen?: () => Promise<void>;
    };
    try {
      if (docEl.requestFullscreen) {
        await docEl.requestFullscreen();
      } else if (docEl.webkitRequestFullscreen) {
        await docEl.webkitRequestFullscreen();
      }
    } catch {
      // Ignore if browser blocks fullscreen (e.g. iOS Safari)
    }

    try {
      const orientation = screen.orientation as ScreenOrientation & {
        lock?: (o: string) => Promise<void>;
      };
      if (orientation?.lock) {
        await orientation.lock("landscape");
      }
    } catch {
      // Only works on Android Chrome after fullscreen
    }
  }

  public isIosSafari(): boolean {
    const ua = navigator.userAgent;
    const isIos = /iPad|iPhone|iPod/.test(ua);
    const isStandalone = window.matchMedia("(display-mode: standalone)").matches;
    return isIos && !isStandalone;
  }
}
