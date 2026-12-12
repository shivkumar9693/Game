export interface NpcMemoryRecord {
  friendshipLevel: number;
  timesMet: number;
  lastTopics: string[];
  learnedWords: string[];
  playerName?: string;
}

const MEM_KEY = "bhasha_yatra_3d_npc_memory_v1";

export class NpcMemory {
  private static cache: Record<string, NpcMemoryRecord> | null = null;

  private static loadAll(): Record<string, NpcMemoryRecord> {
    if (this.cache) return this.cache;
    try {
      const raw = localStorage.getItem(MEM_KEY);
      if (raw) {
        this.cache = JSON.parse(raw) as Record<string, NpcMemoryRecord>;
        return this.cache;
      }
    } catch {
      // Ignore parse errors
    }
    this.cache = {};
    return this.cache;
  }

  private static persist(): void {
    if (!this.cache) return;
    try {
      localStorage.setItem(MEM_KEY, JSON.stringify(this.cache));
    } catch {
      // Ignore storage quota errors
    }
  }

  public static get(npcId: string): NpcMemoryRecord {
    const all = this.loadAll();
    if (!all[npcId]) {
      all[npcId] = {
        friendshipLevel: 1,
        timesMet: 0,
        lastTopics: [],
        learnedWords: [],
      };
    }
    return all[npcId];
  }

  public static recordInteraction(
    npcId: string,
    topic: string,
    newWords: string[],
    playerName?: string
  ): NpcMemoryRecord {
    const rec = this.get(npcId);
    rec.timesMet += 1;
    if (topic) {
      rec.lastTopics = [...rec.lastTopics.filter((t) => t !== topic), topic].slice(-5);
    }
    for (const w of newWords) {
      if (w && !rec.learnedWords.includes(w)) {
        rec.learnedWords.push(w);
      }
    }
    if (playerName) rec.playerName = playerName;
    rec.friendshipLevel = Math.min(5, 1 + Math.floor(rec.timesMet / 2));
    this.persist();
    return rec;
  }

  public static hasMaxFriendshipAny(): boolean {
    const all = this.loadAll();
    return Object.values(all).some((m) => m.friendshipLevel >= 5);
  }

  public static clearAll(): void {
    this.cache = {};
    try {
      localStorage.removeItem(MEM_KEY);
    } catch {
      // Ignore
    }
  }
}
