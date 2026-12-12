import { AudioManager } from "../systems/AudioManager";
import { MissionManager } from "../systems/MissionManager";
import { SaveManager } from "../systems/SaveManager";
import type { ScaleManager } from "../systems/ScaleManager";
import { createIcon } from "./Icons";

export class Hud {
  private root: HTMLElement;
  private barEl: HTMLDivElement;
  private zoneTextEl: HTMLSpanElement;
  private xpTextEl: HTMLSpanElement;
  private xpFillEl: HTMLDivElement;
  private missionTextEl: HTMLSpanElement;
  private toastEl: HTMLDivElement;
  private toastTimer: number | null = null;
  private promptBtn: HTMLButtonElement;
  private onPromptClick?: () => void;

  constructor(
    uiRoot: HTMLElement,
    scaleManager: ScaleManager,
    callbacks: {
      onPassport: () => void;
      onMenu: () => void;
      onInteract: () => void;
    }
  ) {
    this.root = uiRoot;
    this.onPromptClick = callbacks.onInteract;

    this.barEl = document.createElement("div");
    this.barEl.className = "hud-bar";

    const leftGroup = document.createElement("div");
    leftGroup.className = "hud-group";

    const zonePill = document.createElement("div");
    zonePill.className = "hud-pill";
    this.zoneTextEl = document.createElement("span");
    this.zoneTextEl.textContent = "Delhi -> Jaipur";
    zonePill.append(createIcon("map-pin", 14, "#fbbf24"), this.zoneTextEl);

    const xpPill = document.createElement("div");
    xpPill.className = "hud-pill";
    this.xpTextEl = document.createElement("span");
    const track = document.createElement("div");
    track.className = "xp-track";
    this.xpFillEl = document.createElement("div");
    this.xpFillEl.className = "xp-fill";
    track.appendChild(this.xpFillEl);
    xpPill.append(this.xpTextEl, track);

    leftGroup.append(zonePill, xpPill);

    const missionPill = document.createElement("div");
    missionPill.className = "hud-pill";
    missionPill.style.maxWidth = "340px";
    missionPill.style.overflow = "hidden";
    missionPill.style.textOverflow = "ellipsis";
    this.missionTextEl = document.createElement("span");
    missionPill.append(createIcon("sparkles", 14, "#34d399"), this.missionTextEl);

    const rightGroup = document.createElement("div");
    rightGroup.className = "hud-group";

    const passportBtn = document.createElement("button");
    passportBtn.className = "btn interactive";
    passportBtn.append(createIcon("book-open", 15), document.createTextNode("Passport"));
    passportBtn.onclick = () => {
      AudioManager.playClick();
      callbacks.onPassport();
    };

    const fsBtn = document.createElement("button");
    fsBtn.className = "btn btn-secondary interactive";
    fsBtn.title = "Fullscreen Landscape";
    fsBtn.append(createIcon("maximize", 15));
    fsBtn.onclick = () => {
      AudioManager.playClick();
      scaleManager.requestLandscapeFullscreen();
    };

    const menuBtn = document.createElement("button");
    menuBtn.className = "btn btn-secondary interactive";
    menuBtn.title = "Menu";
    menuBtn.append(createIcon("menu", 15));
    menuBtn.onclick = () => {
      AudioManager.playClick();
      callbacks.onMenu();
    };

    rightGroup.append(passportBtn, fsBtn, menuBtn);
    this.barEl.append(leftGroup, missionPill, rightGroup);
    this.root.appendChild(this.barEl);

    this.promptBtn = document.createElement("button");
    this.promptBtn.className = "interact-prompt interactive";
    this.promptBtn.style.display = "none";
    this.promptBtn.onclick = () => this.onPromptClick?.();
    this.root.appendChild(this.promptBtn);

    this.toastEl = document.createElement("div");
    Object.assign(this.toastEl.style, {
      position: "absolute",
      left: "50%",
      top: "58px",
      transform: "translateX(-50%)",
      background: "rgba(15, 118, 110, 0.95)",
      color: "#fef3c7",
      padding: "7px 15px",
      borderRadius: "999px",
      fontWeight: "600",
      fontSize: "13px",
      display: "none",
      zIndex: "40",
      boxShadow: "0 4px 12px rgba(0,0,0,0.35)",
    });
    this.root.appendChild(this.toastEl);

    this.refresh();
  }

  public setZone(zoneName: string): void {
    this.zoneTextEl.textContent = zoneName;
  }

  public setPrompt(text: string): void {
    if (!text) {
      this.promptBtn.style.display = "none";
    } else {
      this.promptBtn.innerHTML = "";
      this.promptBtn.append(createIcon("message-circle", 15, "#fbbf24"), document.createTextNode(text));
      this.promptBtn.style.display = "inline-flex";
    }
  }

  public refresh(): void {
    const save = SaveManager.load();
    const xpInLevel = save.xp % 100;
    this.xpTextEl.textContent = `Lv.${save.level}`;
    this.xpFillEl.style.width = `${xpInLevel}%`;

    const active = MissionManager.getActiveMission();
    if (active) {
      this.missionTextEl.textContent = `${active.number}/10: ${active.title}`;
    } else {
      this.missionTextEl.textContent = "All 10 Missions Complete";
    }
  }

  public showToast(msg: string): void {
    this.toastEl.textContent = msg;
    this.toastEl.style.display = "block";
    if (this.toastTimer !== null) clearTimeout(this.toastTimer);
    this.toastTimer = window.setTimeout(() => {
      this.toastEl.style.display = "none";
    }, 2600);
  }

  public setVisible(visible: boolean): void {
    this.barEl.style.display = visible ? "flex" : "none";
    if (!visible) this.promptBtn.style.display = "none";
  }

  public destroy(): void {
    this.barEl.remove();
    this.promptBtn.remove();
    this.toastEl.remove();
  }
}
