import cors from "cors";
import dotenv from "dotenv";
import express from "express";
import rateLimit from "express-rate-limit";
import fs from "node:fs";
import path from "node:path";
import { generateNpcReplyWithRetry } from "./gemini.js";
import { buildNpcSystemPrompt } from "./prompts.js";

dotenv.config();

const NPC_CATALOG: Record<
  string,
  { id: string; name: string; description: string; personality: string }
> = {
  train_elder: {
    id: "train_elder",
    name: "Sharma Uncle",
    description: "a warm elderly passenger on the Delhi-Jaipur Express",
    personality: "Warm, patient, encourages Hindi beginners",
  },
  train_student: {
    id: "train_student",
    name: "Priya",
    description: "a cheerful college student traveling to Jaipur",
    personality: "Friendly, helpful, teaches casual introductions",
  },
  chai_wala: {
    id: "chai_wala",
    name: "Ramesh Bhaiya",
    description: "an energetic chai stall owner near Jaipur Railway Station",
    personality: "Friendly, humorous, chatty",
  },
  auto_driver: {
    id: "auto_driver",
    name: "Sunil Ji",
    description: "an experienced auto-rickshaw driver outside the station",
    personality: "Fast-talking, helpful",
  },
  railway_officer: {
    id: "railway_officer",
    name: "Mr. Sharma",
    description: "the Station Master at Jaipur Junction",
    personality: "Serious but kind",
  },
  shopkeeper: {
    id: "shopkeeper",
    name: "Meena Aunty",
    description: "a colorful vegetable and spice vendor in Johari Market",
    personality: "Sharp bargainer, warm",
  },
  college_student: {
    id: "college_student",
    name: "Aman",
    description: "a friendly Jaipur local hanging out at Central Park",
    personality: "Casual, funny, uses slang",
  },
};

function levenshtein(a: string, b: string): number {
  const m = a.length;
  const n = b.length;
  const dp: number[][] = Array.from({ length: m + 1 }, () => Array(n + 1).fill(0));
  for (let i = 0; i <= m; i++) dp[i][0] = i;
  for (let j = 0; j <= n; j++) dp[0][j] = j;
  for (let i = 1; i <= m; i++) {
    for (let j = 1; j <= n; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      dp[i][j] = Math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1, dp[i - 1][j - 1] + cost);
    }
  }
  return dp[m][n];
}

const app = express();
app.use(cors());
app.use(express.json({ limit: "32kb" }));

const apiLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: "Too many messages! Take a breath and practice your words — try again in a minute.",
  },
});

app.use("/api", apiLimiter);

app.get("/api/health", (_req, res) => {
  const key = (process.env.GEMINI_API_KEY ?? "").trim();
  res.json({
    ok: true,
    service: "bhasha-yatra-3d",
    aiConfigured: Boolean(key && key !== "your_key_here"),
  });
});

app.post("/api/npc-chat", async (req, res) => {
  try {
    const body = req.body ?? {};
    const npcId = typeof body.npcId === "string" ? body.npcId : "chai_wala";
    const rawText = typeof body.playerText === "string" ? body.playerText : "";
    const playerText = rawText.replace(/\s+/g, " ").trim().slice(0, 200);
    if (!playerText) {
      res.status(400).json({ error: "playerText is required" });
      return;
    }

    const difficulty =
      body.difficulty === "intermediate" || body.difficulty === "advanced"
        ? body.difficulty
        : "beginner";

    const memRaw = body.memory ?? {};
    const memory = {
      timesMet: Math.max(1, Number(memRaw.timesMet) || 1),
      friendshipLevel: Math.max(1, Math.min(5, Number(memRaw.friendshipLevel) || 1)),
      lastTopics: Array.isArray(memRaw.lastTopics) ? memRaw.lastTopics.map(String).slice(-4) : [],
      learnedWords: Array.isArray(memRaw.learnedWords) ? memRaw.learnedWords.map(String).slice(0, 10) : [],
      playerName: typeof memRaw.playerName === "string" ? memRaw.playerName.slice(0, 40) : undefined,
    };

    const history = Array.isArray(body.history)
      ? body.history
          .slice(-6)
          .map((h: { role?: unknown; text?: unknown }) => ({
            role: (h.role === "npc" ? "npc" : "player") as "npc" | "player",
            text: String(h.text ?? "").slice(0, 200),
          }))
      : [];

    const missionContext = typeof body.missionContext === "string" ? body.missionContext.slice(0, 160) : "";
    const meta = body.npcMeta && typeof body.npcMeta === "object" ? body.npcMeta : null;
    const npc =
      NPC_CATALOG[npcId] ??
      (meta
        ? {
            id: npcId,
            name: String(meta.name ?? "Local").slice(0, 60),
            description: String(meta.description ?? "a friendly local").slice(0, 140),
            personality: String(meta.personality ?? "Warm, helpful").slice(0, 100),
            city: String(meta.city ?? "Jaipur").slice(0, 60),
            language: String(meta.language ?? "Hindi").slice(0, 60),
          }
        : NPC_CATALOG.chai_wala);
    const systemPrompt = buildNpcSystemPrompt(npc, difficulty, memory, missionContext);

    const reply = await generateNpcReplyWithRetry(systemPrompt, history, playerText);
    res.json(reply);
  } catch (err) {
    res.status(503).json({
      error: "AI unavailable, falling back to offline scripted dialogue",
      detail: err instanceof Error ? err.message : "unknown",
    });
  }
});

app.post("/api/evaluate", (req, res) => {
  const spoken = String(req.body?.transcript ?? "").trim().toLowerCase();
  const expected = String(req.body?.expected ?? "").trim().toLowerCase();
  if (!spoken || !expected) {
    res.status(400).json({ error: "transcript and expected are required" });
    return;
  }
  const dist = levenshtein(spoken, expected);
  const maxLen = Math.max(spoken.length, expected.length, 1);
  const similarity = Math.max(0, 1 - dist / maxLen);
  const stars = similarity >= 0.78 ? 3 : similarity >= 0.45 ? 2 : 1;
  const feedback =
    stars === 3
      ? "Shabaash! Spot-on pronunciation!"
      : stars === 2
      ? "Bahut accha! Very close, keep practicing!"
      : "Good try! Listen once more and repeat slowly.";
  res.json({ similarity: Number(similarity.toFixed(2)), stars, feedback });
});

// Serve static Vite build in production (Render / Railway / Cloud Run)
if (!process.env.VERCEL) {
  const distDir = path.resolve(process.cwd(), "dist");
  if (fs.existsSync(path.join(distDir, "index.html"))) {
    app.use(express.static(distDir));
    app.get("*", (_req, res) => {
      res.sendFile(path.join(distDir, "index.html"));
    });
  }

  const port = Number(process.env.PORT) || 3001;
  app.listen(port, () => {
    console.log(`Bhasha Yatra 3D server listening on http://localhost:${port}`);
  });
}

export default app;
