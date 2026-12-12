export class VirtualJoystick {
  private container: HTMLElement;
  private zoneEl: HTMLDivElement;
  private baseEl: HTMLDivElement;
  private knobEl: HTMLDivElement;
  private touchId: number | null = null;
  private originX = 0;
  private originY = 0;
  private maxRadius = 46;
  public vector = { x: 0, y: 0 };

  constructor(parent: HTMLElement) {
    this.container = parent;

    this.zoneEl = document.createElement("div");
    this.zoneEl.className = "interactive";
    Object.assign(this.zoneEl.style, {
      position: "absolute",
      left: "0",
      bottom: "0",
      width: "42%",
      height: "55%",
      zIndex: "20",
      touchAction: "none",
    });

    this.baseEl = document.createElement("div");
    Object.assign(this.baseEl.style, {
      position: "absolute",
      left: "24px",
      bottom: "24px",
      width: "108px",
      height: "108px",
      borderRadius: "50%",
      background: "rgba(15, 23, 42, 0.48)",
      border: "2px solid rgba(254, 243, 199, 0.45)",
      display: "flex",
      alignItems: "center",
      justifyContent: "center",
      pointerEvents: "none",
    });

    this.knobEl = document.createElement("div");
    Object.assign(this.knobEl.style, {
      width: "44px",
      height: "44px",
      borderRadius: "50%",
      background: "rgba(245, 158, 11, 0.9)",
      boxShadow: "0 2px 8px rgba(0,0,0,0.4)",
      transform: "translate(0px, 0px)",
    });

    this.baseEl.appendChild(this.knobEl);
    this.zoneEl.appendChild(this.baseEl);
    this.container.appendChild(this.zoneEl);

    this.bindEvents();
  }

  private bindEvents(): void {
    this.zoneEl.addEventListener("touchstart", (e) => {
      if (this.touchId !== null) return;
      const t = e.changedTouches[0];
      if (!t) return;
      this.touchId = t.identifier;
      const rect = this.zoneEl.getBoundingClientRect();
      const localX = t.clientX - rect.left;
      const localY = t.clientY - rect.top;
      this.originX = t.clientX;
      this.originY = t.clientY;
      this.baseEl.style.left = `${Math.max(8, localX - 54)}px`;
      this.baseEl.style.bottom = `${Math.max(8, rect.height - localY - 54)}px`;
      e.preventDefault();
    });

    window.addEventListener(
      "touchmove",
      (e) => {
        if (this.touchId === null) return;
        for (let i = 0; i < e.changedTouches.length; i++) {
          const t = e.changedTouches[i];
          if (t.identifier === this.touchId) {
            const dx = t.clientX - this.originX;
            const dy = t.clientY - this.originY;
            const dist = Math.hypot(dx, dy);
            const clamped = Math.min(dist, this.maxRadius);
            const angle = Math.atan2(dy, dx);
            const kx = Math.cos(angle) * clamped;
            const ky = Math.sin(angle) * clamped;
            this.knobEl.style.transform = `translate(${kx}px, ${ky}px)`;
            if (dist < 8) {
              this.vector = { x: 0, y: 0 };
            } else {
              const norm = clamped / this.maxRadius;
              this.vector = {
                x: Math.cos(angle) * norm,
                y: Math.sin(angle) * norm,
              };
            }
          }
        }
      },
      { passive: true }
    );

    const endTouch = (e: TouchEvent) => {
      if (this.touchId === null) return;
      for (let i = 0; i < e.changedTouches.length; i++) {
        if (e.changedTouches[i].identifier === this.touchId) {
          this.touchId = null;
          this.vector = { x: 0, y: 0 };
          this.knobEl.style.transform = "translate(0px, 0px)";
        }
      }
    };

    window.addEventListener("touchend", endTouch);
    window.addEventListener("touchcancel", endTouch);
  }

  public setVisible(visible: boolean): void {
    this.zoneEl.style.display = visible ? "block" : "none";
    if (!visible) {
      this.touchId = null;
      this.vector = { x: 0, y: 0 };
      this.knobEl.style.transform = "translate(0px, 0px)";
    }
  }

  public destroy(): void {
    this.zoneEl.remove();
  }
}
