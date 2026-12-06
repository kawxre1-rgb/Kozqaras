// Kozqaras service worker: қосымшаны Android-та «орнатуға» мүмкіндік береді.
// AI сұраныстары (/api/) әрқашан интернет арқылы жүреді, ештеңе кэштелмейді.
const CACHE = 'kozqaras-v1';
const SHELL = ['/app/', '/manifest.webmanifest', '/icon-192.png', '/icon-512.png', '/emblem.webp'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).catch(() => {})); self.skipWaiting(); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k))))); self.clients.claim(); });
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.pathname.startsWith('/api/')) return;
  // Алдымен интернеттен (жаңа нұсқа), интернет болмаса — сақталған көшірме
  e.respondWith(fetch(e.request).then(r => { const c = r.clone(); caches.open(CACHE).then(x => x.put(e.request, c)).catch(() => {}); return r; })
    .catch(() => caches.match(e.request).then(r => r || caches.match('/app/'))));
});
