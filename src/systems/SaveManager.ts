export interface VocabEntry {
  word: string;
  romanized: string;
  meaning: string;
  learnedAt: number;
}

export interface JournalEntry {
  npcName: string;
  hindi: string;
  romanized: string;
  english: string;
  timestamp: number;
}

export interface GameSettings {
  difficulty: "beginner" | "intermediate" | "advanced";
  musicEnabled: boolean;
  sfxEnabled: boolean;
  speechEnabled: boolean;
  romanizationDefault: boolean;
  fontSize: "normal" | "large";
}

export interface SaveData {
  version: number;
  xp: number;
  level: number;
  citiesVisited: string[];
  completedMissions: string[];
  unlockedAchievements: string[];
  totalConversations: number;
  vocabulary: VocabEntry[];
  journal: JournalEntry[];
  dailyChallenge: {
    dateKey: string;
    missionId: string;
    completed: boolean;
  };
  settings: GameSettings;
}

const SAVE_KEY = "bhasha_yatra_3d_save_v1";

function createDefaultSave(): SaveData {
  return {
    version: 1,
    xp: 0,
    level: 1,
    citiesVisited: ["Delhi"],
    completedMissions: [],
    unlockedAchievements: [],
    totalConversations: 0,
    vocabulary: [],
    journal: [],
    dailyChallenge: {
      dateKey: "",
      missionId: "first_chai",
      completed: false,
    },
    settings: {
      difficulty: "beginner",
      musicEnabled: true,
      sfxEnabled: true,
      speechEnabled: true,
      romanizationDefault: true,
      fontSize: "normal",
    },
  };
}

export class SaveManager {
  private static data: SaveData | null = null;

  public static load(): SaveData {
    if (this.data) return this.data;
    try {
      const raw = localStorage.getItem(SAVE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw) as Partial<SaveData>;
        const def = createDefaultSave();
        this.data = {
          ...def,
          ...parsed,
          settings: { ...def.settings, ...(parsed.settings ?? {}) },
          dailyChallenge: { ...def.dailyChallenge, ...(parsed.dailyChallenge ?? {}) },
        };
        return this.data;
      }
    } catch {
      // Fall back to fresh save
    }
    this.data = createDefaultSave();
    return this.data;
  }

  public static save(): void {
    if (!this.data) return;
    try {
      localStorage.setItem(SAVE_KEY, JSON.stringify(this.data));
    } catch {
      // Ignore storage quota errors
    }
  }

  public static reset(): SaveData {
    this.data = createDefaultSave();
    this.save();
    return this.data;
  }
}
