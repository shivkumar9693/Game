export interface MinimapNpcDot {
  x: number;
  z: number;
  name: string;
}

export class Minimap {
  private wrap: HTMLDivElement;
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D | null;
  private labelEl: HTMLDivElement;

  constructor(uiRoot: HTMLElement) {
    this.wrap = document.createElement("div");
    Object.assign(this.wrap.style, {
      position: "absolute",
      top: "max(58px, calc(var(--safe-top) + 48px))",
      right: "max(12px, var(--safe-right))",
      width: "126px",
      display: "none",
      flexDirection: "column",
      alignItems: "center",
      gap: "4px",
      pointerEvents: "none",
    });

    this.canvas = document.createElement("canvas");
    this.canvas.width = 126;
    this.canvas.height = 126;
    Object.assign(this.canvas.style, {
      borderRadius: "50%",
      border: "2.5px solid rgba(251, 191, 36, 0.85)",
      boxShadow: "0 8px 20px rgba(0,0,0,0.45)",
      background: "rgba(15, 23, 42, 0.88)",
    });
    this.ctx = this.canvas.getContext("2d");

    this.labelEl = document.createElement("div");
    Object.assign(this.labelEl.style, {
      fontSize: "10px",
      fontWeight: "700",
      letterSpacing: "0.06em",
      color: "#fef3c7",
      background: "rgba(15, 23, 42, 0.82)",
      padding: "2px 8px",
      borderRadius: "999px",
      border: "1px solid rgba(255,255,255,0.14)",
    });
    this.labelEl.textContent = "RADAR";

    this.wrap.append(this.canvas, this.labelEl);
    uiRoot.appendChild(this.wrap);
  }

  public setVisible(visible: boolean, cityLabel = "RADAR"): void {
    this.wrap.style.display = visible ? "flex" : "none";
    this.labelEl.textContent = cityLabel.toUpperCase();
  }

  public update(
    playerX: number,
    playerZ: number,
    playerYaw: number,
    npcs: MinimapNpcDot[]
  ): void {
    const ctx = this.ctx;
    if (!ctx || this.wrap.style.display === "none") return;

    const w = this.canvas.width;
    const h = this.canvas.height;
    const cx = w / 2;
    const cy = h / 2;
    const scale = 1.95;

    ctx.clearRect(0, 0, w, h);
    ctx.save();
    ctx.beginPath();
    ctx.arc(cx, cy, cx - 2, 0, Math.PI * 2);
    ctx.clip();

    // City ground
    ctx.fillStyle = "#1e293b";
    ctx.fillRect(0, 0, w, h);

    const toMap = (wx: number, wz: number): [number, number] => [
      cx + (wx - playerX) * scale,
      cy + (wz - playerZ) * scale,
    ];

    // Park (-20, -16, 20x18)
    const [px, pz] = toMap(-30, -25);
    ctx.fillStyle = "rgba(34, 197, 94, 0.35)";
    ctx.fillRect(px, pz, 20 * scale, 18 * scale);

    // Cross roads
    const [rx, rz] = toMap(-4.75, -50);
    ctx.fillStyle = "#475569";
    ctx.fillRect(rx, rz, 9.5 * scale, 100 * scale);
    const [rx2, rz2] = toMap(-50, -4.75);
    ctx.fillRect(rx2, rz2, 100 * scale, 9.5 * scale);

    // Station (+Z), Stall (+X,-Z), Market (+X,+Z)
    const [sx, sz] = toMap(-8, 20.5);
    ctx.fillStyle = "#ea580c";
    ctx.fillRect(sx, sz, 16 * scale, 5 * scale);

    const [cxSt, czSt] = toMap(13.2, -9.0);
    ctx.fillStyle = "#f59e0b";
    ctx.fillRect(cxSt, czSt, 3.6 * scale, 1.8 * scale);

    const [mx, mz] = toMap(17.2, 13);
    ctx.fillStyle = "#ec4899";
    ctx.fillRect(mx, mz, 7.5 * scale, 6 * scale);

    // NPCs
    for (const n of npcs) {
      const [nx, nz] = toMap(n.x, n.z);
      ctx.fillStyle = "#fbbf24";
      ctx.beginPath();
      ctx.arc(nx, nz, 4.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = "#0f172a";
      ctx.lineWidth = 1.2;
      ctx.stroke();
    }

    // Player directional triangle at center
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(-playerYaw);
    ctx.fillStyle = "#2dd4bf";
    ctx.beginPath();
    ctx.moveTo(0, -7);
    ctx.lineTo(5, 5);
    ctx.lineTo(-5, 5);
    ctx.closePath();
    ctx.fill();
    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = 1.3;
    ctx.stroke();
    ctx.restore();

    ctx.restore();

    // North indicator
    ctx.fillStyle = "#fbbf24";
    ctx.font = "bold 9px system-ui, sans-serif";
    ctx.textAlign = "center";
    ctx.fillText("N", cx, 11);
  }
}
