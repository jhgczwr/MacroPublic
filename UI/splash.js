"use strict";
(() => {
  const t0 = performance.now(), MIN = 1100, GO_MIN = 1400, FADE = 300, MAX = 20000;
  const diagMarks = { scriptStart: t0, fontsAt: 0, shownAt: 0 };
  const host = window.chrome && window.chrome.webview;
  const q = new URLSearchParams(location.search);
  const el = document.getElementById("splash");
  for (const [k, v] of [["bg", "--sp"], ["ink", "--sk"]])
    if (el && /^[0-9a-f]{6}$/i.test(q.get(k) || "")) el.style.setProperty(v, "#" + q.get(k));
  const post = (cmd) => { try { if (host) host.postMessage(JSON.stringify({ cmd })); } catch (e) {} };
  const ver = (v) => String(v == null ? "" : v).replace(/[^0-9.]/g, "");
  const NOTES = {
    check: () => "Checking for updates",
    latest: () => "Up to date",
    offline: () => "Couldn't check for updates",
    found: (v) => "Updating to v" + v + "…",
    failed: () => "Update didn't start · run Update.bat",
    skipped: (v) => "v" + v + " is out · run Update.bat",
    updated: () => "Updated",
    restarted: () => "Starting",
  };
  let ended = 0, goAt = 0, faded = false;
  const gone = () => { if (el && el.parentNode) el.remove(); post("splashGone"); };
  const fade = () => {
    if (faded) return;
    faded = true;
    window.splash.go();
    if (el) el.classList.add("out");
    setTimeout(gone, FADE + 30);
  };
  const fadeOnLanding = () => {
    let land = 0, prev = 0, dt = 1000 / 60;
    const step = (ts) => {
      if (faded) return;
      if (prev) dt = Math.min(50, Math.max(4, ts - prev));
      prev = ts;
      if (!land) {
        let a = null, tm = null;
        try {
          a = el.getAnimations({ subtree: true }).find((x) => x.animationName === "spHop");
          tm = a && a.playState === "running" ? a.effect.getComputedTiming() : null;
        } catch (e) {}
        if (!tm || tm.progress == null || !(tm.duration > 0)) return fade();
        const since = tm.progress * tm.duration / Math.abs(a.playbackRate || 1);
        const per = tm.duration / Math.abs(a.playbackRate || 1);
        land = since <= dt / 2 ? ts - since : ts + per - since;
        setTimeout(fade, land - ts + 250);
      }
      if (ts >= land - dt / 2) return fade();
      requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  };
  window.splash = {
    go() {
      if (el && !el.classList.contains("go")) {
        el.classList.add("go");
        goAt = performance.now();
      }
    },
    note(state, v) {
      const f = Object.prototype.hasOwnProperty.call(NOTES, state) ? NOTES[state] : null;
      const n = document.getElementById("spNote");
      if (f && n) n.textContent = f(ver(v));
    },
    end(force) {
      if (ended === 2 || (ended === 1 && !force)) return;
      ended = force ? 2 : 1;
      if (force) return void requestAnimationFrame(() => requestAnimationFrame(fade));
      setTimeout(() => {
        window.splash.go();
        const at = Math.max(t0 + MIN, goAt + GO_MIN);
        setTimeout(fadeOnLanding, Math.max(0, at - performance.now()));
      }, Math.max(0, MIN - (performance.now() - t0)));
    },
  };
  let seen = false;
  try { seen = sessionStorage.getItem("splashSeen") === "1"; } catch (e) {}
  if (!el || (navigator.webdriver && !q.has("splash")) || seen) {
    ended = 2;
    gone();
    return;
  }
  try { sessionStorage.setItem("splashSeen", "1"); } catch (e) {}
  const v = ver(q.get("v"));
  const sv = document.getElementById("spVer");
  if (sv) sv.textContent = v ? "v" + v + " · " : "";
  setTimeout(() => window.splash.end(1), MAX);
  const hopE = Number(q.get("hop"));
  if (q.has("hop") && isFinite(hopE) && hopE > 0) {
    try {
      el.classList.add("sync");
      const tl = (document.timeline && document.timeline.currentTime) ?? performance.now();
      const ph = (((performance.timeOrigin + tl - hopE) % MIN) + MIN) % MIN;
      const names = ["spHop", "spShadow", "spSway", "spFlapL", "spFlapR"];
      for (const a of el.getAnimations({ subtree: true }))
        if (names.includes(a.animationName)) a.startTime = tl - ph;
    } catch (e) {}
  }
  let shownAt = 0;
  const shown = () => {
    if (shownAt) return;
    shownAt = performance.now();
    diagMarks.shownAt = shownAt;
    post("splashShown");
    setTimeout(() => window.splash.go(), host ? 1500 : 0);
  };
  const fonts = document.fonts
    ? Promise.all([document.fonts.load('400 42px "Dela Gothic One"'), document.fonts.load('700 15px "Zen Kaku Gothic New"')])
    : Promise.resolve();
  fonts.catch(() => {}).then(() => { diagMarks.fontsAt = performance.now(); });
  fonts.catch(() => {}).then(() => requestAnimationFrame(() => requestAnimationFrame(shown)));
  setTimeout(shown, 1500);
  if (host) post("splash"); else window.splash.end();
  const diagSend = () => {
    try {
      const nav = performance.getEntriesByType("navigation")[0];
      const res = performance.getEntriesByType("resource").map((r) => [r.name, Math.round(r.startTime), Math.round(r.responseEnd)]);
      const paint = performance.getEntriesByType("paint").map((r) => [r.name, Math.round(r.startTime)]);
      if (host) host.postMessage(JSON.stringify({ cmd: "splashDiag", origin: performance.timeOrigin, nav: nav ? nav.toJSON() : null, paint, res, marks: diagMarks }));
    } catch (e) {}
  };
  if (document.readyState === "complete") setTimeout(diagSend, 50);
  else window.addEventListener("load", () => setTimeout(diagSend, 50), { once: true });
})();
