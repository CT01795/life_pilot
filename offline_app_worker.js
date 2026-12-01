"use strict";

const scope = new URL(self.registration.scope);
const version = new URL(self.location.href).searchParams.get("v");
const prefix = "life-pilot-offline:" + scope.pathname + ":";
const shellCache = prefix + "shell:" + version;
const fontCache = prefix + "public-fonts";
const shellUrl = new URL("index.html", scope).href;
const core = [
  "index.html", "flutter_bootstrap.js", "main.dart.js", "manifest.json",
  "canvaskit/canvaskit.js", "canvaskit/canvaskit.wasm",
  "assets/AssetManifest.bin", "assets/AssetManifest.bin.json",
  "assets/FontManifest.json", "assets/fonts/MaterialIcons-Regular.otf",
  "assets/fonts/fallback/Roboto-Regular.ttf",
  "assets/packages/cupertino_icons/assets/CupertinoIcons.ttf",
];

self.addEventListener("install", (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(shellCache);
    // Install atomically; keep the last working shell if a deployment is incomplete.
    await cache.addAll(core.map((path) => new Request(new URL(path, scope), { cache: "reload" })));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(prefix + "shell:") && key !== shellCache) {
        await caches.delete(key);
      }
    }
    await self.clients.claim();
  })());
});

function publicFont(url) {
  return url.origin === "https://fonts.gstatic.com" &&
    url.pathname.startsWith("/s/") && /\.(woff2?|ttf)$/.test(url.pathname);
}

function cacheable(response) {
  return response.ok && !response.redirected;
}

async function staticResource(request, name) {
  const cache = await caches.open(name);
  const existing = await cache.match(request);
  if (existing) return existing;
  const response = await fetch(request);
  if (cacheable(response)) await cache.put(request, response.clone());
  return response;
}

async function navigation(request) {
  try {
    return await fetch(request);
  } catch (_) {
    const cache = await caches.open(shellCache);
    return await cache.match(shellUrl) || Response.error();
  }
}

self.addEventListener("fetch", (event) => {
  if (event.request.method !== "GET") return;
  const url = new URL(event.request.url);
  if (publicFont(url)) {
    event.respondWith(staticResource(event.request, fontCache));
    return;
  }
  if (url.origin !== scope.origin || !url.pathname.startsWith(scope.pathname)) return;
  const relative = url.pathname.slice(scope.pathname.length);
  if (event.request.mode === "navigate" && (!relative || relative === "index.html")) {
    event.respondWith(navigation(event.request));
    return;
  }
  if (relative === "flutter_bootstrap.js" || relative === "main.dart.js") {
    event.respondWith((async () => {
      try {
        const response = await fetch(event.request);
        if (cacheable(response)) return response;
      } catch (_) { /* Offline: use the previously installed shell. */ }
      return await (await caches.open(shellCache)).match(event.request) || Response.error();
    })());
    return;
  }
  if (relative.startsWith("assets/") || relative.startsWith("canvaskit/") ||
      relative.startsWith("icons/") || relative === "manifest.json" || relative === "favicon.png") {
    event.respondWith(staticResource(event.request, shellCache));
  }
});

self.addEventListener("message", (event) => {
  if (event.data?.type !== "warm-public-fonts" || !Array.isArray(event.data.urls)) return;
  const fonts = event.data.urls.slice(0, 150).flatMap((raw) => {
    try {
      const url = new URL(raw);
      return publicFont(url) ? [url.href] : [];
    } catch (_) {
      return [];
    }
  });
  event.waitUntil(Promise.allSettled(fonts.map((url) =>
    staticResource(new Request(url, { mode: "cors", credentials: "omit" }), fontCache))));
});
