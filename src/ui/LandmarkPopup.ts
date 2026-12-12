import { AudioManager } from "../systems/AudioManager";
import { MissionManager } from "../systems/MissionManager";
import { SpeechManager } from "../systems/SpeechManager";
import { createIcon } from "./Icons";

export interface LandmarkData {
  id: string;
  title: string;
  fact: string;
  phrase: string;
  romanized: string;
  english: string;
  x: number;
  z: number;
  langCode?: string;
}

const DISCOVERED_KEY = "bhasha_yatra_landmarks_v1";

export class LandmarkPopup {
  private root: HTMLElement;
  private overlay: HTMLDivElement | null = null;
  private onCloseCb?: () => void;

  constructor(uiRoot: HTMLElement) {
    this.root = uiRoot;
  }

  public isOpen(): boolean {
    return this.overlay !== null;
  }

  public open(
    lm: LandmarkData,
    onProgress: (toast: string) => void,
    onClose: () => void
  ): void {
    this.close();
    this.onCloseCb = onClose;

    const seen = this.getDiscovered();
    const isNew = !seen.includes(lm.id);
    if (isNew) {
      seen.push(lm.id);
      localStorage.setItem(DISCOVERED_KEY, JSON.stringify(seen));
      MissionManager.awardXp(15);
      MissionManager.addVocabWords([
        { word: lm.phrase, romanized: lm.romanized, meaning: lm.english },
      ]);
      AudioManager.playXpChime();
      onProgress(`Landmark Discovered! +15 XP`);
    } else {
      AudioManager.playClick();
    }

    const wrap = document.createElement("div");
    wrap.className = "modal-overlay interactive";

    const card = document.createElement("div");
    card.className = "modal-card";
    card.style.maxWidth = "520px";

    const hdr = document.createElement("div");
    Object.assign(hdr.style, {
      display: "flex",
      alignItems: "center",
      justifyContent: "space-between",
      gap: "10px",
    });

    const titleWrap = document.createElement("div");
    Object.assign(titleWrap.style, { display: "flex", alignItems: "center", gap: "8px" });
    const h2 = document.createElement("h2");
    h2.style.margin = "0";
    h2.style.fontSize = "20px";
    h2.style.color = "#fbbf24";
    h2.textContent = lm.title;
    titleWrap.append(createIcon("map-pin", 20, "#fbbf24"), h2);

    const closeBtn = document.createElement("button");
    closeBtn.className = "btn btn-secondary";
    closeBtn.append(createIcon("x", 15));
    closeBtn.onclick = () => this.close();
    hdr.append(titleWrap, closeBtn);

    const factEl = document.createElement("p");
    factEl.style.margin = "0";
    factEl.style.fontSize = "14px";
    factEl.style.lineHeight = "1.5";
    factEl.style.color = "#cbd5e1";
    factEl.textContent = lm.fact;

    const phraseBox = document.createElement("div");
    phraseBox.className = "speech-bubble";
    phraseBox.innerHTML = `
      <div class="hindi-text">${lm.phrase}</div>
      <div class="romanized-text">${lm.romanized}</div>
      <div class="english-text">${lm.english}</div>
    `;

    const footer = document.createElement("div");
    Object.assign(footer.style, {
      display: "flex",
      alignItems: "center",
      justifyContent: "space-between",
      gap: "10px",
      flexWrap: "wrap",
    });

    const speakBtn = document.createElement("button");
    speakBtn.className = "btn btn-primary";
    speakBtn.append(createIcon("volume", 16), document.createTextNode("Listen & Learn"));
    speakBtn.onclick = () =>
      SpeechManager.speakHindi(lm.phrase, {
        lang: lm.langCode,
        gender: "male",
        romanized: lm.romanized,
      });

    const badge = document.createElement("span");
    badge.className = "hud-pill";
    badge.append(
      createIcon("sparkles", 14, "#34d399"),
      document.createTextNode(isNew ? "New Discovery (+15 XP)" : "Saved in Passport")
    );

    footer.append(speakBtn, badge);
    card.append(hdr, factEl, phraseBox, footer);
    wrap.appendChild(card);
    this.root.appendChild(wrap);
    this.overlay = wrap;

    SpeechManager.speakHindi(lm.phrase, {
      lang: lm.langCode,
      gender: "male",
      romanized: lm.romanized,
    });
  }

  public close(): void {
    if (this.overlay) {
      this.overlay.remove();
      this.overlay = null;
      this.onCloseCb?.();
    }
  }

  private getDiscovered(): string[] {
    try {
      const raw = localStorage.getItem(DISCOVERED_KEY);
      return raw ? (JSON.parse(raw) as string[]) : [];
    } catch {
      return [];
    }
  }
}
