{{flutter_js}}
{{flutter_build_config}}

// Flutter's generated worker no longer provides offline caching. Use the
// build's version only to select our worker/cache, not the generated worker.
const offlineVersion = {{flutter_service_worker_version}};
if (offlineVersion && "serviceWorker" in navigator) {
  const worker = new URL("offline_app_worker.js", document.baseURI);
  worker.searchParams.set("v", offlineVersion);
  navigator.serviceWorker.register(worker).then(() => navigator.serviceWorker.ready)
    .then((registration) => {
      const warmFonts = () => registration.active?.postMessage({
        type: "warm-public-fonts",
        urls: performance.getEntriesByType("resource")
          .map((entry) => entry.name)
          .filter((url) => url.startsWith("https://fonts.gstatic.com/s/")),
      });
      // A first visit may fetch fonts before the worker takes control.
      if (document.readyState === "complete") warmFonts();
      window.addEventListener("load", warmFonts, { once: true });
      setTimeout(warmFonts, 8000);
    }).catch(() => {
      // Normal online use remains possible in browsers without Cache Storage.
    });
}

_flutter.loader.load({ config: { canvasKitVariant: "full" } });
