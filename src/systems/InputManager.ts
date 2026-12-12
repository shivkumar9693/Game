import { VirtualJoystick } from "../ui/VirtualJoystick";

export class InputManager {
  private keys = new Set<string>();
  private joystick: VirtualJoystick | null = null;
  private touchInteractBtn: HTMLButtonElement | null = null;
  private isTouchDevice: boolean;
  private interactQueued = false;
  private escapeQueued = false;
  private lookDeltaX = 0;
  private lookTouchId: number | null = null;
  private lookLastX = 0;
  private enabled = true;

  constructor(uiRoot: HTMLElement, stageEl: HTMLElement) {
    this.isTouchDevice = navigator.maxTouchPoints > 0;

    window.addEventListener("keydown", (e) => {
      if (!this.enabled) return;
      const code = e.code;
      this.keys.add(code);
      if ((code === "KeyE" || code === "Space") && !e.repeat) {
        this.interactQueued = true;
      } else if (code === "Escape" && !e.repeat) {
        this.escapeQueued = true;
      }
    });

    window.addEventListener("keyup", (e) => {
      this.keys.delete(e.code);
    });

    if (this.isTouchDevice) {
      this.joystick = new VirtualJoystick(uiRoot);
      this.touchInteractBtn = document.createElement("button");
      this.touchInteractBtn.className = "interact-btn-touch interactive";
      this.touchInteractBtn.textContent = "TALK";
      this.touchInteractBtn.addEventListener("touchstart", (e) => {
        e.preventDefault();
        if (this.enabled) this.interactQueued = true;
      });
      uiRoot.appendChild(this.touchInteractBtn);

      stageEl.addEventListener("touchstart", (e) => {
        if (!this.enabled || this.lookTouchId !== null) return;
        for (let i = 0; i < e.changedTouches.length; i++) {
          const t = e.changedTouches[i];
          if (t.clientX > window.innerWidth * 0.45) {
            this.lookTouchId = t.identifier;
            this.lookLastX = t.clientX;
            break;
          }
        }
      });

      window.addEventListener(
        "touchmove",
        (e) => {
          if (this.lookTouchId === null) return;
          for (let i = 0; i < e.changedTouches.length; i++) {
            const t = e.changedTouches[i];
            if (t.identifier === this.lookTouchId) {
              this.lookDeltaX += t.clientX - this.lookLastX;
              this.lookLastX = t.clientX;
            }
          }
        },
        { passive: true }
      );

      const endLook = (e: TouchEvent) => {
        if (this.lookTouchId === null) return;
        for (let i = 0; i < e.changedTouches.length; i++) {
          if (e.changedTouches[i].identifier === this.lookTouchId) {
            this.lookTouchId = null;
          }
        }
      };
      window.addEventListener("touchend", endLook);
      window.addEventListener("touchcancel", endLook);
    }
  }

  public getMoveVector(): { x: number; y: number } {
    if (!this.enabled) return { x: 0, y: 0 };
    let x = 0;
    let y = 0;
    if (this.keys.has("KeyW") || this.keys.has("ArrowUp")) y -= 1;
    if (this.keys.has("KeyS") || this.keys.has("ArrowDown")) y += 1;
    if (this.keys.has("KeyA") || this.keys.has("ArrowLeft")) x -= 1;
    if (this.keys.has("KeyD") || this.keys.has("ArrowRight")) x += 1;

    if (x === 0 && y === 0 && this.joystick) {
      x = this.joystick.vector.x;
      y = this.joystick.vector.y;
    }

    const len = Math.hypot(x, y);
    if (len > 1) {
      x /= len;
      y /= len;
    }
    return { x, y };
  }

  public consumeInteract(): boolean {
    const val = this.interactQueued;
    this.interactQueued = false;
    return val;
  }

  public consumeEscape(): boolean {
    const val = this.escapeQueued;
    this.escapeQueued = false;
    return val;
  }

  public consumeLookDeltaX(): number {
    const d = this.lookDeltaX;
    this.lookDeltaX = 0;
    return d;
  }

  public setEnabled(active: boolean): void {
    this.enabled = active;
    if (!active) {
      this.keys.clear();
      this.interactQueued = false;
    }
    if (this.joystick) this.joystick.setVisible(active);
    if (this.touchInteractBtn) {
      this.touchInteractBtn.style.display = active ? "flex" : "none";
    }
  }

  public setTouchInteractLabel(label: string, highlight: boolean): void {
    if (!this.touchInteractBtn) return;
    this.touchInteractBtn.textContent = label;
    this.touchInteractBtn.style.background = highlight
      ? "rgba(15, 118, 110, 0.96)"
      : "rgba(234, 88, 12, 0.65)";
  }

  public destroy(): void {
    this.joystick?.destroy();
    this.touchInteractBtn?.remove();
  }
}
