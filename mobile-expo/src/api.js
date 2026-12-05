// SeeForMe серверімен (FastAPI) жұмыс
let BASE = '';
export function setServer(url) { BASE = (url || '').trim().replace(/\/+$/, ''); }
export function getServer() { return BASE; }

function err(kind, message) { const e = new Error(message || kind); e.kind = kind; return e; }

async function post(path, form, timeout = 90000) {
  if (!BASE) throw err('server', 'no server');
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeout);
  try {
    const r = await fetch(`${BASE}/api/${path}`, { method: 'POST', body: form, signal: ctrl.signal });
    const j = await r.json().catch(() => ({}));
    if (!r.ok) throw err('server', j.detail || `HTTP ${r.status}`);
    return j;
  } catch (e) {
    if (e.kind) throw e;
    throw err('net', String(e.message || e));
  } finally { clearTimeout(timer); }
}

const file = (uri, name, type) => ({ uri, name, type });

// Ортақ өрістер: тіл, жылдамдық, серверден дайын дауыс керек пе
function common(f, s) {
  f.append('language', s.lang);
  f.append('speed', String(s.rate));
  f.append('speak', s.aiVoice ? 'true' : 'false');
}

// Режим бойынша суретті талдау
export async function analyze(mode, uri, s, { target = '', live = false } = {}) {
  const f = new FormData();
  f.append('image', file(uri, 'photo.jpg', 'image/jpeg'));
  common(f, s);
  f.append('live', live ? 'true' : 'false');
  if (mode.key === 'find_object') f.append('target', target);
  if (mode.key === 'translate') f.append('target_language', s.lang);
  if (mode.key === 'product' || mode.key === 'read_text') f.append('allergens', s.allergens || '');
  return post(mode.endpoint, f);
}

// Суретке сұрақ: «Бағасы қанша?»
export async function askAbout(uri, question, s) {
  const f = new FormData();
  f.append('image', file(uri, 'photo.jpg', 'image/jpeg'));
  f.append('question', question);
  common(f, s);
  return post('ask', f);
}

// Дауыстық команда → {action, mode, target, question, language, heard}
export async function voiceCommand(uri, hasPhoto) {
  const f = new FormData();
  f.append('audio', file(uri, 'command.m4a', 'audio/mp4'));
  f.append('has_photo', hasPhoto ? 'true' : 'false');
  return post('voice-command', f, 60000);
}

// Кез келген мәтінді табиғи дауысқа айналдыру → base64 MP3 немесе null
export async function tts(text, s) {
  try {
    const f = new FormData();
    f.append('text', text); f.append('language', s.lang); f.append('speed', String(s.rate));
    const j = await post('tts', f, 20000);
    return j.audio_base64 || null;
  } catch { return null; }
}

export async function health() {
  if (!BASE) return null;
  try {
    const ctrl = new AbortController();
    const t = setTimeout(() => ctrl.abort(), 5000);
    const r = await fetch(`${BASE}/api/health`, { signal: ctrl.signal });
    clearTimeout(t);
    return await r.json();
  } catch { return null; }
}
