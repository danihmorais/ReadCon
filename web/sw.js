const CACHE_PREFIX = 'readcon-pwa-';
const CACHE_NAME = CACHE_PREFIX + '__READCON_BUILD_VERSION__';
const SHELL = ['./', './index.html', './manifest.json', './flutter_bootstrap.js'];

let completed = 0;
let total = 0;
const progress = () => ({type: 'READCON_PROGRESS', completed, total});

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await cache.addAll(SHELL);

    const manifestResponse = await fetch('./precache_manifest.json', {
      cache: 'no-store',
    });
    if (!manifestResponse.ok) {
      throw new Error('Flutter precache manifest is unavailable.');
    }
    const manifest = await manifestResponse.json();
    const entries = Array.isArray(manifest) ? manifest : (manifest.entries || []);
    const urls = entries.filter(entry => entry.url)
      .map(entry => new URL(entry.url, self.registration.scope))
      .filter(url => url.origin === self.location.origin);
    total = urls.length;
    const clients = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    const notify = () => clients.forEach(client => client.postMessage(progress()));
    notify();
    await Promise.all(urls.map(async url => {
      const asset = await fetch(url, { cache: 'no-store' });
      if (!asset.ok) throw new Error('Missing ReadCon asset: ' + url.pathname);
      await cache.put(url, asset);
      completed++;
      notify();
    }));
  })());
});

self.addEventListener('message', (event) => {
  if (event.data?.type === 'READCON_STATUS') event.source?.postMessage(progress());
  if (event.data?.type === 'SKIP_WAITING') event.waitUntil(self.skipWaiting());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(
      keys
        .filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME)
        .map((key) => caches.delete(key)),
    );
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (url.pathname.endsWith('/drive-callback.html') ||
      url.pathname.endsWith('/onedrive-callback.html')) return;

  if (request.mode === 'navigate' && !url.pathname.endsWith('/notebook.html')) {
    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response.ok) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put('./index.html', response.clone());
        }
        return response;
      } catch (_) {
        return (await caches.match('./index.html')) || Response.error();
      }
    })());
    return;
  }

  event.respondWith((async () => {
    const cached = await caches.match(request);
    if (cached) return cached;
    try {
      const response = await fetch(request);
      if (response.ok && response.type === 'basic') {
        const cache = await caches.open(CACHE_NAME);
        await cache.put(request, response.clone());
      }
      return response;
    } catch (_) {
      return Response.error();
    }
  })());
});

self.addEventListener('notificationclick', event => {
  if (event.notification.tag !== 'readcon-study') return;
  event.notification.close();
  event.waitUntil((async () => {
    const tabs = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    const app = tabs.find(tab => tab.url.startsWith(self.registration.scope));
    return app ? app.focus() : self.clients.openWindow(self.registration.scope);
  })());
});
