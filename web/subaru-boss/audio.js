// Âm thanh tổng hợp bằng Web Audio API (0 KB tải ngoài, phản hồi tức thì)
export class SoundEngine {
  constructor() {
    this.ctx = null;
    this.enabled = true;
    this.noiseBuf = null;
  }

  unlock() {
    if (!this.enabled) return;
    if (!this.ctx) {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (!AudioCtx) return;
      this.ctx = new AudioCtx();
      // Tạo sẵn noise buffer 0.35s để tái sử dụng, không cấp phát trong lúc chiến đấu
      const len = Math.floor(this.ctx.sampleRate * 0.35);
      this.noiseBuf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
      const ch = this.noiseBuf.getChannelData(0);
      for (let i = 0; i < len; i++) ch[i] = Math.random() * 2 - 1;
    }
    if (this.ctx.state === "suspended") this.ctx.resume().catch(() => {});
  }

  toggle() {
    this.enabled = !this.enabled;
    return this.enabled;
  }

  _canPlay() {
    return this.enabled && this.ctx && this.ctx.state === "running";
  }

  _tone(freqStart, freqEnd, dur, type = "triangle", gainPeak = 0.12, delay = 0) {
    if (!this._canPlay()) return;
    const t = this.ctx.currentTime + delay;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freqStart, t);
    osc.frequency.exponentialRampToValueAtTime(Math.max(24, freqEnd), t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(gainPeak, t + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    osc.connect(g);
    g.connect(this.ctx.destination);
    osc.start(t);
    osc.stop(t + dur + 0.02);
  }

  _noise(freq, dur, q = 1.4, gainPeak = 0.09, delay = 0) {
    if (!this._canPlay() || !this.noiseBuf) return;
    const t = this.ctx.currentTime + delay;
    const src = this.ctx.createBufferSource();
    src.buffer = this.noiseBuf;
    const filter = this.ctx.createBiquadFilter();
    filter.type = "bandpass";
    filter.frequency.setValueAtTime(freq, t);
    filter.Q.setValueAtTime(q, t);
    const g = this.ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(gainPeak, t + 0.015);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(filter);
    filter.connect(g);
    g.connect(this.ctx.destination);
    src.start(t);
    src.stop(t + dur + 0.02);
  }

  slash(combo = 1, special = false) {
    if (special) {
      this._noise(1200, 0.24, 0.8, 0.16);
      this._tone(520, 140, 0.26, "sawtooth", 0.08);
      return;
    }
    const pitch = 1 + (combo - 1) * 0.18;
    this._noise(1800 * pitch, 0.12, 1.3, 0.11);
    this._tone(340 * pitch, 140, 0.11, "triangle", 0.06);
  }

  hit(crit = false) {
    this._noise(crit ? 2400 : 1200, crit ? 0.14 : 0.08, 0.9, crit ? 0.18 : 0.11);
    this._tone(crit ? 220 : 150, 58, crit ? 0.16 : 0.1, "square", crit ? 0.09 : 0.06);
    if (crit) this._tone(880, 1320, 0.14, "sine", 0.07);
  }

  playerHurt() {
    this._tone(160, 48, 0.18, "sawtooth", 0.13);
    this._noise(420, 0.15, 0.7, 0.14);
  }

  parry() {
    this._tone(1480, 1120, 0.26, "triangle", 0.15);
    this._tone(2220, 1980, 0.2, "sine", 0.11);
    this._noise(3600, 0.09, 3.0, 0.1);
  }

  perfectDodge() {
    this._tone(540, 1080, 0.18, "sine", 0.1);
    this._tone(810, 1620, 0.16, "triangle", 0.07, 0.03);
  }

  roll() {
    this._noise(620, 0.13, 1.0, 0.07);
  }

  potion() {
    this._tone(520, 780, 0.15, "sine", 0.08);
    this._tone(780, 1040, 0.22, "sine", 0.08, 0.09);
  }

  providence() {
    this._tone(110, 44, 0.34, "sawtooth", 0.09);
    this._noise(320, 0.28, 0.8, 0.11);
  }

  minya() {
    this._tone(960, 1920, 0.14, "triangle", 0.08);
    this._tone(640, 320, 0.22, "sine", 0.07, 0.05);
  }

  shamak() {
    this._noise(260, 0.35, 0.6, 0.14);
    this._tone(180, 75, 0.32, "sine", 0.09);
  }

  emm() {
    this._tone(420, 840, 0.24, "triangle", 0.1);
    this._tone(840, 620, 0.28, "sine", 0.07, 0.05);
  }

  despair() {
    this._tone(280, 62, 0.2, "sawtooth", 0.1);
  }

  rewind() {
    this._tone(120, 420, 0.65, "sawtooth", 0.08);
    this._tone(90, 260, 0.8, "triangle", 0.09, 0.1);
    this._noise(900, 0.35, 1.5, 0.08, 0.2);
  }
}
