const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function createWorker() {
  const listeners = {};
  const stored = new Map();
  const core = [];
  const network = [];
  const origin = "https://example.test";
  const scope = origin + "/life_pilot/";
  let unreachable = false;
  vm.runInNewContext(
    fs.readFileSync(path.join(__dirname, "../web/offline_app_worker.js"), "utf8"),
    {
      URL, Request, Response, Promise,
      self: {
        registration: { scope },
        location: { href: scope + "offline_app_worker.js?v=123" },
        addEventListener(type, listener) { listeners[type] = listener; },
        skipWaiting: async () => {},
        clients: { claim: async () => {} },
      },
      caches: {
        async open() {
          return {
            async addAll(requests) {
              for (const request of requests) {
                core.push(request.url);
                stored.set(request.url, new Response(request.url));
              }
            },
            async match(request) { return stored.get(request.url || request); },
            async put(request, response) { stored.set(request.url, response); },
          };
        },
      },
      async fetch(request) {
        network.push(request.url);
        if (unreachable) throw new Error("disconnected");
        return new Response("online");
      },
    },
  );
  return {
    core, network, stored, scope,
    install() { let response; listeners.install({waitUntil(p) { response = p; }}); return response; },
    offline() { unreachable = true; },
    fetch(url, method = "GET", mode = "cors") {
      let response;
      listeners.fetch({request: {url, mode, method}, respondWith(p) { response = p; }});
      return response;
    },
  };
}

test("cold offline navigation and renderer load use the installed static cache", async () => {
  const worker = createWorker();
  await worker.install();
  assert(worker.core.includes(worker.scope + "main.dart.js"));
  assert(worker.core.includes(worker.scope + "canvaskit/canvaskit.wasm"));
  worker.offline();
  const entry = await worker.fetch(worker.scope + "?local=1", "GET", "navigate");
  assert.equal(await entry.text(), worker.scope + "index.html");
  const script = await worker.fetch(worker.scope + "main.dart.js");
  assert.equal(await script.text(), worker.scope + "main.dart.js");
});

test("auth, service data, writes and other sites are never intercepted", async () => {
  const worker = createWorker();
  await worker.install();
  for (const [url, method] of [
    [worker.scope + "auth/v1/user", "GET"],
    [worker.scope + "rest/v1/calendar_events", "GET"],
    [worker.scope + "assets/payload.json", "POST"],
    ["https://api.example.test/rest/v1/calendar_events", "GET"],
    ["https://other.test/missing", "GET"],
  ]) {
    assert.equal(worker.fetch(url, method), undefined);
  }
  assert.deepEqual(worker.network, []);
});
