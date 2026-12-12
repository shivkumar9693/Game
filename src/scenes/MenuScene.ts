import citiesJson from "../data/cities.json";
import { AudioManager } from "../systems/AudioManager";
import { MissionManager } from "../systems/MissionManager";
import { NpcMemory } from "../systems/NpcMemory";
import { SaveManager } from "../systems/SaveManager";
import type { ScaleManager } from "../systems/ScaleManager";
import { createIcon } from "../ui/Icons";

export class MenuScene {
  private root: HTMLElement;
  private el: HTMLDivElement | null = null;
  private scaleManager: ScaleManager;
  private onStartGame: (cityId: string) => void;
  private onOpenPassport: () => void;
  private selectedCityId = "jaipur";

  constructor(
    uiRoot: HTMLElement,
    scaleManager: ScaleManager,
    callbacks: { onStartGame: (cityId: string) => void; onOpenPassport: () => void }
  ) {
    this.root = uiRoot;
    this.scaleManager = scaleManager;
    this.onStartGame = callbacks.onStartGame;
    this.onOpenPassport = callbacks.onOpenPassport;
  }

  public show(): void {
    this.hide();
    const save = SaveManager.load();
    const daily = MissionManager.ensureDailyChallenge();

    const wrap = document.createElement("div");
    wrap.className = "modal-overlay interactive";

    const card = document.createElement("div");
    card.className = "modal-card";
    card.style.maxWidth = "560px";
    card.style.textAlign = "center";

    const brand = document.createElement("div");
    Object.assign(brand.style, { display: "flex", alignItems: "center", justifyContent: "center", gap: "10px" });
    const title = document.createElement("h1");
    title.style.margin = "0";
    title.style.fontSize = "30px";
    title.style.color = "#fbbf24";
    title.textContent = "BHASHA YATRA 3D";
    brand.append(createIcon("globe", 28, "#fbbf24"), title);

    const tag = document.createElement("p");
    tag.style.margin = "0";
    tag.style.fontSize = "14px";
    tag.style.color = "#cbd5e1";
    tag.textContent = "Travel the world. Meet people. Speak their language.";

    const stats = document.createElement("div");
    stats.className = "hud-pill";
    stats.style.alignSelf = "center";
    stats.textContent = `Level ${save.level}  •  ${save.xp} XP  •  ${save.completedMissions.length}/10 Missions  •  ${save.vocabulary.length} Words`;

    const dailyBox = document.createElement("div");
    Object.assign(dailyBox.style, {
      display: "flex",
      alignItems: "center",
      justifyContent: "center",
      gap: "8px",
      padding: "9px 14px",
      borderRadius: "10px",
      background: "rgba(15, 118, 110, 0.25)",
      border: "1px solid rgba(45, 212, 191, 0.35)",
      fontSize: "13px",
      color: "#ccfbf1",
    });
    dailyBox.append(
      createIcon(daily.completed ? "check" : "sparkles", 15, "#5eead4"),
      document.createTextNode(
        daily.completed
          ? `Daily Challenge Complete: ${daily.mission.title}`
          : `Daily Challenge (2x XP): ${daily.mission.title}`
      )
    );

    const cities = citiesJson as Array<{
      id: string;
      name: string;
      state: string;
      language: string;
      trainName: string;
    }>;

    const searchInput = document.createElement("input");
    searchInput.type = "text";
    searchInput.placeholder = `Search all ${cities.length} Indian States, cities, or languages...`;
    Object.assign(searchInput.style, {
      padding: "8px 12px",
      borderRadius: "10px",
      border: "1px solid rgba(255,255,255,0.2)",
      background: "rgba(30, 41, 59, 0.88)",
      color: "#f8fafc",
      fontSize: "13px",
      width: "100%",
      boxSizing: "border-box",
    });

    const cityPicker = document.createElement("div");
    Object.assign(cityPicker.style, {
      display: "grid",
      gridTemplateColumns: "repeat(auto-fill, minmax(126px, 1fr))",
      gap: "7px",
      maxHeight: "160px",
      overflowY: "auto",
      paddingRight: "4px",
    });

    const playBtn = document.createElement("button");
    playBtn.className = "btn btn-primary";
    playBtn.style.fontSize = "16px";
    playBtn.style.padding = "12px 24px";

    const updatePlayLabel = () => {
      const sel = cities.find((c) => c.id === this.selectedCityId) ?? cities[0];
      playBtn.innerHTML = "";
      playBtn.append(
        createIcon("train", 18),
        document.createTextNode(`Board ${sel.trainName} (${sel.state})`)
      );
    };

    const renderCityChips = () => {
      const q = searchInput.value.trim().toLowerCase();
      const filtered = q
        ? cities.filter(
            (c) =>
              c.name.toLowerCase().includes(q) ||
              c.state.toLowerCase().includes(q) ||
              c.language.toLowerCase().includes(q)
          )
        : cities;

      cityPicker.innerHTML = "";
      for (const c of filtered) {
        const active = c.id === this.selectedCityId;
        const chip = document.createElement("button");
        chip.className = "btn";
        Object.assign(chip.style, {
          flexDirection: "column",
          gap: "2px",
          padding: "7px 8px",
          fontSize: "12px",
          background: active ? "rgba(234, 88, 12, 0.9)" : "rgba(30, 41, 59, 0.85)",
          border: active ? "1.5px solid #fbbf24" : "1px solid rgba(255,255,255,0.16)",
        });
        chip.innerHTML = `<span style="font-weight:700;font-size:12px">${c.state}</span><span style="font-size:11px;color:#e2e8f0">${c.name}</span><span style="font-size:10px;color:${active ? "#fef3c7" : "#5eead4"}">${c.language}</span>`;
        chip.onclick = () => {
          AudioManager.playClick();
          this.selectedCityId = c.id;
          renderCityChips();
          updatePlayLabel();
        };
        cityPicker.appendChild(chip);
      }
    };
    searchInput.addEventListener("input", renderCityChips);
    renderCityChips();
    updatePlayLabel();

    const btnRow = document.createElement("div");
    Object.assign(btnRow.style, { display: "flex", gap: "10px", justifyContent: "center", flexWrap: "wrap", marginTop: "4px" });

    playBtn.onclick = () => {
      AudioManager.unlock();
      AudioManager.playClick();
      if (navigator.maxTouchPoints > 0) {
        this.scaleManager.requestLandscapeFullscreen();
      }
      this.hide();
      this.onStartGame(this.selectedCityId);
    };

    const passBtn = document.createElement("button");
    passBtn.className = "btn";
    passBtn.style.padding = "12px 18px";
    passBtn.append(createIcon("book-open", 16), document.createTextNode("Passport"));
    passBtn.onclick = () => {
      AudioManager.playClick();
      this.hide();
      this.onOpenPassport();
    };

    const setBtn = document.createElement("button");
    setBtn.className = "btn btn-secondary";
    setBtn.style.padding = "12px 16px";
    setBtn.append(createIcon("settings", 16), document.createTextNode("Settings"));
    setBtn.onclick = () => {
      AudioManager.playClick();
      this.showSettings(card);
    };

    btnRow.append(playBtn, passBtn, setBtn);
    card.append(brand, tag, stats, dailyBox, searchInput, cityPicker, btnRow);

    if (this.scaleManager.isIosSafari() && !localStorage.getItem("ios_a2hs_seen")) {
      const hint = document.createElement("div");
      hint.style.fontSize = "12px";
      hint.style.color = "#fde68a";
      hint.textContent = "iPhone tip: Tap Share -> 'Add to Home Screen' for fullscreen landscape play.";
      localStorage.setItem("ios_a2hs_seen", "1");
      card.appendChild(hint);
    }

    wrap.appendChild(card);
    this.root.appendChild(wrap);
    this.el = wrap;
  }

  private showSettings(card: HTMLDivElement): void {
    const save = SaveManager.load();
    card.innerHTML = "";

    const h2 = document.createElement("h2");
    h2.style.margin = "0";
    h2.style.color = "#fbbf24";
    h2.textContent = "Settings";

    const list = document.createElement("div");
    Object.assign(list.style, { display: "flex", flexDirection: "column", gap: "8px", textAlign: "left" });

    const makeToggle = (label: string, val: boolean, onToggle: (next: boolean) => void) => {
      const b = document.createElement("button");
      b.className = "btn btn-secondary";
      b.textContent = `${label}: ${val ? "ON" : "OFF"}`;
      b.onclick = () => {
        val = !val;
        onToggle(val);
        SaveManager.save();
        b.textContent = `${label}: ${val ? "ON" : "OFF"}`;
      };
      return b;
    };

    const diffBtn = document.createElement("button");
    diffBtn.className = "btn btn-secondary";
    diffBtn.textContent = `Difficulty: ${save.settings.difficulty.toUpperCase()}`;
    diffBtn.onclick = () => {
      const order: Array<"beginner" | "intermediate" | "advanced"> = [
        "beginner",
        "intermediate",
        "advanced",
      ];
      const next = order[(order.indexOf(save.settings.difficulty) + 1) % order.length];
      save.settings.difficulty = next;
      SaveManager.save();
      diffBtn.textContent = `Difficulty: ${next.toUpperCase()}`;
    };

    const fontBtn = document.createElement("button");
    fontBtn.className = "btn btn-secondary";
    fontBtn.textContent = `Dialogue Text Size: ${save.settings.fontSize.toUpperCase()}`;
    fontBtn.onclick = () => {
      save.settings.fontSize = save.settings.fontSize === "normal" ? "large" : "normal";
      SaveManager.save();
      fontBtn.textContent = `Dialogue Text Size: ${save.settings.fontSize.toUpperCase()}`;
    };

    const resetBtn = document.createElement("button");
    resetBtn.className = "btn";
    resetBtn.style.background = "#dc2626";
    resetBtn.textContent = "Reset Progress";
    resetBtn.onclick = () => {
      SaveManager.reset();
      NpcMemory.clearAll();
      this.show();
    };

    const backBtn = document.createElement("button");
    backBtn.className = "btn btn-primary";
    backBtn.textContent = "Back to Menu";
    backBtn.onclick = () => this.show();

    list.append(
      makeToggle("Music & Train Ambience", save.settings.musicEnabled, (v) => (save.settings.musicEnabled = v)),
      makeToggle("Sound Effects", save.settings.sfxEnabled, (v) => (save.settings.sfxEnabled = v)),
      makeToggle("NPC Hindi Voice", save.settings.speechEnabled, (v) => (save.settings.speechEnabled = v)),
      makeToggle("Show Romanization by Default", save.settings.romanizationDefault, (v) => (save.settings.romanizationDefault = v)),
      diffBtn,
      fontBtn,
      resetBtn,
      backBtn
    );

    card.append(h2, list);
  }

  public hide(): void {
    this.el?.remove();
    this.el = null;
  }
}
