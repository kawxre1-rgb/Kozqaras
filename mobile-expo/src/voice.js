// Дауыстап оқу: серверден келген табиғи дауыс (MP3, қазақша «Айгүл»), болмаса телефонның өз дауысы
import * as Speech from 'expo-speech';
import { createAudioPlayer, setAudioModeAsync } from 'expo-audio';
import { File, Paths } from 'expo-file-system';
import { tts } from './api';

const LOCALE = { kk: 'kk-KZ', ru: 'ru-RU', en: 'en-US' };
let player = null;
let n = 0;
const hasLang = {};

setAudioModeAsync({ playsInSilentMode: true }).catch(() => {});

function b64ToBytes(b64) {
  const bin = global.atob(b64);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

export function stop() {
  Speech.stop();
  try { player && player.pause(); } catch {}
}

async function phoneVoiceAvailable(lang) {
  try {
    const v = await Speech.getAvailableVoicesAsync();
    return v.some(x => (x.language || '').toLowerCase().startsWith(lang));
  } catch { return false; }
}

// Серверден келген MP3-ті бірден ойнату
export function playB64(b64) {
  if (!b64) return false;
  try {
    stop();
    const f = new File(Paths.cache, `voice-${++n % 4}.mp3`);
    try { if (f.exists) f.delete(); } catch {}
    f.writeSync(b64ToBytes(b64));
    if (!player) player = createAudioPlayer(f.uri); else player.replace(f.uri);
    player.play();
    return true;
  } catch { return false; }
}

// Телефонның өз дауысы. Қазақ дауысы жоқ болса, қазақша мәтінді орыс дауысы оқиды
export async function speakPhone(text, s) {
  if (!text) return;
  stop();
  if (hasLang[s.lang] === undefined) hasLang[s.lang] = await phoneVoiceAvailable(s.lang);
  const locale = hasLang[s.lang] ? LOCALE[s.lang] : s.lang === 'kk' ? 'ru-RU' : LOCALE[s.lang];
  Speech.speak(text, { language: locale, rate: s.rate });
}

// Интерфейс хабарламаларын айту: AI дауысы қосулы болса — серверден, әйтпесе телефоннан
export async function say(text, s) {
  if (!text) return;
  if (s.aiVoice) {
    const b64 = await tts(text, s);
    if (playB64(b64)) return;
  }
  speakPhone(text, s);
}

// Талдау нәтижесін айту: жауаппен бірге келген аудио бірден ойнатылады
export function sayResult(r, s) {
  if (s.aiVoice && playB64(r.audio_base64)) return;
  const text = r.warning && r.success ? `${r.warning}. ${r.result}` : r.result;
  speakPhone(text, s);
}
