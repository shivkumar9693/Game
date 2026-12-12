import type { NpcMemoryRecord } from "./NpcMemory";

export interface AiChatResponse {
  npcReply: string;
  romanized: string;
  english: string;
  correction: {
    hasMistake: boolean;
    explanation: string;
    betterSentence: string;
  };
  newWords: Array<{
    word: string;
    romanized: string;
    meaning: string;
  }>;
  missionProgress: {
    objectiveCompleted: boolean;
  };
  xpAward: number;
  suggestedReplies: string[];
}

export class AiClient {
  public static async sendNpcChat(params: {
    npcId: string;
    playerText: string;
    difficulty: "beginner" | "intermediate" | "advanced";
    memory: NpcMemoryRecord;
    history: Array<{ role: "npc" | "player"; text: string }>;
    missionContext: string;
    npcMeta?: {
      name: string;
      description: string;
      personality: string;
      city?: string;
      language?: string;
    };
  }): Promise<{ ok: true; data: AiChatResponse } | { ok: false; reason: string }> {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 8000);
    try {
      const resp = await fetch("/api/npc-chat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          ...params,
          history: params.history.slice(-6),
        }),
        signal: controller.signal,
      });
      if (!resp.ok) {
        return { ok: false, reason: `HTTP ${resp.status}` };
      }
      const data = (await resp.json()) as AiChatResponse;
      if (!data || typeof data.npcReply !== "string") {
        return { ok: false, reason: "Invalid response" };
      }
      return { ok: true, data };
    } catch (err) {
      return {
        ok: false,
        reason: err instanceof Error ? err.message : "Network error",
      };
    } finally {
      clearTimeout(timeout);
    }
  }
}
