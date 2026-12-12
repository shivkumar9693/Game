import achievementsData from "../data/achievements.json";
import missionsData from "../data/missions.json";
import { NpcMemory } from "./NpcMemory";
import { SaveManager } from "./SaveManager";

export interface MissionDef {
  id: string;
  number: number;
  title: string;
  objective: string;
  npcId: string;
  xp: number;
  category: string;
}

export interface AchievementDef {
  id: string;
  title: string;
  description: string;
  icon: string;
}

export class MissionManager {
  public static getMissions(): MissionDef[] {
    return missionsData as MissionDef[];
  }

  public static getAchievements(): AchievementDef[] {
    return achievementsData as AchievementDef[];
  }

  public static getTodayKey(): string {
    const d = new Date();
    return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
  }

  public static ensureDailyChallenge(): { mission: MissionDef; completed: boolean } {
    const save = SaveManager.load();
    const today = this.getTodayKey();
    const pool = this.getMissions().filter((m) => m.id !== "complete_journey");
    if (save.dailyChallenge.dateKey !== today) {
      const idx = (new Date().getDate() + new Date().getMonth()) % pool.length;
      save.dailyChallenge = {
        dateKey: today,
        missionId: pool[idx].id,
        completed: false,
      };
      SaveManager.save();
    }
    const mission = pool.find((m) => m.id === save.dailyChallenge.missionId) ?? pool[0];
    return { mission, completed: save.dailyChallenge.completed };
  }

  public static getActiveMission(): MissionDef | null {
    const save = SaveManager.load();
    return this.getMissions().find((m) => !save.completedMissions.includes(m.id)) ?? null;
  }

  public static awardXp(amount: number): { leveledUp: boolean; newLevel: number } {
    const save = SaveManager.load();
    const prevLevel = save.level;
    save.xp += amount;
    save.level = 1 + Math.floor(save.xp / 100);
    SaveManager.save();
    return { leveledUp: save.level > prevLevel, newLevel: save.level };
  }

  public static completeMission(missionId: string): {
    newlyCompleted: boolean;
    xpGained: number;
    leveledUp: boolean;
  } {
    const save = SaveManager.load();
    const def = this.getMissions().find((m) => m.id === missionId);
    if (!def) return { newlyCompleted: false, xpGained: 0, leveledUp: false };

    let xpGained = 0;
    let newlyCompleted = false;
    if (!save.completedMissions.includes(missionId)) {
      save.completedMissions.push(missionId);
      newlyCompleted = true;
      xpGained += def.xp;
    }

    const daily = this.ensureDailyChallenge();
    if (!daily.completed && daily.mission.id === missionId) {
      save.dailyChallenge.completed = true;
      xpGained += def.xp; // 2x XP bonus!
    }

    // Check if missions 1..9 are all completed -> auto-complete #10
    const coreMissions = this.getMissions().filter((m) => m.id !== "complete_journey");
    if (
      coreMissions.every((m) => save.completedMissions.includes(m.id)) &&
      !save.completedMissions.includes("complete_journey")
    ) {
      const bonus = this.getMissions().find((m) => m.id === "complete_journey");
      save.completedMissions.push("complete_journey");
      if (bonus) xpGained += bonus.xp;
    }

    const lvlRes = xpGained > 0 ? this.awardXp(xpGained) : { leveledUp: false, newLevel: save.level };
    this.evaluateAchievements();
    SaveManager.save();
    return { newlyCompleted, xpGained, leveledUp: lvlRes.leveledUp };
  }

  public static addVocabWords(
    words: Array<{ word: string; romanized: string; meaning: string }>
  ): void {
    const save = SaveManager.load();
    for (const w of words) {
      if (!w.word) continue;
      if (!save.vocabulary.some((v) => v.word === w.word)) {
        save.vocabulary.push({
          word: w.word,
          romanized: w.romanized,
          meaning: w.meaning,
          learnedAt: Date.now(),
        });
      }
    }
    this.evaluateAchievements();
    SaveManager.save();
  }

  public static addJournalEntry(
    npcName: string,
    hindi: string,
    romanized: string,
    english: string
  ): void {
    const save = SaveManager.load();
    save.totalConversations += 1;
    save.journal.unshift({
      npcName,
      hindi,
      romanized,
      english,
      timestamp: Date.now(),
    });
    save.journal = save.journal.slice(0, 40);
    this.evaluateAchievements();
    SaveManager.save();
  }

  public static evaluateAchievements(): string[] {
    const save = SaveManager.load();
    const newly: string[] = [];
    const unlock = (id: string, cond: boolean) => {
      if (cond && !save.unlockedAchievements.includes(id)) {
        save.unlockedAchievements.push(id);
        newly.push(id);
      }
    };

    unlock("first_word", save.vocabulary.length >= 1);
    unlock("chai_lover", NpcMemory.get("chai_wala").timesMet >= 3);
    unlock("bargain_master", save.completedMissions.includes("local_shopping"));
    unlock("chatterbox", save.totalConversations >= 10);
    unlock("word_collector", save.vocabulary.length >= 15);
    unlock("best_friends", NpcMemory.hasMaxFriendshipAny());
    unlock("jaipur_explorer", save.completedMissions.includes("complete_journey"));
    return newly;
  }

  public static getCategoryCompletion(): Array<{ category: string; done: number; total: number }> {
    const save = SaveManager.load();
    const map = new Map<string, { done: number; total: number }>();
    for (const m of this.getMissions()) {
      const cur = map.get(m.category) ?? { done: 0, total: 0 };
      cur.total += 1;
      if (save.completedMissions.includes(m.id)) cur.done += 1;
      map.set(m.category, cur);
    }
    return Array.from(map.entries()).map(([category, v]) => ({ category, ...v }));
  }
}
