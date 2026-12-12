import { MissionManager } from "../systems/MissionManager";
import { SaveManager } from "../systems/SaveManager";
import { SpeechManager } from "../systems/SpeechManager";
import { createIcon } from "../ui/Icons";

export class PassportScene {
  private root: HTMLElement;
  private el: HTMLDivElement | null = null;
  private activeTab: "passport" | "vocab" | "journal" | "quiz" = "passport";
  private vocabQuery = "";
  private onClose?: () => void;

  constructor(uiRoot: HTMLElement) {
    this.root = uiRoot;
  }

  public open(onClose: () => void): void {
    this.onClose = onClose;
    this.render();
  }

  private render(): void {
    this.el?.remove();
    const save = SaveManager.load();

    const wrap = document.createElement("div");
    wrap.className = "modal-overlay interactive";

    const card = document.createElement("div");
    card.className = "modal-card";

    // Header + Tabs
    const hdr = document.createElement("div");
    Object.assign(hdr.style, { display: "flex", justifyContent: "space-between", alignItems: "center", gap: "8px", flexWrap: "wrap" });

    const titleWrap = document.createElement("div");
    Object.assign(titleWrap.style, { display: "flex", alignItems: "center", gap: "8px" });
    const title = document.createElement("h2");
    title.style.margin = "0";
    title.style.color = "#fbbf24";
    title.textContent = "Language Passport";
    titleWrap.append(createIcon("book-open", 22, "#fbbf24"), title);

    const tabs = document.createElement("div");
    Object.assign(tabs.style, { display: "flex", gap: "6px", flexWrap: "wrap" });

    const makeTab = (id: "passport" | "vocab" | "journal" | "quiz", label: string) => {
      const b = document.createElement("button");
      b.className = this.activeTab === id ? "btn btn-primary" : "btn btn-secondary";
      b.textContent = label;
      b.onclick = () => {
        this.activeTab = id;
        this.render();
      };
      return b;
    };

    const closeBtn = document.createElement("button");
    closeBtn.className = "btn btn-secondary";
    closeBtn.append(createIcon("x", 15));
    closeBtn.onclick = () => this.close();

    tabs.append(
      makeTab("passport", "Missions"),
      makeTab("vocab", `Words (${save.vocabulary.length})`),
      makeTab("journal", "Journal"),
      makeTab("quiz", "Quiz"),
      closeBtn
    );
    hdr.append(titleWrap, tabs);
    card.appendChild(hdr);

    const body = document.createElement("div");
    Object.assign(body.style, { display: "flex", flexDirection: "column", gap: "10px" });

    if (this.activeTab === "passport") {
      const cats = MissionManager.getCategoryCompletion();
      const catRow = document.createElement("div");
      Object.assign(catRow.style, { display: "flex", gap: "8px", flexWrap: "wrap" });
      for (const c of cats) {
        const pill = document.createElement("div");
        pill.className = "hud-pill";
        const pct = Math.round((c.done / Math.max(1, c.total)) * 100);
        pill.textContent = `${c.category}: ${pct}%`;
        catRow.appendChild(pill);
      }
      body.appendChild(catRow);

      const mGrid = document.createElement("div");
      Object.assign(mGrid.style, { display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(230px, 1fr))", gap: "8px" });
      for (const m of MissionManager.getMissions()) {
        const done = save.completedMissions.includes(m.id);
        const item = document.createElement("div");
        item.style.padding = "8px 10px";
        item.style.borderRadius = "10px";
        item.style.background = done ? "rgba(16, 185, 129, 0.18)" : "rgba(30, 41, 59, 0.85)";
        item.style.border = `1px solid ${done ? "#10b981" : "#334155"}`;
        const rowTop = document.createElement("div");
        Object.assign(rowTop.style, { display: "flex", alignItems: "center", gap: "6px", fontWeight: "700", fontSize: "13px" });
        rowTop.append(
          createIcon(done ? "check" : "circle", 14, done ? "#34d399" : "#64748b"),
          document.createTextNode(`${m.number}. ${m.title} (+${m.xp} XP)`)
        );
        const sub = document.createElement("div");
        sub.style.fontSize = "12px";
        sub.style.color = "#cbd5e1";
        sub.style.marginTop = "2px";
        sub.textContent = m.objective;
        item.append(rowTop, sub);
        mGrid.appendChild(item);
      }
      body.appendChild(mGrid);

      const achTitle = document.createElement("div");
      achTitle.style.fontWeight = "700";
      achTitle.style.color = "#fde68a";
      achTitle.textContent = "Achievements";
      body.appendChild(achTitle);

      const aRow = document.createElement("div");
      Object.assign(aRow.style, { display: "flex", gap: "8px", flexWrap: "wrap" });
      for (const a of MissionManager.getAchievements()) {
        const unlocked = save.unlockedAchievements.includes(a.id);
        const badge = document.createElement("div");
        badge.className = "hud-pill";
        badge.style.opacity = unlocked ? "1" : "0.42";
        badge.title = a.description;
        badge.append(
          createIcon(a.icon, 14, unlocked ? "#fbbf24" : "#94a3b8"),
          document.createTextNode(a.title)
        );
        aRow.appendChild(badge);
      }
      body.appendChild(aRow);
    } else if (this.activeTab === "vocab") {
      const search = document.createElement("input");
      search.type = "text";
      search.placeholder = "Search learned Hindi words or meanings...";
      search.value = this.vocabQuery;
      Object.assign(search.style, { padding: "8px 12px", borderRadius: "10px", border: "1px solid #475569", background: "#1e293b", color: "#fff" });
      search.oninput = () => {
        this.vocabQuery = search.value.toLowerCase();
        this.render();
      };
      body.appendChild(search);

      const filtered = save.vocabulary.filter(
        (v) =>
          !this.vocabQuery ||
          v.word.includes(this.vocabQuery) ||
          v.romanized.toLowerCase().includes(this.vocabQuery) ||
          v.meaning.toLowerCase().includes(this.vocabQuery)
      );

      if (filtered.length === 0) {
        const empty = document.createElement("div");
        empty.textContent = "No vocabulary words yet — talk to NPCs on the train or in Jaipur.";
        body.appendChild(empty);
      } else {
        const grid = document.createElement("div");
        Object.assign(grid.style, { display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))", gap: "8px" });
        for (const v of filtered) {
          const fc = document.createElement("button");
          fc.className = "option-btn";
          fc.style.background = "#1e293b";
          fc.style.color = "#f8fafc";
          fc.innerHTML = `<div style="font-size:18px;font-weight:800;color:#fbbf24">${v.word}</div>
            <div style="font-size:13px;color:#5eead4">${v.romanized}</div>
            <div style="font-size:13px;color:#cbd5e1">${v.meaning}</div>`;
          fc.onclick = () => SpeechManager.speakHindi(v.word);
          grid.appendChild(fc);
        }
        body.appendChild(grid);
      }
    } else if (this.activeTab === "journal") {
      if (save.journal.length === 0) {
        const empty = document.createElement("div");
        empty.textContent = "Your Travel Journal is empty. Every phrase you learn is auto-logged here.";
        body.appendChild(empty);
      } else {
        for (const j of save.journal.slice(0, 15)) {
          const row = document.createElement("div");
          row.style.padding = "8px 12px";
          row.style.borderRadius = "10px";
          row.style.background = "#1e293b";
          row.innerHTML = `<div style="font-size:12px;color:#fbbf24">${j.npcName}</div>
            <div style="font-weight:700">${j.hindi} <span style="color:#5eead4;font-weight:500">(${j.romanized})</span></div>
            <div style="font-size:12px;color:#cbd5e1">${j.english}</div>`;
          body.appendChild(row);
        }
      }
    } else if (this.activeTab === "quiz") {
      this.renderQuiz(body);
    }

    card.appendChild(body);
    wrap.appendChild(card);
    this.root.appendChild(wrap);
    this.el = wrap;
  }

  private renderQuiz(container: HTMLDivElement): void {
    const vocab = SaveManager.load().vocabulary;
    if (vocab.length < 3) {
      const info = document.createElement("div");
      info.textContent = "Learn at least 3 Hindi words from NPCs to unlock the Offline Flashcard Quiz.";
      container.appendChild(info);
      return;
    }

    const qItem = vocab[Math.floor(Math.random() * vocab.length)];
    const distractors = vocab.filter((v) => v.word !== qItem.word).slice(0, 2);
    const choices = [qItem, ...distractors].sort(() => Math.random() - 0.5);

    const prompt = document.createElement("div");
    prompt.style.fontSize = "17px";
    prompt.style.fontWeight = "700";
    prompt.innerHTML = `What does <span style="color:#fbbf24">${qItem.word}</span> (${qItem.romanized}) mean?`;

    const status = document.createElement("div");
    status.style.fontWeight = "700";

    const row = document.createElement("div");
    row.className = "options-row";
    for (const c of choices) {
      const b = document.createElement("button");
      b.className = "option-btn";
      b.textContent = c.meaning;
      b.onclick = () => {
        if (c.word === qItem.word) {
          MissionManager.awardXp(10);
          status.style.color = "#34d399";
          status.textContent = "Correct! +10 XP";
        } else {
          status.style.color = "#f87171";
          status.textContent = `Not quite — "${qItem.word}" means "${qItem.meaning}".`;
        }
      };
      row.appendChild(b);
    }

    const nextBtn = document.createElement("button");
    nextBtn.className = "btn btn-primary";
    nextBtn.style.alignSelf = "flex-start";
    nextBtn.textContent = "Next Question";
    nextBtn.onclick = () => this.render();

    container.append(prompt, row, status, nextBtn);
  }

  public close(): void {
    this.el?.remove();
    this.el = null;
    this.onClose?.();
  }
}
