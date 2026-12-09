/* Peregrinos a Luján: abre sin conexión. Primero intenta la red (para tener siempre
   la meditación del día al día) y, si no hay señal, usa la última copia guardada. */
const CACHE = 'lujan-v1';
const BASE = ['./', 'index.html', 'manifest.webmanifest', 'icons/icon-192.png', 'icons/icon-512.png',
  'icons/apple-touch-icon.png', 'mapa-base.json', 'recorrido-chacabuco-lujan.gpx',
  'img/asuncion.jpg', 'img/castilla.jpg', 'img/jauregui.jpg', 'img/rawson.jpg', 'img/rivas.jpg'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(BASE)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const r = e.request;
  if (r.method !== 'GET') return;
  const u = new URL(r.url);
  const propio = u.origin === location.origin;
  const fuente = /fonts\.(googleapis|gstatic)\.com$/.test(u.hostname);
  if (!propio && !fuente) return;
  e.respondWith(
    fetch(r).then(res => {
      if (res && (res.ok || res.type === 'opaque')) {
        const copia = res.clone();
        caches.open(CACHE).then(c => c.put(r, copia));
      }
      return res;
    }).catch(() => caches.match(r, { ignoreSearch: true }).then(m => m || (r.mode === 'navigate' ? caches.match('index.html') : undefined)))
  );
});
