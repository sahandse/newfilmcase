/* Filmcase static assets; catalog and account state always come from the API. */
const CACHE_NAME = 'filmcase-v4';
const STATIC_ASSETS = [
  './',
  'manifest.webmanifest',
  'assets/icon.svg',
  'assets/Vazirmatn.woff2',
  'assets/app.css',
  'assets/vispar-adapted.css',
  'assets/vispar-pages.css',
  'assets/minimal.css',
  'assets/app.js',
  'assets/ui.js',
  'assets/studio.js'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      return cache.addAll(STATIC_ASSETS).catch((err) => {
        console.warn('Filmcase SW install pre-cache notice:', err);
      });
    }).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) => {
      return Promise.all(
        keys.filter((key) => key.startsWith('filmcase-') && key !== CACHE_NAME).map((key) => caches.delete(key))
      );
    }).then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);

  // Never cache API calls, dynamic PHP endpoints, or range video requests
  if (
    event.request.method !== 'GET' ||
    url.origin !== self.location.origin ||
    ['video', 'audio'].includes(event.request.destination) ||
    url.pathname.endsWith('api.php') ||
    url.pathname.endsWith('install.php') ||
    url.pathname.endsWith('series-excel.php') ||
    event.request.headers.get('range')
  ) {
    return;
  }

  // Network-First for main page / navigation
  if (event.request.mode === 'navigate') {
    event.respondWith(
      fetch(event.request).catch(() => caches.match('./') || caches.match(event.request))
    );
    return;
  }

  // Restrict caching to static assets, never arbitrary dynamic responses.
  if (!/\.(?:js|css|woff2?|ttf|svg|png|jpe?g|webp|ico)$/i.test(url.pathname)) return;

  // Cache-First for versioned static assets
  event.respondWith(
    caches.match(event.request).then((cached) => {
      if (cached) return cached;
      return fetch(event.request).then((response) => {
        if (response.status === 200 && response.type === 'basic') {
          const clone = response.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(event.request, clone));
        }
        return response;
      });
    })
  );
});
