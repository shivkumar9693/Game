import phrasesData from "../data/phrases.hi.json";
import { AiClient } from "../systems/AiClient";
import { AudioManager } from "../systems/AudioManager";
import { MissionManager } from "../systems/MissionManager";
import { NpcMemory } from "../systems/NpcMemory";
import { SaveManager } from "../systems/SaveManager";
import { SpeechManager } from "../systems/SpeechManager";
import { createIcon } from "./Icons";

export interface NpcProfile {
  id: string;
  name: string;
  description: string;
  location: string;
  personality: string;
  teaches: string;
  shirtColor: string;
  gender?: "male" | "female";
  voicePitch?: number;
  langCode?: string;
  city?: string;
  language?: string;
  greeting?: { hindi: string; romanized: string; english: string };
  turns?: ScriptedTurn[];
}

interface ScriptedOption {
  hindi: string;
  romanized: string;
  english: string;
  correct: boolean;
  replyHindi?: string;
  replyRomanized?: string;
  replyEnglish?: string;
  correction?: string;
  better?: string;
  newWords?: Array<{ word: string; romanized: string; meaning: string }>;
  missionId?: string;
}

interface ScriptedTurn {
  options: ScriptedOption[];
}

interface ScriptedNpcData {
  greeting: { hindi: string; romanized: string; english: string };
  turns: ScriptedTurn[];
}

export class DialogueBox {
  private root: HTMLElement;
  private overlay: HTMLDivElement | null = null;
  private npc: NpcProfile | null = null;
  private turnIdx = 0;
  private history: Array<{ role: "npc" | "player"; text: string }> = [];
  private currentHindi = "";
  private currentRomanized = "";
  private showRoman = true;
  private onCloseCallback?: (completedMission: boolean) => void;
  private onProgressCallback?: (toastMsg: string) => void;

  constructor(uiRoot: HTMLElement, onProgress?: (toastMsg: string) => void) {
    this.root = uiRoot;
    this.onProgressCallback = onProgress;
  }

  public open(npc: NpcProfile, onClose: (completedMission: boolean) => void): void {
    this.close(false);
    this.npc = npc;
    this.turnIdx = 0;
    this.history = [];
    this.showRoman = SaveManager.load().settings.romanizationDefault;
    this.onCloseCallback = onClose;

    const scripted = this.getScriptedData(npc);
    const mem = NpcMemory.get(npc.id);
    const greet = scripted?.greeting ?? {
      hindi: "नमस्ते! आप कैसे हैं?",
      romanized: "Namaste! Aap kaise hain?",
      english: "Hello! How are you?",
    };

    const greetingPrefix =
      mem.timesMet > 0 ? `${greet.hindi}` : greet.hindi;

    this.currentHindi = greetingPrefix;
    this.currentRomanized = greet.romanized;
    this.history.push({ role: "npc", text: greetingPrefix });
    this.render(greetingPrefix, greet.romanized, greet.english, "", true, []);
    SpeechManager.speakHindi(greetingPrefix, {
      gender: npc.gender,
      pitch: npc.voicePitch,
      lang: npc.langCode,
      romanized: greet.romanized,
    });
  }

  private getScriptedData(npc: NpcProfile): ScriptedNpcData | undefined {
    if (npc.greeting && npc.turns && npc.turns.length > 0) {
      return { greeting: npc.greeting, turns: npc.turns };
    }
    return (phrasesData as Record<string, ScriptedNpcData>)[npc.id];
  }

  private render(
    hindi: string,
    romanized: string,
    english: string,
    correctionMsg: string,
    isOnlineMode: boolean,
    aiSuggested: string[]
  ): void {
    if (!this.npc) return;
    const npc = this.npc;
    const mem = NpcMemory.get(npc.id);
    const save = SaveManager.load();
    const fontScale = save.settings.fontSize === "large" ? 1.15 : 1.0;

    if (!this.overlay) {
      this.overlay = document.createElement("div");
      this.overlay.className = "dialogue-overlay interactive";
      this.root.appendChild(this.overlay);
    }
    this.overlay.innerHTML = "";

    const card = document.createElement("div");
    card.className = "dialogue-card";
    this.overlay.appendChild(card);

    // Header: Portrait + Name + Friendship Hearts + Controls
    const top = document.createElement("div");
    top.className = "dialogue-top";

    const left = document.createElement("div");
    left.className = "npc-portrait-badge";
    const avatar = document.createElement("div");
    avatar.className = "npc-avatar";
    avatar.style.background = npc.shirtColor;
    avatar.textContent = npc.name.slice(0, 1).toUpperCase();

    const info = document.createElement("div");
    const nameEl = document.createElement("div");
    nameEl.style.fontWeight = "700";
    nameEl.style.fontSize = "16px";
    nameEl.innerHTML = `${npc.name} <span style="font-size:12px;color:#94a3b8">(${npc.location})</span>`;

    const heartsRow = document.createElement("div");
    Object.assign(heartsRow.style, { display: "flex", alignItems: "center", gap: "3px", marginTop: "2px" });
    for (let i = 1; i <= 5; i++) {
      heartsRow.appendChild(
        createIcon("heart", 13, i <= mem.friendshipLevel ? "#e11d48" : "#cbd5e1")
      );
    }
    const metSpan = document.createElement("span");
    metSpan.style.fontSize = "12px";
    metSpan.style.color = "#94a3b8";
    metSpan.style.marginLeft = "4px";
    metSpan.textContent = `Met ${mem.timesMet}x`;
    heartsRow.appendChild(metSpan);
    info.append(nameEl, heartsRow);
    left.append(avatar, info);

    const actions = document.createElement("div");
    Object.assign(actions.style, { display: "flex", gap: "6px", flexWrap: "wrap", alignItems: "center" });

    const modeBadge = document.createElement("span");
    modeBadge.textContent = isOnlineMode ? "Smart" : "Offline";
    modeBadge.style.fontSize = "12px";
    modeBadge.style.fontWeight = "700";
    modeBadge.style.color = isOnlineMode ? "#047857" : "#b45309";
    modeBadge.style.padding = "4px 8px";
    modeBadge.style.borderRadius = "99px";
    modeBadge.style.background = isOnlineMode ? "#d1fae5" : "#fef3c7";

    const replayBtn = document.createElement("button");
    replayBtn.className = "btn btn-secondary";
    replayBtn.append(createIcon("volume", 15), document.createTextNode("Replay"));
    replayBtn.onclick = () =>
      SpeechManager.speakHindi(this.currentHindi, {
        gender: this.npc?.gender,
        pitch: this.npc?.voicePitch,
        lang: this.npc?.langCode,
        romanized: this.currentRomanized,
      });

    const muteBtn = document.createElement("button");
    muteBtn.className = "btn btn-secondary";
    muteBtn.append(
      createIcon(save.settings.speechEnabled ? "volume" : "volume-x", 15),
      document.createTextNode(save.settings.speechEnabled ? "ON" : "OFF")
    );
    muteBtn.onclick = () => {
      save.settings.speechEnabled = !save.settings.speechEnabled;
      SaveManager.save();
      if (!save.settings.speechEnabled) SpeechManager.stopSpeaking();
      this.render(hindi, romanized, english, correctionMsg, isOnlineMode, aiSuggested);
    };

    const romanBtn = document.createElement("button");
    romanBtn.className = "btn btn-secondary";
    romanBtn.textContent = this.showRoman ? "Roman: ON" : "Roman: OFF";
    romanBtn.onclick = () => {
      this.showRoman = !this.showRoman;
      this.render(hindi, romanized, english, correctionMsg, isOnlineMode, aiSuggested);
    };

    const closeBtn = document.createElement("button");
    closeBtn.className = "btn btn-primary";
    closeBtn.append(createIcon("x", 15));
    closeBtn.title = "Close [Esc]";
    closeBtn.onclick = () => this.close(false);

    actions.append(modeBadge, replayBtn, muteBtn, romanBtn, closeBtn);
    top.append(left, actions);
    card.appendChild(top);

    // Speech Bubble
    const bubble = document.createElement("div");
    bubble.className = "speech-bubble";

    const hiEl = document.createElement("div");
    hiEl.className = "hindi-text";
    hiEl.style.fontSize = `${Math.round(21 * fontScale)}px`;
    hiEl.textContent = hindi;
    bubble.appendChild(hiEl);

    if (this.showRoman && romanized) {
      const romEl = document.createElement("div");
      romEl.className = "romanized-text";
      romEl.style.fontSize = `${Math.round(15 * fontScale)}px`;
      romEl.textContent = romanized;
      bubble.appendChild(romEl);
    }

    const enEl = document.createElement("div");
    enEl.className = "english-text";
    enEl.style.fontSize = `${Math.round(14 * fontScale)}px`;
    enEl.textContent = english;
    bubble.appendChild(enEl);

    if (correctionMsg) {
      const corr = document.createElement("div");
      corr.style.marginTop = "8px";
      corr.style.padding = "8px 10px";
      corr.style.borderRadius = "8px";
      corr.style.background = "#fee2e2";
      corr.style.color = "#991b1b";
      corr.style.fontSize = "13px";
      corr.style.fontWeight = "600";
      corr.textContent = `Tip: ${correctionMsg}`;
      bubble.appendChild(corr);
    }
    card.appendChild(bubble);

    // Hint Row
    const scripted = this.getScriptedData(npc);
    const turn = scripted?.turns[Math.min(this.turnIdx, (scripted?.turns.length ?? 1) - 1)];

    const hintRow = document.createElement("div");
    Object.assign(hintRow.style, { display: "flex", gap: "8px", alignItems: "center", flexWrap: "wrap" });
    const hintBtn = document.createElement("button");
    hintBtn.className = "btn btn-secondary";
    hintBtn.style.fontSize = "13px";
    hintBtn.append(createIcon("lightbulb", 14, "#fbbf24"), document.createTextNode("Hint"));
    const hintText = document.createElement("span");
    hintText.style.fontSize = "13px";
    hintText.style.color = "#5eead4";
    hintText.style.fontWeight = "600";
    hintBtn.onclick = () => {
      const correctOpt = turn?.options.find((o) => o.correct);
      hintText.textContent = correctOpt
        ? `Try: "${correctOpt.romanized}" (${correctOpt.english})`
        : `Topic: ${npc.teaches}`;
    };
    hintRow.append(hintBtn, hintText);
    card.appendChild(hintRow);

    // Options Row
    const optsRow = document.createElement("div");
    optsRow.className = "options-row";

    if (aiSuggested.length > 0) {
      for (const s of aiSuggested) {
        const b = document.createElement("button");
        b.className = "option-btn";
        b.textContent = s;
        b.onclick = () => this.submitFreeForm(s);
        optsRow.appendChild(b);
      }
    } else if (turn) {
      for (const opt of turn.options) {
        const b = document.createElement("button");
        b.className = "option-btn";
        b.innerHTML = `<div>${opt.hindi}</div><div style="font-size:12px;color:#5eead4">${
          this.showRoman ? opt.romanized : ""
        }</div><div style="font-size:12px;color:#94a3b8">${opt.english}</div>`;
        b.onclick = () => this.handleScriptedChoice(opt);
        optsRow.appendChild(b);
      }
    }
    card.appendChild(optsRow);

    // Free-form text + Mic input
    const inputRow = document.createElement("div");
    Object.assign(inputRow.style, { display: "flex", gap: "8px", alignItems: "center" });

    const textInput = document.createElement("input");
    textInput.type = "text";
    textInput.placeholder = "Type in Hindi or Hinglish (e.g. 'Namaste, ek chai dena')...";
    Object.assign(textInput.style, {
      flex: "1",
      minHeight: "38px",
      padding: "7px 12px",
      borderRadius: "10px",
      border: "1px solid rgba(255, 255, 255, 0.2)",
      background: "rgba(15, 23, 42, 0.85)",
      color: "#f8fafc",
      fontSize: "14px",
    });

    const sendBtn = document.createElement("button");
    sendBtn.className = "btn btn-primary";
    sendBtn.style.minHeight = "42px";
    sendBtn.append(createIcon("send", 15), document.createTextNode("Send"));
    sendBtn.onclick = () => {
      const val = textInput.value.trim();
      if (val) this.submitFreeForm(val);
    };
    textInput.addEventListener("keydown", (e) => {
      if (e.key === "Enter") {
        const val = textInput.value.trim();
        if (val) this.submitFreeForm(val);
      }
    });

    inputRow.append(textInput, sendBtn);

    if (SpeechManager.isRecognitionSupported()) {
      const micBtn = document.createElement("button");
      micBtn.className = "btn";
      micBtn.style.minHeight = "42px";
      micBtn.append(createIcon("mic", 15), document.createTextNode("Speak"));
      let listening = false;
      micBtn.onclick = () => {
        if (listening) {
          SpeechManager.stopListening();
          return;
        }
        listening = true;
        micBtn.textContent = "Listening...";
        micBtn.style.background = "#dc2626";
        SpeechManager.startListening(
          (interim) => {
            textInput.value = interim;
          },
          (finalTxt) => {
            textInput.value = finalTxt;
            if (finalTxt) this.submitFreeForm(finalTxt);
          },
          (err) => {
            this.onProgressCallback?.(err);
          },
          () => {
            listening = false;
            micBtn.innerHTML = "";
            micBtn.append(createIcon("mic", 15), document.createTextNode("Speak"));
            micBtn.style.background = "#0f766e";
          }
        );
      };
      inputRow.appendChild(micBtn);
    }

    card.appendChild(inputRow);
  }

  private handleScriptedChoice(opt: ScriptedOption): void {
    if (!this.npc) return;
    AudioManager.playClick();
    this.history.push({ role: "player", text: opt.hindi });

    if (!opt.correct) {
      const tip = opt.better
        ? `${opt.correction ?? "Try again!"} Better: ${opt.better}`
        : opt.correction ?? "Try again!";
      this.render(this.currentHindi, "", "", tip, true, []);
      return;
    }

    const rHi = opt.replyHindi ?? "बहुत बढ़िया!";
    const rRom = opt.replyRomanized ?? "Bahut badhiya!";
    const rEn = opt.replyEnglish ?? "Very good!";
    this.currentHindi = rHi;
    this.currentRomanized = rRom;
    this.history.push({ role: "npc", text: rHi });

    const words = opt.newWords ?? [];
    MissionManager.addVocabWords(words);
    MissionManager.addJournalEntry(this.npc.name, rHi, rRom, rEn);
    NpcMemory.recordInteraction(
      this.npc.id,
      this.npc.teaches,
      words.map((w) => w.word)
    );

    let toast = "+10 XP";
    if (opt.missionId) {
      const res = MissionManager.completeMission(opt.missionId);
      if (res.newlyCompleted) {
        toast = `Mission Complete: +${res.xpGained} XP`;
      } else {
        MissionManager.awardXp(10);
      }
    } else {
      MissionManager.awardXp(10);
    }
    AudioManager.playXpChime();
    this.onProgressCallback?.(toast);

    this.turnIdx += 1;
    this.render(rHi, rRom, rEn, "", true, []);
    SpeechManager.speakHindi(rHi, {
      gender: this.npc.gender,
      pitch: this.npc.voicePitch,
      lang: this.npc.langCode,
      romanized: rRom,
    });
  }

  private async submitFreeForm(playerText: string): Promise<void> {
    if (!this.npc) return;
    AudioManager.playClick();
    this.history.push({ role: "player", text: playerText });

    const mem = NpcMemory.get(this.npc.id);
    const active = MissionManager.getActiveMission();
    const missionCtx = active && active.npcId === this.npc.id ? active.objective : this.npc.teaches;

    const res = await AiClient.sendNpcChat({
      npcId: this.npc.id,
      playerText,
      difficulty: SaveManager.load().settings.difficulty,
      memory: mem,
      history: this.history,
      missionContext: missionCtx,
      npcMeta: {
        name: this.npc.name,
        description: this.npc.description,
        personality: this.npc.personality,
        city: this.npc.city,
        language: this.npc.language,
      },
    });

    if (!res.ok) {
      const scripted = this.getScriptedData(this.npc);
      const turn = scripted?.turns[Math.min(this.turnIdx, (scripted?.turns.length ?? 1) - 1)];
      const opt = turn?.options.find((o) => o.correct);
      if (opt) {
        this.handleScriptedChoice(opt);
      } else {
        this.render(
          "बहुत अच्छा! अभ्यास करते रहिए।",
          "Bahut accha! Abhyas karte rahiye.",
          "Very good! Keep practicing. (Offline fallback)",
          "",
          false,
          []
        );
      }
      return;
    }

    const d = res.data;
    this.currentHindi = d.npcReply;
    this.currentRomanized = d.romanized;
    this.history.push({ role: "npc", text: d.npcReply });

    MissionManager.addVocabWords(d.newWords);
    MissionManager.addJournalEntry(this.npc.name, d.npcReply, d.romanized, d.english);
    NpcMemory.recordInteraction(
      this.npc.id,
      this.npc.teaches,
      d.newWords.map((w) => w.word)
    );

    let toast = `+${d.xpAward} XP`;
    if (d.missionProgress.objectiveCompleted && active && active.npcId === this.npc.id) {
      const mRes = MissionManager.completeMission(active.id);
      toast = mRes.newlyCompleted ? `Mission Complete: +${mRes.xpGained} XP` : `+${d.xpAward} XP`;
    } else {
      MissionManager.awardXp(d.xpAward);
    }

    AudioManager.playXpChime();
    this.onProgressCallback?.(toast);

    const corrText = d.correction.hasMistake
      ? `${d.correction.explanation}${d.correction.betterSentence ? ` -> ${d.correction.betterSentence}` : ""}`
      : "";

    this.render(d.npcReply, d.romanized, d.english, corrText, true, d.suggestedReplies);
    SpeechManager.speakHindi(d.npcReply, {
      gender: this.npc.gender,
      pitch: this.npc.voicePitch,
      lang: this.npc.langCode,
      romanized: d.romanized,
    });
  }

  public isOpen(): boolean {
    return this.overlay !== null;
  }

  public close(completed = false): void {
    SpeechManager.stopListening();
    SpeechManager.stopSpeaking();
    if (this.overlay) {
      this.overlay.remove();
      this.overlay = null;
      this.onCloseCallback?.(completed);
    }
  }
}
