{{flutter_js}}
{{flutter_build_config}}

(async () => {
  if ("serviceWorker" in navigator) {
    const registrations = await navigator.serviceWorker.getRegistrations();
    await Promise.all(registrations.map((registration) => registration.unregister()));

    if (
      navigator.serviceWorker.controller &&
      sessionStorage.getItem("flutter-service-worker-cleared") !== "true"
    ) {
      sessionStorage.setItem("flutter-service-worker-cleared", "true");
      window.location.reload();
      return;
    }

    sessionStorage.removeItem("flutter-service-worker-cleared");
  }

  _flutter.loader.load();
})();
