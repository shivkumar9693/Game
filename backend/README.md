# Gully Royale Backend

FastAPI serverless AI + Indian neural voice proxy for Vercel (`/api/health`, `/api/npc`, `/api/tts`).

## Deploy to Vercel (Free)
1. Import this GitHub repo in [Vercel](https://vercel.com) and set **Root Directory** to `backend`.
2. Add Environment Variable `GEMINI_API_KEY` in Vercel Project Settings.
3. Deploy and copy your Vercel URL (e.g. `https://gully-royale-api.vercel.app`) into `DEFAULT_BACKEND_URL` in `game/scripts/story3d/npc_brain.gd` (or `BACKEND_URL` in `.env`).
