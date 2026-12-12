import { GoogleGenAI, Type } from "@google/genai";

export interface NpcChatStructuredResponse {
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

const RESPONSE_SCHEMA = {
  type: Type.OBJECT,
  properties: {
    npcReply: { type: Type.STRING },
    romanized: { type: Type.STRING },
    english: { type: Type.STRING },
    correction: {
      type: Type.OBJECT,
      properties: {
        hasMistake: { type: Type.BOOLEAN },
        explanation: { type: Type.STRING },
        betterSentence: { type: Type.STRING },
      },
      required: ["hasMistake", "explanation", "betterSentence"],
    },
    newWords: {
      type: Type.ARRAY,
      items: {
        type: Type.OBJECT,
        properties: {
          word: { type: Type.STRING },
          romanized: { type: Type.STRING },
          meaning: { type: Type.STRING },
        },
        required: ["word", "romanized", "meaning"],
      },
    },
    missionProgress: {
      type: Type.OBJECT,
      properties: {
        objectiveCompleted: { type: Type.BOOLEAN },
      },
      required: ["objectiveCompleted"],
    },
    xpAward: { type: Type.INTEGER },
    suggestedReplies: {
      type: Type.ARRAY,
      items: { type: Type.STRING },
    },
  },
  required: [
    "npcReply",
    "romanized",
    "english",
    "correction",
    "newWords",
    "missionProgress",
    "xpAward",
    "suggestedReplies",
  ],
};

function isValidStructured(obj: unknown): obj is NpcChatStructuredResponse {
  if (!obj || typeof obj !== "object") return false;
  const r = obj as Record<string, unknown>;
  return (
    typeof r.npcReply === "string" &&
    r.npcReply.trim().length > 0 &&
    typeof r.romanized === "string" &&
    typeof r.english === "string" &&
    typeof r.correction === "object" &&
    Array.isArray(r.newWords) &&
    typeof r.missionProgress === "object"
  );
}

async function callGeminiOnce(
  ai: GoogleGenAI,
  model: string,
  systemInstruction: string,
  history: Array<{ role: "npc" | "player"; text: string }>,
  playerText: string
): Promise<NpcChatStructuredResponse> {
  const contents = [
    ...history.slice(-6).map((h) => ({
      role: h.role === "npc" ? "model" : "user",
      parts: [{ text: h.text }],
    })),
    { role: "user", parts: [{ text: playerText }] },
  ];

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 7800);
  try {
    const resp = await ai.models.generateContent({
      model,
      contents,
      config: {
        systemInstruction,
        responseMimeType: "application/json",
        responseSchema: RESPONSE_SCHEMA,
        temperature: 0.7,
        maxOutputTokens: 320,
        abortSignal: controller.signal,
      },
    });
    const text = (resp.text ?? "").trim();
    const parsed: unknown = JSON.parse(text);
    if (!isValidStructured(parsed)) {
      throw new Error("Invalid Gemini structured payload");
    }
    return {
      ...parsed,
      xpAward: Math.max(5, Math.min(50, Number(parsed.xpAward) || 10)),
      suggestedReplies: (parsed.suggestedReplies ?? []).slice(0, 3),
      newWords: (parsed.newWords ?? []).slice(0, 3),
    };
  } finally {
    clearTimeout(timer);
  }
}

export async function generateNpcReplyWithRetry(
  systemInstruction: string,
  history: Array<{ role: "npc" | "player"; text: string }>,
  playerText: string
): Promise<NpcChatStructuredResponse> {
  const apiKey = (process.env.GEMINI_API_KEY ?? "").trim();
  if (!apiKey || apiKey === "your_key_here") {
    throw new Error("GEMINI_API_KEY missing");
  }
  const model = (process.env.GEMINI_MODEL ?? "gemini-3.1-flash-lite").trim();
  const ai = new GoogleGenAI({ apiKey });

  try {
    return await callGeminiOnce(ai, model, systemInstruction, history, playerText);
  } catch {
    return await callGeminiOnce(ai, model, systemInstruction, history, playerText);
  }
}
