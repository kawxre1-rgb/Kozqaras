// Дыбыс сигналдары және стерео радар. Дыбыстар телефонда WAV ретінде жасалады (интернет керек емес).
import { createAudioPlayer } from 'expo-audio';
import { File, Paths } from 'expo-file-system';

const RATE = 22050;
const cache = {};
let player = null;

// tones: [{f: жиілік, start: сек, dur: сек, pan: -1..1, vol: 0..1}]
function makeWav(tones, total) {
  const n = Math.ceil(total * RATE);
  const L = new Float32Array(n), R = new Float32Array(n);
  for (const t of tones) {
    const s0 = Math.floor(t.start * RATE), len = Math.floor(t.dur * RATE);
    const gl = (t.vol ?? 0.5) * Math.min(1, 1 - (t.pan || 0)), gr = (t.vol ?? 0.5) * Math.min(1, 1 + (t.pan || 0));
    for (let i = 0; i < len && s0 + i < n; i++) {
      const env = Math.min(1, i / (RATE * 0.01)) * Math.min(1, (len - i) / (RATE * 0.03));
      const v = Math.sin(2 * Math.PI * t.f * i / RATE) * env;
      L[s0 + i] += v * gl; R[s0 + i] += v * gr;
    }
  }
  const data = n * 4, buf = new DataView(new ArrayBuffer(44 + data));
  const w = (o, s) => { for (let i = 0; i < s.length; i++) buf.setUint8(o + i, s.charCodeAt(i)); };
  w(0, 'RIFF'); buf.setUint32(4, 36 + data, true); w(8, 'WAVE'); w(12, 'fmt ');
  buf.setUint32(16, 16, true); buf.setUint16(20, 1, true); buf.setUint16(22, 2, true);
  buf.setUint32(24, RATE, true); buf.setUint32(28, RATE * 4, true); buf.setUint16(32, 4, true); buf.setUint16(34, 16, true);
  w(36, 'data'); buf.setUint32(40, data, true);
  for (let i = 0; i < n; i++) {
    buf.setInt16(44 + i * 4, Math.max(-1, Math.min(1, L[i])) * 32767, true);
    buf.setInt16(46 + i * 4, Math.max(-1, Math.min(1, R[i])) * 32767, true);
  }
  return new Uint8Array(buf.buffer);
}

const SOUNDS = {
  ok: () => makeWav([{ f: 660, start: 0, dur: 0.15 }, { f: 990, start: 0.13, dur: 0.25 }], 0.45),
  warn: () => makeWav([0, 0.28, 0.56].map(s => ({ f: 330, start: s, dur: 0.2, vol: 0.6 })), 0.85),
  shot: () => makeWav([{ f: 1300, start: 0, dur: 0.06, vol: 0.4 }], 0.1),
  rec: () => makeWav([{ f: 880, start: 0, dur: 0.1, vol: 0.4 }], 0.15),
  notfound: () => makeWav([{ f: 220, start: 0, dur: 0.6, vol: 0.4 }], 0.65),
  left: () => makeWav([0, 0.3, 0.6, 0.9].map(s => ({ f: 880, start: s, dur: 0.14, pan: -1 })), 1.1),
  right: () => makeWav([0, 0.3, 0.6, 0.9].map(s => ({ f: 880, start: s, dur: 0.14, pan: 1 })), 1.1),
  center: () => makeWav([0, 0.15, 0.3, 0.45, 0.6].map(s => ({ f: 1040, start: s, dur: 0.1 })), 0.75),
};

function file(kind) {
  if (cache[kind]) return cache[kind];
  const f = new File(Paths.cache, `snd-${kind}.wav`);
  try { if (f.exists) f.delete(); } catch {}
  f.writeSync(SOUNDS[kind]());
  return (cache[kind] = f.uri);
}

// Дыбысты ойнатып, біткенше күтеді (сосын сөйлеу басталады)
export function play(kind) {
  return new Promise(resolve => {
    try {
      const uri = file(kind);
      if (!player) player = createAudioPlayer(uri); else player.replace(uri);
      player.seekTo(0).catch(() => {});
      player.play();
      const ms = { ok: 450, warn: 850, shot: 100, rec: 150, notfound: 650, left: 1100, right: 1100, center: 750 }[kind] || 300;
      setTimeout(resolve, ms);
    } catch { resolve(); }
  });
}

// Радар: зат қай жақта болса, сигнал сол құлақтан естіледі
export function radar(found, direction) {
  if (!found) return play('notfound');
  return play(direction === 'left' ? 'left' : direction === 'right' ? 'right' : 'center');
}
