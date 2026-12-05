/* MindZZ service worker. Шинэчлэх бүрт VERSION-ийг нэгээр нэмнэ. */
const CACHE_PREFIX = "mindzz-shell:" + self.registration.scope + ":";
const VERSION = CACHE_PREFIX + "4.45.3-dec05-audio-monthly1-expo2";   // ЭКСПО ҮЗҮҮЛЭН
const CORE = ["./", "./index.html", "./manifest.webmanifest", "./icons/icon-192.png", "./icons/icon-512.png",
  "./icons/icon-maskable-512.png", "./icons/apple-touch-icon.png", "./icons/favicon-32.png",
  "./fonts/lora-cyrillic-ext-wght-normal.woff2", "./fonts/lora-cyrillic-wght-normal.woff2", "./fonts/lora-latin-ext-wght-normal.woff2", "./fonts/lora-latin-wght-normal.woff2", "./fonts/manrope-cyrillic-ext-wght-normal.woff2", "./fonts/manrope-cyrillic-wght-normal.woff2", "./fonts/manrope-latin-ext-wght-normal.woff2", "./fonts/manrope-latin-wght-normal.woff2"];
const AUDIO = ["./audio/audio_manifest.json", "./audio/rain-soft.m4a", "./audio/ocean-waves.m4a",
  "./audio/forest-calm.m4a", "./audio/stream.m4a", "./audio/wind-soft.m4a", "./audio/fire-crackling.m4a"];
const shell = new URL("./index.html", self.registration.scope).href;
const start = new URL("./", self.registration.scope).href;
const assets = new Set(CORE.concat(AUDIO).map(path => new URL(path, self.registration.scope).href));

self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const cache = await caches.open(VERSION);
    // Always retrieve the new age gate, even if the server gives HTML a long cache lifetime.
    await cache.addAll([start, shell].map(url => new Request(url, {cache: "reload"})));
    // A missing font, icon, or sound must not leave an outdated app shell in control.
    await Promise.allSettled([...assets].filter(url => url !== start && url !== shell).map(url => cache.add(url)));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(CACHE_PREFIX) && key !== VERSION) await caches.delete(key);
      if (key === "mindzz-v4-24") {
        const old = await caches.open(key);
        for (const request of await old.keys()) {
          if (request.url.startsWith(self.registration.scope)) await old.delete(request);
        }
        if (!(await old.keys()).length) await caches.delete(key);
      }
    }
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", event => {
  const req = event.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  url.hash = "";
  if (req.mode === "navigate") url.search = "";
  if (!assets.has(url.href)) return;
  if (req.mode === "navigate" && (url.href === start || url.href === shell)) {
    event.respondWith(fetch(req, {cache: "no-cache"}).catch(async () => {
      return (await caches.match(shell, {cacheName: VERSION})) || Response.error();
    }));
    return;
  }
  event.respondWith(caches.match(req, {cacheName: VERSION}).then(hit => hit || fetch(req)));
});
