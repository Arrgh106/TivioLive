// The inline <head> script, ported from Tivio (services/tivio/src/web/layout.rs, THEME_SCRIPT):
// applies a stored theme choice before the first paint (no flash of the wrong theme) and handles
// every element with data-theme-toggle. Same localStorage key as Tivio ("tivio-theme"); the choice itself
// is not shared, because localStorage is per origin (scheme, host and port) and the two apps run on
// different ones. Without a stored choice the system setting (prefers-color-scheme) applies.
export const THEME_SCRIPT = `(function () {
  var root = document.documentElement, key = "tivio-theme";
  try {
    var stored = localStorage.getItem(key);
    if (stored === "light" || stored === "dark") root.setAttribute("data-theme", stored);
  } catch (e) {}
  document.addEventListener("click", function (event) {
    var button = event.target.closest && event.target.closest("[data-theme-toggle]");
    if (!button) return;
    var current = root.getAttribute("data-theme") ||
      (window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
    var next = current === "dark" ? "light" : "dark";
    root.setAttribute("data-theme", next);
    try { localStorage.setItem(key, next); } catch (e) {}
  });
})();`;
