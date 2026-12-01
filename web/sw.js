// Carwash — web/sw.js (service worker da versão web)
// Guarda os arquivos do app no aparelho para ele abrir mesmo sem internet.
// Estratégia "rede primeiro, cache como reserva": com internet sempre vem a versão nova.
// Tem o mesmo nome do sw.js da versão antiga (HTML/JS), então quem já tinha o app instalado é atualizado sozinho.
// Troque a versão (V) quando quiser forçar todos os aparelhos a limparem o cache.
const V = 'carwash-v9-flutter';
const BASICO = ['./', 'index.html', 'manifest.json', 'flutter_bootstrap.js', 'main.dart.js', 'icons/Icon-192.png'];

self.addEventListener('install', e => {
  self.skipWaiting();
  e.waitUntil(caches.open(V).then(c => c.addAll(BASICO)).catch(() => {}));
});

self.addEventListener('activate', e => {
  // apaga os caches antigos (inclusive os da versão HTML/JS: carwash-v1 ... carwash-v8)
  e.waitUntil(
    caches.keys()
      .then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', e => {
  const r = e.request;
  if (r.method !== 'GET') return;
  // mapa, fotos, Street View e Supabase vêm de outros sites: sempre pela rede
  if (new URL(r.url).origin !== self.location.origin) return;
  e.respondWith(
    fetch(r)
      .then(res => {
        if (res.ok) {
          const copia = res.clone();
          caches.open(V).then(c => c.put(r, copia));
        }
        return res;
      })
      .catch(() => caches.match(r).then(m => m || (r.mode === 'navigate' ? caches.match('index.html') : undefined)))
  );
});
