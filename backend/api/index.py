import base64
import os
from typing import Any, Dict, List

import edge_tts
import httpx
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

GEMINI_TEXT_URL = (
    "https://generativelanguage.googleapis.com/v1beta/models/"
    "gemini-3.1-flash-lite:generateContent"
)
GEMINI_TTS_URL = (
    "https://generativelanguage.googleapis.com/v1beta/models/"
    "gemini-3.8-flash-lite-tts:generateContent"
)

app = FastAPI(title="Gully Royale AI Proxy")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


class NpcRequest(BaseModel):
    system_prompt: str
    contents: List[Dict[str, Any]]
    temperature: float = 0.7
    max_output_tokens: int = 110


ALLOWED_INDIAN_VOICES = {
    "bn-IN-BashkarNeural",
    "bn-IN-TanishaaNeural",
    "en-IN-PrabhatNeural",
    "en-IN-NeerjaNeural",
    "gu-IN-NiranjanNeural",
    "gu-IN-DhwaniNeural",
    "hi-IN-MadhurNeural",
    "hi-IN-SwaraNeural",
    "kn-IN-GaganNeural",
    "kn-IN-SapnaNeural",
    "ml-IN-MidhunNeural",
    "ml-IN-SobhanaNeural",
    "mr-IN-ManoharNeural",
    "mr-IN-AarohiNeural",
    "ta-IN-ValluvarNeural",
    "ta-IN-PallaviNeural",
    "te-IN-MohanNeural",
    "te-IN-ShrutiNeural",
    "ur-IN-SalmanNeural",
}


class TtsRequest(BaseModel):
    text: str
    mode: str = "pg_owner"
    voice: str = ""


@app.get("/")
@app.get("/api")
@app.get("/api/health")
async def health() -> Dict[str, Any]:
    return {
        "ok": True,
        "service": "gully-royale-api",
        "ai_configured": bool(os.environ.get("GEMINI_API_KEY", "").strip()),
    }


@app.post("/api/npc")
async def npc_chat(req: NpcRequest) -> Dict[str, str]:
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        raise HTTPException(status_code=503, detail="GEMINI_API_KEY not configured")

    payload = {
        "system_instruction": {"parts": [{"text": req.system_prompt}]},
        "contents": req.contents,
        "generationConfig": {
            "temperature": req.temperature,
            "maxOutputTokens": req.max_output_tokens,
        },
    }
    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.post(f"{GEMINI_TEXT_URL}?key={api_key}", json=payload)
        if resp.status_code != 200:
            raise HTTPException(status_code=resp.status_code, detail=resp.text[:300])
        data = resp.json()

    candidates = data.get("candidates", [])
    if not candidates:
        raise HTTPException(status_code=502, detail="Empty Gemini response")
    parts = candidates[0].get("content", {}).get("parts", [])
    text = parts[0].get("text", "").strip() if parts else ""
    if not text:
        raise HTTPException(status_code=502, detail="Missing reply text")
    return {"text": text}


@app.post("/api/tts")
async def npc_tts(req: TtsRequest) -> Dict[str, str]:
    clean_text = req.text.replace("₹", "rupees ").strip()
    if not clean_text:
        raise HTTPException(status_code=400, detail="Empty text")

    # Primary: Free unlimited Indian regional neural voice via edge-tts
    voice = req.voice.strip()
    if voice not in ALLOWED_INDIAN_VOICES:
        voice = "en-IN-PrabhatNeural" if req.mode == "pg_owner" else "hi-IN-MadhurNeural"
    try:
        comm = edge_tts.Communicate(clean_text, voice)
        audio_chunks = bytearray()
        async for chunk in comm.stream():
            if chunk.get("type") == "audio":
                audio_chunks.extend(chunk["data"])
        if audio_chunks:
            return {
                "format": "mp3",
                "audio_base64": base64.b64encode(bytes(audio_chunks)).decode("ascii"),
            }
    except Exception:
        pass

    # Fallback: Gemini TTS if edge-tts is unavailable
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        raise HTTPException(status_code=503, detail="TTS unavailable")

    payload = {
        "contents": [{"role": "user", "parts": [{"text": clean_text}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {
                "voiceConfig": {
                    "prebuiltVoiceConfig": {
                        "voiceName": "Charon" if req.mode == "pg_owner" else "Puck"
                    }
                }
            },
        },
    }
    async with httpx.AsyncClient(timeout=25.0) as client:
        resp = await client.post(f"{GEMINI_TTS_URL}?key={api_key}", json=payload)
        if resp.status_code != 200:
            raise HTTPException(status_code=resp.status_code, detail=resp.text[:300])
        data = resp.json()

    parts = data.get("candidates", [{}])[0].get("content", {}).get("parts", [])
    b64_data = parts[0].get("inlineData", {}).get("data", "") if parts else ""
    if not b64_data:
        raise HTTPException(status_code=502, detail="Empty TTS audio")
    return {"format": "wav", "audio_base64": b64_data}
