import { SaveManager } from "./SaveManager";

type SpeechRecognitionCtor = new () => {
  lang: string;
  interimResults: boolean;
  maxAlternatives: number;
  onresult: ((ev: { results: ArrayLike<ArrayLike<{ transcript: string }>> }) => void) | null;
  onerror: ((ev: { error: string }) => void) | null;
  onend: (() => void) | null;
  start: () => void;
  stop: () => void;
};

export interface SpeakOptions {
  gender?: "male" | "female";
  pitch?: number;
  lang?: string;
  romanized?: string;
}

const MALE_VOICE_HINTS = [
  "madhur",
  "hemant",
  "prabhat",
  "ravi",
  "rishi",
  "arjun",
  "aditya",
  "rohit",
  "vikram",
  "male",
  "hid",
  "hie",
];

const FEMALE_VOICE_HINTS = [
  "swara",
  "kalpana",
  "heera",
  "neerja",
  "lekha",
  "female",
  "hia",
  "hic",
];

export class SpeechManager {
  private static recognition: InstanceType<SpeechRecognitionCtor> | null = null;
  private static speakingUntilMs = 0;

  private static pickVoiceForLang(
    langCode: string,
    gender: "male" | "female"
  ): {
    voice: SpeechSynthesisVoice | undefined;
    matchedGender: boolean;
    hasNativeLang: boolean;
  } {
    const voices = window.speechSynthesis.getVoices();
    const prefix = langCode.slice(0, 2).toLowerCase();
    const nativeVoices = voices.filter((v) => v.lang.toLowerCase().startsWith(prefix));
    const hasNativeLang = nativeVoices.length > 0;
    const pool = hasNativeLang
      ? nativeVoices
      : voices.filter((v) => v.lang.toLowerCase() === "en-in" || v.lang.toLowerCase().startsWith("hi"));

    if (pool.length === 0) {
      return { voice: undefined, matchedGender: false, hasNativeLang };
    }

    const hints = gender === "male" ? MALE_VOICE_HINTS : FEMALE_VOICE_HINTS;
    const oppositeHints = gender === "male" ? FEMALE_VOICE_HINTS : MALE_VOICE_HINTS;

    const exact = pool.find((v) => {
      const n = `${v.name} ${v.voiceURI}`.toLowerCase();
      return hints.some((h) => n.includes(h));
    });
    if (exact) {
      return { voice: exact, matchedGender: true, hasNativeLang };
    }

    const nonOpposite = pool.find((v) => {
      const n = `${v.name} ${v.voiceURI}`.toLowerCase();
      return !oppositeHints.some((h) => n.includes(h));
    });
    if (nonOpposite && pool.length > 1) {
      return { voice: nonOpposite, matchedGender: true, hasNativeLang };
    }

    return { voice: pool[0], matchedGender: false, hasNativeLang };
  }

  public static isSpeaking(): boolean {
    if ("speechSynthesis" in window && window.speechSynthesis.speaking) {
      return true;
    }
    return performance.now() < this.speakingUntilMs;
  }

  public static isRecognitionSupported(): boolean {
    const w = window as unknown as {
      SpeechRecognition?: SpeechRecognitionCtor;
      webkitSpeechRecognition?: SpeechRecognitionCtor;
    };
    return Boolean(w.SpeechRecognition || w.webkitSpeechRecognition);
  }

  public static speakHindi(text: string, opts?: SpeakOptions): void {
    const clean = text.trim();
    if (!clean) return;
    // Keep lip & gesture animation active for the line duration even if TTS is muted/unavailable
    this.speakingUntilMs = performance.now() + Math.min(5500, Math.max(1600, clean.length * 72));
    const settings = SaveManager.load().settings;
    if (!settings.speechEnabled || !("speechSynthesis" in window)) return;
    try {
      window.speechSynthesis.cancel();
      const targetLang = opts?.lang ?? "hi-IN";
      const gender = opts?.gender ?? "female";
      const { voice, matchedGender, hasNativeLang } = this.pickVoiceForLang(targetLang, gender);

      // If browser has no native regional voice (e.g. kn-IN/ta-IN/te-IN on desktop),
      // speak the Romanized pronunciation with an Indian voice so words are pronounced accurately!
      const textToSpeak = !hasNativeLang && opts?.romanized?.trim() ? opts.romanized.trim() : clean;
      const utt = new SpeechSynthesisUtterance(textToSpeak);
      utt.lang = hasNativeLang ? targetLang : voice?.lang ?? "en-IN";
      utt.rate = settings.difficulty === "beginner" ? 0.88 : 0.98;
      if (voice) utt.voice = voice;

      if (gender === "male") {
        // Use natural pitch if a true male Hindi voice was found; otherwise pitch down clearly
        utt.pitch = matchedGender ? 0.94 : opts?.pitch ?? 0.68;
      } else {
        utt.pitch = opts?.pitch ?? 1.04;
      }

      utt.onend = () => {
        this.speakingUntilMs = 0;
      };
      window.speechSynthesis.speak(utt);
    } catch {
      // Ignore synthesis errors
    }
  }

  public static stopSpeaking(): void {
    this.speakingUntilMs = 0;
    if ("speechSynthesis" in window) {
      try {
        window.speechSynthesis.cancel();
      } catch {
        // Ignore
      }
    }
  }

  public static startListening(
    onInterim: (text: string) => void,
    onFinal: (text: string) => void,
    onError: (msg: string) => void,
    onEnd: () => void
  ): void {
    const w = window as unknown as {
      SpeechRecognition?: SpeechRecognitionCtor;
      webkitSpeechRecognition?: SpeechRecognitionCtor;
    };
    const Ctor = w.SpeechRecognition ?? w.webkitSpeechRecognition;
    if (!Ctor) {
      onError("Voice input is not supported in this browser.");
      onEnd();
      return;
    }
    this.stopListening();
    const rec = new Ctor();
    rec.lang = "hi-IN";
    rec.interimResults = true;
    rec.maxAlternatives = 1;
    let latest = "";

    rec.onresult = (ev) => {
      let full = "";
      for (let i = 0; i < ev.results.length; i++) {
        full += ev.results[i][0]?.transcript ?? "";
      }
      latest = full.trim();
      onInterim(latest);
    };

    rec.onerror = (ev) => {
      onError(ev.error === "not-allowed" ? "Microphone permission denied." : `Mic error: ${ev.error}`);
    };

    rec.onend = () => {
      this.recognition = null;
      if (latest) onFinal(latest);
      onEnd();
    };

    this.recognition = rec;
    try {
      rec.start();
    } catch {
      this.recognition = null;
      onError("Could not start microphone.");
      onEnd();
    }
  }

  public static stopListening(): void {
    if (this.recognition) {
      try {
        this.recognition.stop();
      } catch {
        // Ignore
      }
      this.recognition = null;
    }
  }
}
