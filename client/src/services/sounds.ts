// مؤثرات صوتية خفيفة مولّدة عبر WebAudio — بلا ملفات خارجية، مع حفظ حالة الكتم
let ctx: AudioContext | null = null;
let muted = localStorage.getItem('snd-muted') === '1';

export const isMuted = () => muted;
export function setMuted(m: boolean) {
  muted = m;
  localStorage.setItem('snd-muted', m ? '1' : '0');
}

function ac(): AudioContext | null {
  if (muted) return null;
  try {
    ctx = ctx || new (window.AudioContext || (window as any).webkitAudioContext)();
    if (ctx.state === 'suspended') ctx.resume();
    return ctx;
  } catch { return null; }
}

function tone(freq: number, dur: number, type: OscillatorType, gain: number, when = 0) {
  const c = ac(); if (!c) return;
  const t = c.currentTime + when;
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type; o.frequency.value = freq;
  g.gain.setValueAtTime(gain, t);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(c.destination);
  o.start(t); o.stop(t + dur);
}

// طَقّة خشبية: دفعة ضوضاء قصيرة مفلترة
function knock(gain = 0.5, freq = 900) {
  const c = ac(); if (!c) return;
  const len = Math.floor(c.sampleRate * 0.06);
  const buf = c.createBuffer(1, len, c.sampleRate);
  const d = buf.getChannelData(0);
  for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / len) ** 2;
  const src = c.createBufferSource(); src.buffer = buf;
  const f = c.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = 1.2;
  const g = c.createGain(); g.gain.value = gain;
  src.connect(f).connect(g).connect(c.destination);
  src.start();
}

export const sfx = {
  place() { knock(0.6, 750); tone(180, 0.07, 'sine', 0.25); },
  draw() { knock(0.35, 1400); },
  turn() { tone(660, 0.09, 'sine', 0.12); },
  win() { tone(523, 0.14, 'triangle', 0.22); tone(659, 0.14, 'triangle', 0.22, 0.13); tone(784, 0.3, 'triangle', 0.25, 0.26); },
  lose() { tone(330, 0.18, 'sine', 0.2); tone(233, 0.3, 'sine', 0.2, 0.16); },
  notify() { tone(880, 0.08, 'sine', 0.1); },
};
