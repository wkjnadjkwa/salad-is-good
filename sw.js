// Hands the game its already unpacked files, so nothing has to be unpacked again. Touches nothing else.
const CACHE = "potato-boost-1", base = new URL("./", self.location).pathname;
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", e => {
  const u = new URL(e.request.url);
  if (u.origin !== self.location.origin || e.request.method !== "GET") return;
  const p = u.pathname.slice(base.length);
  if (p !== "play.html" && !p.startsWith("boost/")) return;
  e.respondWith(caches.open(CACHE).then(c => c.match(base + p)).then(r => r || (p === "play.html" ? fetch(e.request) : new Response("", { status: 404 }))));
});
