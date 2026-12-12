# Bhasha Yatra 3D — Language Travel Game

> *Travel the world. Meet people. Speak their language.*

A **3D** browser & installable PWA language-learning adventure built with **Three.js + TypeScript + Vite** and a **Node.js + Express + Gemini** backend.

## Features Implemented
- **3D Scenes**:
  - **TrainScene** (Delhi → Jaipur Express compartment with moving 3D parallax scenery, 2 passenger NPCs, aisle walking, and arrival transition)
  - **CityScene** (3D Jaipur with 4 zones: Railway Station, Chai Stall, Johari Market, Central Park; 5 NPCs; building colliders)
- **Mobile & Desktop Controls**:
  - Keyboard (`WASD` / Arrows + `E` / `Space` + `Esc`) and Touch (dynamic left virtual joystick, 360° touch swipe camera look, large `TALK` button, fullscreen + landscape orientation lock, portrait rotate overlay)
- **Offline-First + Gemini AI Dialogue**:
  - Scripted Hindi learning turns (`src/data/phrases.hi.json`), Devanagari + toggleable Romanization + English translation, hints, and `hi-IN` Web Speech input & voice output
  - Live `/api/npc-chat` Gemini structured JSON responses with gentle corrections, new vocabulary extraction, and 8s timeout fallback
- **Progression & PWA**:
  - 10 Jaipur missions (`src/data/missions.json`), 7 achievements (`src/data/achievements.json`), per-NPC friendship memory (`1–5`), Language Passport (Vocabulary Flashcards, Travel Journal, Offline Quiz), Daily Challenge (2x XP), and offline-capable PWA (`public/manifest.webmanifest`, `public/sw.js`)

## Local Development
1. Copy `.env.example` to `.env` and add `GEMINI_API_KEY=...` (never commit `.env`).
2. Install & run:
   ```bash
   npm install
   npm run dev
   ```
   - Frontend: `http://localhost:5173`
   - API Server: `http://localhost:3001`

## Production Build & Deploy (Render / Railway / Cloud Run)
```bash
npm run build
npm start
```
The Express server serves the static `dist/` build and `/api/*` endpoints (rate-limited at 30 requests/minute per IP) on `PORT` (default `3001`). Set `GEMINI_API_KEY` and `GEMINI_MODEL` in your host's environment variables.
