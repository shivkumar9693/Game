import { SaveManager } from "./SaveManager";

export class AudioManager {
  private static ctx: AudioContext | null = null;
  private static ambientInterval: number | null = null;
  private static isPaused = false;

  public static unlock(): void {
    if (!this.ctx && "AudioContext" in window) {
      this.ctx = new AudioContext();
    }
    if (this.ctx && this.ctx.state === "suspended") {
      this.ctx.resume().catch(() => {});
    }
  }

  public static setPaused(paused: boolean): void {
    this.isPaused = paused;
    if (!this.ctx) return;
    if (paused && this.ctx.state === "running") {
      this.ctx.suspend().catch(() => {});
    } else if (!paused && this.ctx.state === "suspended") {
      this.ctx.resume().catch(() => {});
    }
  }

  public static playClick(): void {
    const s = SaveManager.load().settings;
    if (!s.sfxEnabled || this.isPaused) return;
    this.tone(540, 0.05, "triangle", 0.08);
  }

  public static playXpChime(): void {
    const s = SaveManager.load().settings;
    if (!s.sfxEnabled || this.isPaused) return;
    this.tone(587, 0.08, "sine", 0.10);
    setTimeout(() => this.tone(880, 0.14, "sine", 0.10), 80);
  }

  public static playTrainChug(): void {
    const s = SaveManager.load().settings;
    if (!s.sfxEnabled || !s.musicEnabled || this.isPaused) return;
    this.tone(110, 0.09, "sawtooth", 0.03);
  }

  public static startTrainAmbience(): void {
    this.stopAmbience();
    this.ambientInterval = window.setInterval(() => {
      this.playTrainChug();
    }, 950);
  }

  public static stopAmbience(): void {
    if (this.ambientInterval !== null) {
      clearInterval(this.ambientInterval);
      this.ambientInterval = null;
    }
  }

  private static tone(
    freq: number,
    durationSec: number,
    type: OscillatorType,
    gainVal: number
  ): void {
    this.unlock();
    if (!this.ctx) return;
    try {
      const now = this.ctx.currentTime;
      const osc = this.ctx.createOscillator();
      const gain = this.ctx.createGain();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, now);
      gain.gain.setValueAtTime(gainVal, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + durationSec);
      osc.connect(gain);
      gain.connect(this.ctx.destination);
      osc.start(now);
      osc.stop(now + durationSec);
    } catch {
      // Ignore WebAudio errors
    }
  }
}
