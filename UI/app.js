"use strict";

const host = window.chrome && window.chrome.webview;
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const send = (cmd, data = {}) => {
  const msg = JSON.stringify(Object.assign({ cmd }, data));
  if (host) host.postMessage(msg); else console.log("to AHK:", msg);
};
const icon = (name) => `<svg class="i" viewBox="0 0 24 24">${ICONS[name] || ""}</svg>`;
const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

const ACCENTS = [
  ["Starlight", "#4cc3fa", "#0369a1"], ["Petal", "#ff5d8f", "#c2185b"], ["Aurora", "#a98bfb", "#6d28d9"],
  ["Meadow", "#4fd980", "#15743a"], ["Ember", "#fdc02f", "#96500a"], ["Crimson", "#ff6b6b", "#be123c"],
];
const THEMES = [
  ["Paper", "#ffffff"], ["Cream", "#f8efda"], ["Newsprint", "#dfdbd0"], ["Fog", "#d6dbe2"], ["Sakura", "#fcdfe8"], ["Mint", "#d8eddf"],
  ["Lavender", "#e4def6"], ["Night", "#1b1c22"], ["Ink", "#000000"], ["Midnight", "#131b36"], ["Plum", "#29172e"],
];
const LOOK = { lookTheme: "Paper", lookPaper: "#efe3c8", accent: "Petal", lookAcc: "#ff8a3d", lookCorner: 0, lookLine: 1, lookFont: 0, lookDots: 0, lookStrip: 0 };
const OLD_ACCENTS = { Purple: "Starlight", Cyan: "Starlight", Pink: "Petal", Emerald: "Meadow", Amber: "Ember" };
const PAGES = [
  ["dash", "Dashboard", "layout-dashboard"], ["build", "Units", "swords"],
  ["spots", "Spots", "map-pin"], ["dungeon", "ModeConfig", "castle"], ["settings", "Settings", "settings"],
  ["custom", "Custom", "sparkles"], ["changelog", "Changelog", "file-text"],
];

let S = null;
let run = "idle";
let spotMap = "";
let total = 20;

function fillIcons(root = document) {
  $$("svg[data-icon]", root).forEach((s) => { s.setAttribute("viewBox", "0 0 24 24"); s.innerHTML = ICONS[s.dataset.icon] || ""; });
}

function buildRail() {
  const rail = $("#rail");
  const btn = (id, label) => `<button class="nav" data-page="${id}" aria-label="${label}">${label}</button>`;
  rail.innerHTML = PAGES.map((p) => btn(...p)).join("") + btn("look", "Look");
  $("#koma").innerHTML = window.KOMA || "";
  for (const id of ["#stepPane", "#areaPane"]) $(id).insertAdjacentHTML("afterbegin", window.PERCH || "");
  rail.addEventListener("click", (e) => { const b = e.target.closest(".nav"); if (b) showPage(b.dataset.page); });
}

function showPage(id) {
  $$(".nav").forEach((n) => n.classList.toggle("on", n.dataset.page === id));
  $$(".page").forEach((p) => p.classList.toggle("on", p.id === "p-" + id));
  try { localStorage.setItem("page", id); } catch (e) {}
  if (id === "spots") { send("spots", { map: spotMap }); send("spotDetect", { fresh: 1 }); }
  else spotViewClose();
  if (id === "dungeon" && S) renderCfg();
  if (S) ndWideAsk();
}

document.addEventListener("click", (e) => {
  const b = e.target.closest("[data-cmd]");
  if (!b) return;
  const cmd = b.dataset.cmd;
  if (cmd === "spotPick" && (spotMode || spotShot)) return spotMode === "pick" ? spotViewClose() : spotViewOpen("pick");
  if (["spotPick", "spotClear", "shotClear", "recordPlace", "recordWalk", "pickWalk", "testWalk", "clearWalk"].includes(cmd)) send(cmd, { map: spotMap });
  else send(cmd);
});

function dropMenu(box, open) {
  box = typeof box === "string" ? $(box) : box;
  if (!box) return;
  open = open === undefined ? !box.classList.contains("open") : !!open;
  box.classList.toggle("open", open);
  $(".mode-btn", box).setAttribute("aria-expanded", open);
  if (open) { const on = $(".mode-menu button.on", box); if (on) on.focus(); }
}
const modeMenu = (open) => dropMenu("#modePick", open);
$("#modeBtn").addEventListener("click", () => modeMenu());
$("#cfgBtn").addEventListener("click", () => dropMenu("#cfgPick"));
$("#unitsBtn").addEventListener("click", () => dropMenu("#unitsPick"));
document.addEventListener("click", (e) => $$(".mode-pick.open").forEach((b) => { if (!b.contains(e.target)) dropMenu(b, false); }));
document.addEventListener("keydown", (e) => {
  const open = $(".mode-pick.open");
  if (e.key !== "Escape" || !open) return;
  dropMenu(open, false); $(".mode-btn", open).focus();
});

$("#title").addEventListener("mousedown", (e) => {
  if (e.button === 0 && !e.target.closest("button")) send("drag");
});
document.addEventListener("contextmenu", (e) => { if (!e.target.closest("input, textarea")) e.preventDefault(); });

function setVal(key, value) {
  S.cfg[key] = value;
  send("set", { key, value });
}

function unitsLockState() {
  const steps = (S.cfg.build || []).some(isMoveStep), use = !!+S.cfg.useBuild;
  document.body.classList.toggle("build-on", use && steps);
  document.body.classList.toggle("build-empty", !(use && steps));
  $("#oldSlotsText").innerHTML = steps
    ? "<b>The build order is off.</b> The macro places your old unit slots instead. Switch it on to play the steps below."
    : "<b>No Place or Upgrade steps yet</b> for this team. Until you add some, the macro places your old unit slots.";
  $("#slotSteps").style.display = steps ? "none" : "";
  const flags = (S.cfg.slots || []).flatMap((x, n) => [+x.hill ? `slot ${n + 1} (Hill)` : "", +x.farm ? `slot ${n + 1} (Farm)` : ""]).filter(Boolean);
  $("#slotFlags").classList.toggle("show", flags.length > 0);
  $("#slotFlags span").innerHTML = `<b>Set on the old Units page:</b> every Place step uses it for ${esc(flags.join(", "))}.`;
}
$("#slotSteps").onclick = () => {
  const on = S.cfg.slots.map((x, n) => ({ ...x, n: n + 1 })).filter((x) => +x.on && +x.count > 0).sort((a, b) => a.prio - b.prio);
  if (!on.length) return toast("None of your old slots were on. Add a step below", "bad");
  const steps = on.map((x) => ({ kind: "place", slot: x.n, count: +x.count, up: 0, units: 0, hill: +x.hill ? 1 : 0, farm: +x.farm ? 1 : 0, near: 0, nearUnit: 1 }))
    .concat(on.filter((x) => +x.up).map((x) => ({ kind: "upgrade", slot: x.n, count: 1, up: +x.limit || -1, units: 0 })));
  S.cfg.build.unshift(...steps);
  send("build", { steps: S.cfg.build }); renderBuild(); buildOn();
  toast("Old slots turned into steps", "good");
};
$("#slotFlags button").onclick = () => {
  S.cfg.slots.forEach((x, n) => ["hill", "farm"].forEach((prop) => { if (+x[prop]) { x[prop] = 0; send("slot", { i: n + 1, prop, value: 0 }); } }));
  builderSlots(); renderBuild();
};

function buildOn() {
  if (+S.cfg.useBuild) return;
  setVal("useBuild", 1);
  $$('.toggle[data-key="useBuild"] .switch').forEach((s) => s.classList.add("on"));
  toast("Build order switched on", "good");
  unitsLockState();
}

const ORDER_MINS = [15, 30, 45, 60, 90, 120, 180, 240, 360, 480, 720];
const minsLabel = (m) => m < 60 ? m + " min" : (m % 60 ? (m / 60).toFixed(1) : m / 60) + " h";
function renderOrder() {
  const on = !!+S.cfg.orderOn, list = S.cfg.order || [];
  $("#orderSub").classList.toggle("open", on);
  const modes = MODES;
  const save = () => send("order", { list: S.cfg.order });
  $("#orderList").innerHTML = list.map((e, i) => {
    const mins = ORDER_MINS.includes(+e.mins) ? ORDER_MINS : [...ORDER_MINS, +e.mins].sort((a, b) => a - b);
    return `<div class="order-row" data-i="${i}"><span class="n">${i + 1}</span>
      <select class="m">${options(modes.map(modeLabel), Math.max(0, modes.indexOf(e.mode)))}</select>
      <select class="t">${options(mins.map(minsLabel), mins.indexOf(+e.mins))}</select>
      <button class="btn sm sq" title="Remove">${icon("x")}</button></div>`;
  }).join("") || `<div class="muted" style="font-size:12px">No modes yet: add the first one</div>`;
  $$("#orderList .order-row").forEach((r) => {
    const i = +r.dataset.i, e = list[i];
    const mins = ORDER_MINS.includes(+e.mins) ? ORDER_MINS : [...ORDER_MINS, +e.mins].sort((a, b) => a - b);
    $("select.m", r).onchange = (ev) => { e.mode = modes[+ev.target.value]; save(); };
    $("select.t", r).onchange = (ev) => { e.mins = mins[+ev.target.value]; save(); renderOrder(); };
    $("button", r).onclick = () => { list.splice(i, 1); save(); renderOrder(); };
  });
  $("#orderAdd").onclick = () => {
    if (list.length >= 20) return toast("20 modes at most", "bad");
    list.push({ mode: list.length ? (list[list.length - 1].mode === "Dungeon" ? "Fool's Hunt" : "Dungeon") : (S.cfg.mode || "Dungeon"), mins: 120 });
    S.cfg.order = list; save(); renderOrder();
  };
  const total = list.reduce((a, e) => a + +e.mins, 0);
  $("#orderTotal").textContent = list.length ? "Total " + minsLabel(total) : "";
}

function bindToggles() {
  $$(".toggle[data-key]").forEach((t) => {
    const sw = $(".switch", t), key = t.dataset.key;
    sw.classList.toggle("on", !!+S.cfg[key]);
    t.onclick = (e) => {
      e.preventDefault();
      const v = +S.cfg[key] ? 0 : 1;
      $$(`.toggle[data-key="${key}"] .switch`).forEach((s) => s.classList.toggle("on", !!v));
      setVal(key, v);
      if (key === "useBuild") unitsLockState();
      if (key === "orderOn") renderOrder();
      if (key === "ndOnlyWanted") renderTreasures();
      if (key === "ndLossLobby") $("#newDungeonsSteps").innerHTML = newDungeonsSteps();
      if (key === "nmAskStart") $("#nightmareSteps").innerHTML = nightmareSteps();
      if (key === "nmMySpots") renderNmSpotsEd();
      if (key === "lookAhead" || key === "lookAheadExp") lookAheadExpDim();
      if (key === "stopAfterDefeat") stopDefeatsDim();
      if (key === "camFine" || key === "camQuick") camFineDim();
    };
  });
  lookAheadExpDim();
  stopDefeatsDim();
}

function stopDefeatsDim() {
  const r = $("#stopDefeatsRow");
  if (r) r.classList.toggle("dim", !+S.cfg.stopAfterDefeat);
}

function lookAheadExpDim() {
  const t = $("#lookAheadExp");
  if (t) t.classList.toggle("dim", !+S.cfg.lookAhead);
  const r = $("#lookIgnoreRow");
  if (r) r.classList.toggle("dim", !+S.cfg.lookAhead || !+S.cfg.lookAheadExp);
}

const EXP_ROOMS = ["Rare_Chest", "Chest", "Shrine", "Hoard", "Shop", "Boss"];
function renderLookIgnore() {
  const el = $("#lookIgnore"); if (!el) return;
  const raw = S.cfg.lookAheadIgnore == null ? "Hoard,Shop,Boss" : String(S.cfg.lookAheadIgnore);
  const off = raw.split(",").filter((k) => EXP_ROOMS.includes(k));
  const name = (k) => (S.roomNames || [])[(S.roomKeys || []).indexOf(k)] || k.replace("_", " ");
  el.innerHTML = EXP_ROOMS.map((k) => `<button class="chip ${off.includes(k) ? "on" : ""}" data-k="${k}">${icon("ban")}${esc(name(k))}</button>`).join("");
  el.onclick = (e) => {
    const c = e.target.closest(".chip"); if (!c) return;
    const k = c.dataset.k, i = off.indexOf(k);
    if (i >= 0) off.splice(i, 1); else off.push(k);
    c.classList.toggle("on", i < 0);
    setVal("lookAheadIgnore", EXP_ROOMS.filter((x) => off.includes(x)).join(","));
  };
  lookAheadExpDim();
}

function seg(el, items, current, onPick) {
  el.innerHTML = items.map((t, i) => `<button class="${i === current ? "on" : ""}" data-i="${i}">${esc(t)}</button>`).join("");
  el.onclick = (e) => {
    const b = e.target.closest("button"); if (!b) return;
    $$("button", el).forEach((x) => x.classList.toggle("on", x === b));
    onPick(+b.dataset.i);
  };
}

function stepper(el, value, min, max, onChange, step = 1) {
  el.innerHTML = `<button aria-label="Less">${icon("minus")}</button><input type="text" inputmode="numeric" maxlength="${String(max).length + (min < 0 ? 1 : 0)}" value="${value}" aria-label="Value"><button aria-label="More">${icon("plus")}</button>`;
  const [dn, up] = $$("button", el), out = $("input", el);
  const set = (v) => { v = Math.max(min, Math.min(max, Math.round(v))); out.value = v; if (v === value) return; value = v; onChange(v); };
  dn.onclick = () => set(value - step);
  up.onclick = () => set(value + step);
  out.oninput = () => { out.value = out.value.replace(min < 0 ? /[^\d-]/g : /\D/g, ""); };
  const typed = () => { const v = parseInt(out.value, 10); if (isNaN(v)) out.value = value; else set(v); };
  out.onchange = typed;
  out.onblur = typed;
  out.onfocus = () => out.select();
  out.onkeydown = (e) => {
    if (e.key === "Enter") { typed(); out.blur(); }
    else if (e.key === "Escape") { out.value = value; out.blur(); }
    else if (e.key === "ArrowUp" || e.key === "ArrowDown") { e.preventDefault(); set(value + (e.key === "ArrowUp" ? step : -step)); out.select(); }
  };
}

const options = (list, sel) => list.map((t, i) => `<option value="${i}" ${i === sel ? "selected" : ""}>${esc(t)}</option>`).join("");

function sortable(list, onMove) {
  list._onMove = onMove;
  if (list._sortable) return;
  list._sortable = true;
  list.addEventListener("pointerdown", (e) => {
    if (e.button !== 0 || e.target.closest("button, select, .switch")) return;
    const item = e.target.closest(".item.drag, .acct.drag");
    if (!item || item.parentElement !== list) return;
    e.preventDefault();
    const rows = () => [...list.children].filter((c) => c.matches(".item, .acct"));
    const from = rows().indexOf(item), startY = e.clientY;
    let moving = false;
    const startX = e.clientX, grid = getComputedStyle(list).display === "grid";
    const move = (ev) => {
      if (!moving) { if (Math.abs(ev.clientY - startY) < 4 && !(grid && Math.abs(ev.clientX - startX) >= 4)) return; moving = true; item.classList.add("dragging"); list.classList.add("sorting"); }
      let before = null, inCol = false;
      const box = grid && list.getBoundingClientRect(), x = grid && Math.max(box.left + 4, Math.min(box.left + list.clientWidth - 4, ev.clientX));
      for (const o of rows()) {
        if (o === item) continue;
        const b = o.getBoundingClientRect();
        if (grid) {
          if (x < b.left - 3 || x > b.right + 3) { if (inCol) { before = o; break; } continue; }
          inCol = true;
        }
        if (ev.clientY < b.top + b.height / 2) { before = o; break; }
      }
      if (before !== item.nextElementSibling || (!before && list.lastElementChild !== item))
        before ? list.insertBefore(item, before) : list.appendChild(item);
      const lr = list.getBoundingClientRect();
      if (ev.clientY < lr.top + 24) list.scrollTop -= 10; else if (ev.clientY > lr.bottom - 24) list.scrollTop += 10;
    };
    const up = () => {
      document.removeEventListener("pointermove", move);
      document.removeEventListener("pointerup", up);
      if (!moving) return;
      item.classList.remove("dragging"); list.classList.remove("sorting");
      list._dragAt = Date.now();
      const to = rows().indexOf(item);
      if (to !== from) list._onMove(from, to);
    };
    document.addEventListener("pointermove", move);
    document.addEventListener("pointerup", up);
  });
}

function renderUnits() {
  builderSlots();
  seg($("#segPattern"), S.patterns, Math.max(0, S.patterns.indexOf(S.cfg.pattern)), (i) => { setVal("pattern", S.patterns[i]); renderGridEd(); });
  const PATTERN_TIPS = { Spiral: "Squares outward from the middle", Circle: "Rings around the middle", Grid: "A grid, nearest the middle first",
    Random: "Random spots around the middle", Line: "Rows, left to right: the middle row first, down to the bottom, then the rows above the middle. Farm units: from the top row down" };
  $$("#segPattern button").forEach((b) => b.title = PATTERN_TIPS[b.textContent] || "");
  seg($("#segRetries"), ["Few", "Normal", "Many", "Max"], S.cfg.retries - 1, (i) => setVal("retries", i + 1));
}

function teamEdit(open) {
  document.body.classList.toggle("team-edit", open);
  $("#teamEdit").setAttribute("aria-expanded", open);
}
$("#teamEdit").onclick = () => teamEdit(!document.body.classList.contains("team-edit"));
function renderTeams() {
  const T = S.teams && S.teams.list && S.teams.list.length ? S.teams : { list: [{ name: "Team 1" }], active: 1 };
  const act = +T.active || 1, cur = T.list[act - 1] || T.list[0];
  const tabs = T.list.map((t, i) => `<button class="tteam ${i + 1 === act ? "on" : ""}" data-t="${i + 1}">${esc(t.name)}</button>`).join("")
    + (T.list.length < 8 ? `<button class="tteam add" data-t="add" aria-label="Add a team" title="Add a team">${icon("plus")}</button>` : "");
  $$(".teamtabs").forEach((el) => {
    el.innerHTML = tabs;
    el.onclick = (e) => {
      const b = e.target.closest("[data-t]"); if (!b) return;
      if (b.dataset.t === "add") { send("teamAdd"); teamEdit(true); } else if (+b.dataset.t !== act) send("team", { i: +b.dataset.t });
    };
  });
  $$(".teamrow").forEach((row) => {
    row.innerHTML = `<span class="lbl">Name</span><input type="text" class="tname" maxlength="20" value="${esc(cur.name)}" aria-label="Team name">
      ${act > 1 ? `<button class="btn sm" data-k="del">${icon("trash-2")}Delete team</button>` : ""}`;
    row.onclick = (e) => { if (e.target.closest('button[data-k="del"]')) send("teamDel", { i: act }); };
    const nm = $(".tname", row);
    nm.onchange = () => { const v = nm.value.trim(); if (v && v !== cur.name) send("teamSet", { i: act, key: "name", value: v }); else nm.value = cur.name; };
    nm.onkeydown = (e) => { if (e.key === "Enter") nm.blur(); else if (e.key === "Escape") { nm.value = cur.name; nm.blur(); } };
  });
}

const isMoveStep = (st) => st.kind !== "ability" && st.kind !== "buff";
const isPair = (st) => st.kind === "erwin" || st.kind === "wenda";
const pairGap = (st) => +st.gap || 4, pairSecs = (st) => +st.secs || 30;
const pairTimes = (st) => pairGap(st) === 4 && pairSecs(st) === 30 ? "" : `, 2nd after ${pairGap(st)} s, 3rd after ${pairSecs(st)} s`;

const slotOf = (slot) => S && S.cfg.slots && S.cfg.slots[(+slot || 0) - 1];
const isHill = (slot) => { const s = slotOf(slot); return !!(s && +s.hill); };
const isFarm = (slot) => { const s = slotOf(slot); return !!(s && +s.farm); };
const stepHill = (st) => st.kind === "place" && (!!+st.hill || isHill(st.slot));
const stepFarm = (st) => st.kind === "place" && (!!+st.farm || isFarm(st.slot));
function builderSlots() {
  const sel = $("#bSlot");
  if (!sel || !S || !S.cfg.slots) return;
  const cur = sel.value ? +sel.value : 0;
  sel.innerHTML = options([1, 2, 3, 4, 5, 6].map((n) => "Slot " + n), cur);
  slotSeg();
}

const PRIOS = ["First", "Last", "Strongest", "Weakest", "Closest", "Farthest", "Flying", "Wall Breakers", "Bombers", "Spitters", "Shields"];
const prioChoices = () => isNightmare() ? [1, 3, 4, 5, 8, 9, 10, 11, 2, 6, 7] : [1, 2, 3, 4, 5, 6, 7];
const prioName = (n) => PRIOS[(+n || 1) - 1] || "First";
function stepText(st) {
  if (st.kind === "prio") return `Set slot ${st.slot}'s targeting to ${prioName(st.prio)}, ` + (+st.units ? `unit ${st.units} only` : "all units");
  if (st.kind === "auto" && +st.onSlot && +st.onAcc) return `Chrollo ability: slot ${st.slot} (${+st.units ? `unit ${st.units} only` : "all units"}), then click Account ${st.onAcc}'s slot ${st.onSlot} unit ${+st.onUnit || 1} (it stays on the map)` + (+st.rep ? `, again every ${+st.repSecs || 30} s until the round ends` : "");
  if (st.kind === "auto" && +st.onSlot) return `Chrollo ability: slot ${st.slot} (${+st.units ? `unit ${st.units} only` : "all units"}), then click slot ${st.onSlot}'s unit ${+st.onUnit || 1} (the game removes it)` + (+st.rep ? `, tries again every ${+st.repSecs || 30} s until it works` : "");
  if (st.kind === "auto" && +st.manual) return `Press E for slot ${st.slot}'s ability ${+st.count || 1} time${+st.count == 1 ? "" : "s"} (Manual), ` + (+st.units ? `unit ${st.units} only` : "all units") + (+st.rep ? `, again every ${+st.repSecs || 30} s until the round ends` : "");
  if (st.kind === "auto") return `Turn on slot ${st.slot}'s ability (Auto), ` + (+st.units ? `unit ${st.units} only` : "all units");
  if (st.kind === "wait") return `Wait ${st.count} second${st.count == 1 ? "" : "s"}`;
  if (st.kind === "hordes") return `Press ${+st.count === 3 ? "Yes" : "No"} next to Auto Hordes (Nightmare)`;
  if (st.kind === "walls") return "Walls on your Wall spots: " + (+st.rep ? `again every ${st.count} s until VICTORY / DEFEAT` : "once") + " (Nightmare)";
  if (st.kind === "charm") return `Charm ${st.slot}: ` + (+st.rep ? `click every ${st.count} s until VICTORY / DEFEAT` : "click once") + " (Nightmare)";
  if (st.kind === "yen") return `Wait until you have ${(+st.amount).toLocaleString("en-US")} yen`;
  if (isPair(st)) return `${st.kind === "wenda" ? "Wenda" : "Erwin"} buff: slot ${st.slot}, 4 copies as in the video` + pairTimes(st) + (st.up == -2 ? ", auto upgrade (the game's)" : st.up ? `, upgrade each ${st.up < 0 ? "to max" : st.up + (st.up == 1 ? " time" : " times")}` : "");
  if (st.kind === "buff") return `Buff rotation: slot ${st.slot}, ` + (+st.pairs ? `Erwin pairs (4 s apart, buff ${st.secs} s)` : `one copy every ${st.secs} s`);
  if (st.kind === "ability")
    return `Wave ${st.wave}: slot ${st.slot}'s ability, ${+st.units ? st.units + (st.units == 1 ? " unit" : " units") : "all units"}`
      + (+st.every < 0 ? ", switched to Auto from then" : +st.every ? `, again every ${st.every} wave${st.every == 1 ? "" : "s"}` : ", once");
  const up = st.up == -2 ? "auto upgrade (the game's)" : st.up < 0 ? "to max" : st.up + (st.up == 1 ? " time" : " times");
  if (st.kind === "place") return `Place slot ${st.slot} ×${st.count}` + (stepHill(st) ? (stepFarm(st) ? " on a hill, outside in" : " on a hill") : stepFarm(st) ? (S.cfg.pattern === "Line" ? " on the farm spots (top row down)" : " on the farm spots (outside in)") : "") + (+st.near ? ` near slot ${st.near}'s unit ${+st.nearUnit || 1}` : "") + (st.up == 0 ? "" : st.up == -2 ? `, ${up}` : `, upgrade each ${up}`);
  const n = +st.units || 0;
  if (st.up == -2) return (n ? `Upgrade ${n} unit${n == 1 ? "" : "s"} of slot ${st.slot}` : `Upgrade slot ${st.slot}`) + `: ${up}`;
  return n ? `Upgrade ${n} unit${n == 1 ? "" : "s"} of slot ${st.slot} ${up}` : `Upgrade slot ${st.slot} ${up}`;
}

const STEP_ICONS = { place: "map-pin", upgrade: "chevron-up", auto: "zap", ability: "zap", wait: "clock", yen: "hourglass", prio: "target", hordes: "swords", charm: "gem", walls: "shield" };
const stepIcon = (st) => STEP_ICONS[st.kind] || "sparkles";
function stepParts(st) {
  const who = +st.units ? `unit ${st.units}` : "all units", times = (n) => n + (n == 1 ? " time" : " times");
  const up = st.up == -2 ? "the game's auto upgrade" : st.up < 0 ? "to max" : times(st.up);
  if (st.kind === "place") return [`Place slot ${st.slot} ×${st.count}`, [
    st.up == 0 ? "" : st.up == -2 ? up : "upgrade each " + up,
    stepHill(st) ? "hill" : "", stepFarm(st) ? "farm spots" : "",
    +st.near ? `near slot ${st.near}'s unit ${+st.nearUnit || 1}` : ""]];
  if (st.kind === "upgrade") return [`Upgrade slot ${st.slot}`, [up, +st.units ? st.units + (+st.units === 1 ? " unit" : " units") : "all units"]];
  if (st.kind === "prio") return [`Target slot ${st.slot}`, [prioName(st.prio), who]];
  if (st.kind === "auto") {
    const secs = +st.repSecs || 30;
    if (+st.onSlot) return [`Chrollo slot ${st.slot}`, [+st.onAcc ? `on Account ${st.onAcc}'s slot ${st.onSlot} unit ${+st.onUnit || 1}` : `on slot ${st.onSlot}'s unit ${+st.onUnit || 1}`, who, +st.rep ? `${+st.onAcc ? "" : "retry "}every ${secs} s` : ""]];
    if (+st.manual) return [`Ability slot ${st.slot}`, ["press E " + times(+st.count || 1), who, +st.rep ? `every ${secs} s` : ""]];
    return [`Ability slot ${st.slot}`, ["Auto on", who]];
  }
  if (st.kind === "wait") return [stepText(st), []];
  if (st.kind === "hordes") return ["Auto Hordes", ["press " + (+st.count === 3 ? "Yes" : "No")]];
  if (st.kind === "charm") return [`Charm ${st.slot}`, [+st.rep ? `every ${st.count} s` : "once"]];
  if (st.kind === "walls") return ["Walls", ["on your Wall spots", +st.rep ? `every ${st.count} s` : "once"]];
  return [stepText(st), []];
}
const saveBuild = () => { send("build", { steps: S.cfg.build }); renderBuild(); };
function removeStep(i) {
  const list = S.cfg.build, st = list[i];
  list.splice(i, 1);
  if (i === bEdit) endEdit(false); else if (i < bEdit) bEdit--, editorHead();
  saveBuild();
  toast(`Step ${i + 1} removed`, "", "Undo", () => {
    if (S.cfg.build !== list) return toast("That build order isn't open anymore", "bad");
    const at = Math.min(i, list.length);
    list.splice(at, 0, st);
    if (bEdit >= at) bEdit++, editorHead();
    saveBuild();
  });
}
function copyStep(i) {
  S.cfg.build.splice(i + 1, 0, { ...S.cfg.build[i] });
  if (bEdit > i) bEdit++, editorHead();
  saveBuild();
}

function renderBuild() {
  const list = S.cfg.build;
  $("#stepTitle").textContent = "Build order";
  $("#stepCount").textContent = list.length ? list.length + (list.length === 1 ? " step" : " steps") : "";
  unitsLockState();
  const el = $("#steps");
  const tip = (st) => st.kind === "ability" ? "Fires at its wave, doesn't wait for the steps above"
    : st.kind === "buff" ? "From the slot's first copy down, doesn't wait for the steps above"
    : isPair(st) ? `Places the 4 ${st.kind === "wenda" ? "Wendas" : "Erwins"} in its turn, then keeps the 100% buff going all round` : "";
  if (bEdit >= list.length) endEdit(false);
  el.innerHTML = list.length ? list.map((st, i) => {
    const [name, more] = stepParts(st), info = more.filter(Boolean).join(" · ");
    return `
    <div class="item drag${i === bEdit ? " editing" : ""}" data-i="${i}" tabindex="0" title="${esc(stepText(st) + (tip(st) ? ". " + tip(st) : "") + (canEdit(st) ? ". Click to edit, drag to move" : ""))}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span><span class="kind">${icon(stepIcon(st))}</span><span class="txt">${esc(name)}${info ? `<small>${esc(info.charAt(0).toUpperCase() + info.slice(1))}</small>` : ""}</span>
      <span class="acts"><button data-a="copy" aria-label="Duplicate step ${i + 1}" title="Duplicate">${icon("copy")}</button><button class="del" data-a="del" aria-label="Remove step ${i + 1}" title="Remove">${icon("x")}</button></span>
    </div>`; }).join("")
    : '<div class="empty"><b>No steps yet</b>The macro plays your steps from top to bottom. Start with <b>Place</b> below.</div>';
  if (list.some(isMoveStep) && !list.some((st) => isMoveStep(st) && st.up)) el.innerHTML += '<div class="empty warn">Nothing gets upgraded with these steps. To upgrade units you already placed, add an <b>Upgrade</b> step.</div>';
  el.onclick = (e) => {
    const b = e.target.closest("button[data-a]");
    if (!b) {
      const it = e.target.closest(".item.drag");
      if (!it || Date.now() - (el._dragAt || 0) < 250) return;
      const i = +it.dataset.i;
      if (i === bEdit) return endEdit();
      return editStep(i);
    }
    const d = +b.closest(".item").dataset.i;
    if (b.dataset.a === "copy") copyStep(d); else removeStep(d);
  };
  el.onkeydown = (e) => {
    if (e.key === "Enter" && e.target.matches(".item.drag")) { e.preventDefault(); editStep(+e.target.dataset.i); }
  };
  sortable(el, (from, to) => {
    list.splice(to, 0, list.splice(from, 1)[0]);
    if (bEdit === from) bEdit = to; else if (from < bEdit && to >= bEdit) bEdit--; else if (from > bEdit && to <= bEdit && bEdit >= 0) bEdit++;
    editorHead(); saveBuild();
  });
}

let bEdit = -1, bOpen = false, bHow = 0, bRep = 0;
const KIND_IDS = { place: 0, upgrade: 1, auto: 2, wait: 6, prio: 7, hordes: 8, charm: 9, walls: 10 };
const canEdit = (st) => st.kind in KIND_IDS && (KIND_IDS[st.kind] < 8 || isNightmare());
function editorHead() {
  const edit = bEdit >= 0;
  $("#bEd").classList.toggle("open", bOpen);
  $("#bHead").textContent = edit ? "Edit step " + (bEdit + 1) : bOpen ? "New step" : "Add a step";
  $("#bCancel span").textContent = edit ? "Cancel" : "Close";
  $("#bAdd").innerHTML = edit ? icon("check") + "Save step" : icon("plus") + "Add step";
}
function endEdit(redraw = true) {
  bEdit = -1; bOpen = false;
  builderKinds();
  if (redraw) renderBuild();
}
const chipOn = (id, v) => { $(id).classList.toggle("on", !!v); $(id).setAttribute("aria-pressed", !!v); };
function editStep(i) {
  const st = S.cfg.build[i];
  if (!st) return;
  if (!canEdit(st)) return toast("This step can't be edited here. Remove it and add a new one", "bad");
  chipOn("#bHill", 0); chipOn("#bFarm", 0); bHow = 0; bRep = 0;
  const k = KIND_IDS[st.kind];
  if (k === 0) {
    chipOn("#bHill", +st.hill); chipOn("#bFarm", +st.farm);
    $("#bNear").value = +st.near || 0; $("#bNearUnit").value = (+st.nearUnit || 1) - 1;
  } else if (k === 2) {
    bHow = +st.onSlot ? 2 : +st.manual ? 1 : 0; bRep = +st.rep ? 1 : 0;
    accOptions(+st.onAcc || 0);
    if (+st.onSlot) { $("#bOnSlot").value = +st.onSlot; $("#bOnUnit").value = +st.onUnit || 1; }
    $("#bClicks").value = +st.count || 1; $("#bCharmSecs").value = +st.repSecs || 30;
  } else if (k === 6) $("#bWait").value = +st.count || 10;
  else if (k === 8) $("#bHordes").value = +st.count === 3 ? "3" : "1";
  else if (k === 9 || k === 10) {
    if (k === 9) $("#bCharm").value = +st.slot || 1;
    bRep = +st.rep ? 1 : 0; $("#bCharmSecs").value = +st.rep ? +st.count || 30 : 30;
  }
  bKind = k; bEdit = i; bOpen = true;
  builderKinds();
  $("#bSlot").value = Math.max(0, (+st.slot || 1) - 1);
  if (k === 0) { $("#bCount").value = Math.max(0, (+st.count || 1) - 1); $("#bUp").value = Math.max(0, S.upValues.indexOf(st.up)); }
  else if (k === 1) { $("#bCount").value = +st.units || 0; $("#bUp").value = Math.max(0, S.upValues.indexOf(st.up)); }
  else if (k === 2) $("#bCount").value = +st.units || 0;
  else if (k === 7) { $("#bCount").value = +st.units || 0; $("#bUp").value = +st.prio || 1; }
  slotSeg();
  renderBuild();
  $(`#steps .item[data-i="${i}"]`)?.scrollIntoView({ block: "nearest" });
}

let bKind = 0;
function builderKinds() {
  const ids = [0, 1, 2, 6, 7], names = ["Place", "Upgrade", "Ability", "Wait", "Target"];
  if (isNightmare()) { ids.push(8, 9, 10); names.push("Hordes", "Charm", "Walls"); }
  if (!ids.includes(bKind)) bKind = 0;
  const kinds = Object.keys(KIND_IDS);
  seg($("#bKind"), names, bOpen ? Math.max(0, ids.indexOf(bKind)) : -1, (i) => {
    if (!bOpen) { chipOn("#bHill", 0); chipOn("#bFarm", 0); bHow = 0; bRep = 0; $("#bNear").value = 0; }
    bKind = ids[i]; bOpen = true; builderState();
    const el = $("#steps");
    if (bEdit < 0) el.scrollTop = el.scrollHeight;
  });
  $$("#bKind button").forEach((b, i) => b.insertAdjacentHTML("afterbegin", icon(STEP_ICONS[kinds.find((k) => KIND_IDS[k] === ids[i])])));
  $("#bKind").classList.toggle("many", ids.length > 5);
  builderState();
}
function accOptions(cur = +$("#bOnAcc").value || 0) {
  const open = ((ramLast && ramLast.rows) || []).map((r) => +(/^Account (\d+)$/.exec(r.name) || [])[1] || 0);
  const most = Math.max(4, cur, ...open);
  $("#bOnAcc").innerHTML = '<option value="0">My unit</option>' + Array.from({ length: most }, (_, i) => `<option value="${i + 1}">Account ${i + 1}</option>`).join("");
  $("#bOnAcc").value = cur;
}
function slotSeg() {
  seg($("#bSlotSeg"), ["1", "2", "3", "4", "5", "6"], +$("#bSlot").value || 0, (i) => { $("#bSlot").value = i; });
  $$("#bSlotSeg button").forEach((b, i) => { b.title = "Slot " + (i + 1) + (isHill(i + 1) ? ", Hill" : "") + (isFarm(i + 1) ? ", Farm" : ""); });
}
function initBuilder() {
  builderKinds();
  $("#bSlot").innerHTML = options([1, 2, 3, 4, 5, 6].map((n) => "Slot " + n), 0);
  builderSlots();
  $("#bCount").innerHTML = options(Array.from({ length: S.maxCount || 6 }, (_, i) => String(i + 1)), 0);
  builderState();
  $("#bNear").innerHTML = options(["Anywhere", ...[1, 2, 3, 4, 5, 6].map((n) => "Near slot " + n)], 0);
  $("#bNearUnit").innerHTML = options(Array.from({ length: 6 }, (_, i) => "Unit " + (i + 1)), 0);
  $("#bNear").onchange = () => builderState(true);
  $$("#bHill, #bFarm").forEach((b) => b.onclick = () => chipOn("#" + b.id, !b.classList.contains("on")));
  accOptions(0);
  $("#bOnAcc").onfocus = () => accOptions();
  $("#bOnAcc").onchange = () => builderState(true);
  $("#bOnSlot").innerHTML = [1, 2, 3, 4, 5, 6].map((n) => `<option value="${n}">Slot ${n}</option>`).join("");
  $("#bOnUnit").innerHTML = Array.from({ length: S.maxCount || 6 }, (_, i) => `<option value="${i + 1}">Unit ${i + 1}</option>`).join("");
  $("#bCancel").onclick = () => endEdit();
  const add = (st) => {
    if (bEdit >= 0 && bEdit < S.cfg.build.length) {
      const n = bEdit + 1;
      S.cfg.build[bEdit] = st;
      endEdit(false);
      send("build", { steps: S.cfg.build }); renderBuild();
      if (isMoveStep(st)) buildOn();
      return toast("Step " + n + " saved");
    }
    S.cfg.build.push(st);
    send("build", { steps: S.cfg.build }); renderBuild();
    if (isMoveStep(st)) buildOn();
    const el = $("#steps"); el.scrollTop = el.scrollHeight;
  };
  $("#bAdd").onclick = () => {
    if (bKind === 7) {
      const p = +$("#bUp").value;
      add({ kind: "prio", slot: +$("#bSlot").value + 1, count: p, prio: p, up: 0, units: +$("#bCount").value });
      return;
    }
    if (bKind === 8) {
      add({ kind: "hordes", slot: 1, count: $("#bHordes").value === "3" ? 3 : 1, up: 0, units: 0 });
      return;
    }
    if (bKind === 9) {
      const rep = bRep, secs = Math.round(+$("#bCharmSecs").value || 0);
      if (rep && secs < 1) return toast("Type how many seconds between clicks", "bad");
      add({ kind: "charm", slot: +$("#bCharm").value || 1, count: rep ? Math.min(3600, secs) : 30, up: 0, units: 0, rep });
      return;
    }
    if (bKind === 10) {
      if (!nmSpotsGet().Wall.length) return toast("Pick some Wall spots first: ModeConfig > Nightmare > My defense spots", "bad");
      const rep = bRep, secs = Math.round(+$("#bCharmSecs").value || 0);
      if (rep && secs < 1) return toast("Type how many seconds between tries", "bad");
      add({ kind: "walls", slot: 1, count: rep ? Math.min(3600, secs) : 30, up: 0, units: 0, rep });
      return;
    }
    if (bKind === 6) {
      const secs = Math.round(+$("#bWait").value || 0);
      if (secs < 1) return toast("Type how many seconds to wait", "bad");
      add({ kind: "wait", slot: 1, count: Math.min(3600, secs), up: 0, units: 0 });
      return;
    }
    if (bKind === 2) {
      if (bHow === 2) {
        const slot = +$("#bSlot").value + 1, units = +$("#bCount").value, onSlot = +$("#bOnSlot").value || 1, onUnit = +$("#bOnUnit").value || 1, onAcc = +$("#bOnAcc").value || 0;
        if (!onAcc && slot === onSlot && units === onUnit) return toast("Chrollo can't be used on himself. Pick another unit to click", "bad");
        const rep = bRep, secs = Math.round(+$("#bCharmSecs").value || 0);
        if (rep && secs < 1) return toast("Type how many seconds between repeats", "bad");
        add({ kind: "auto", slot, count: 1, up: 0, units, manual: 1, rep, repSecs: rep ? Math.min(3600, secs) : 30, onSlot, onUnit, onAcc });
        if (onAcc && !+S.cfg.multiFarm) toast("Turn on Farm with all accounts (Custom > MultiAcc) for this step to work", "bad");
        return;
      }
      if (bHow === 1) {
        const n = Math.round(+$("#bClicks").value || 0);
        if (n < 1) return toast("Type how many times to click", "bad");
        const rep = bRep, secs = Math.round(+$("#bCharmSecs").value || 0);
        if (rep && secs < 1) return toast("Type how many seconds between repeats", "bad");
        add({ kind: "auto", slot: +$("#bSlot").value + 1, count: Math.min(999, n), up: 0, units: +$("#bCount").value, manual: 1, rep, repSecs: rep ? Math.min(3600, secs) : 30 });
        return;
      }
      add({ kind: "auto", slot: +$("#bSlot").value + 1, count: 1, up: 0, units: +$("#bCount").value });
      return;
    }
    const up = S.upValues[+$("#bUp").value];
    if (bKind === 1 && up === 0) return toast("Pick how many times to upgrade", "bad");
    const st = bKind ? { kind: "upgrade", slot: +$("#bSlot").value + 1, count: 1, up, units: +$("#bCount").value }
      : { kind: "place", slot: +$("#bSlot").value + 1, count: +$("#bCount").value + 1, up, units: 0, hill: $("#bHill").classList.contains("on") ? 1 : 0, farm: $("#bFarm").classList.contains("on") ? 1 : 0, near: +$("#bNear").value, nearUnit: +$("#bNearUnit").value + 1 };
    const before = S.cfg.build.findIndex((o, j) => j !== bEdit && o.kind === "place" && o.slot === st.slot);
    if (st.kind === "place" && before >= 0 && !st.near) {
      const upTxt = up == -2 ? "with the game's Auto" : up < 0 ? "to max" : up ? up + (up == 1 ? " time" : " times") : "";
      return modal(`Slot ${st.slot} is already placed`,
        `<p class="muted">Step ${before + 1} already places slot ${st.slot}. A Place step always puts down <b>new</b> units, so this adds ${st.count} more.` +
        (upTxt ? ` Did you mean to upgrade the ones you placed?</p>` : `</p>`),
        upTxt ? "Upgrade them " + upTxt : "Place more", () => add(upTxt ? { kind: "upgrade", slot: st.slot, count: 1, up } : st),
        upTxt ? "Place " + st.count + " more" : "Cancel", upTxt ? () => add(st) : null);
    }
    add(st);
  };
}
function builderState(keep = false) {
  const old = [$("#bCount").value, $("#bUp").value];
  const show = (sel, on) => $$(sel).forEach((e) => e.style.display = on ? "" : "none");
  const place = bKind === 0, abil = bKind === 2, prio = bKind === 7, unit = place || bKind === 1 || abil || prio;
  const mate = abil && bHow === 2 && +$("#bOnAcc").value > 0;
  const rpt = bKind === 9 || bKind === 10 || abil && bHow > 0, max = S.maxCount || 6;
  editorHead();
  show("#bSlotBox, #bCountBox", unit);
  show("#bUpBox", place || bKind === 1 || prio);
  show(".place-only", place);
  show(".near-only", place && +$("#bNear").value);
  show(".auto-only", abil);
  show(".manual-only", abil && bHow === 1);
  show(".chrollo-only", abil && bHow === 2);
  show(".wait-only", bKind === 6);
  show(".hordes-only", bKind === 8);
  show(".charm-only", bKind === 9);
  show(".walls-only", bKind === 10);
  show(".rep-only", rpt);
  show(".charm-rep", rpt && bRep);
  seg($("#bHow"), ["Auto", "Press E", "Chrollo"], bHow, (i) => { bHow = i; builderState(true); });
  const HOW_TIPS = ["Switches the ability to Auto in the unit's menu", "Opens the unit's menu and presses E (the ability) the number of times you set",
    "Opens Chrollo's menu, presses E, then clicks the placed unit you pick. The game removes your own unit when the ability is used on it, a teammate's stays. Choose Chrollo's slot above"];
  $$("#bHow button").forEach((b, i) => { b.title = HOW_TIPS[i]; });
  seg($("#bRepeat"), ["Once", "Every"], bRep, (i) => { bRep = i; builderState(true); });
  $("#bRepeat").title = mate ? "Every: uses it on that unit again every N seconds until the round ends. The build order goes on meanwhile"
    : abil && bHow === 2 ? "Every: if the ability doesn't work (on cooldown), tries again every N seconds until it does. The build order goes on meanwhile"
    : (bKind === 10 ? "Every: broken Walls get a new one every N seconds" : abil ? "Every: presses E again every N seconds" : "Every: clicks the charm again every N seconds") + " until the round ends. The build order goes on meanwhile";
  if (bKind === 10) { const n = nmSpotsGet().Wall.length; $("#bWallsInfo").textContent = n ? `On your ${n} Wall spot${n === 1 ? "" : "s"}` : "No Wall spots yet (ModeConfig > Nightmare > My defense spots)"; }
  $("#bCountCap").textContent = place ? "How many" : "Which units";
  $("#bUpCap").textContent = place ? "Upgrade each" : prio ? "Attack first" : "Upgrade";
  $("#bUp").innerHTML = prio ? prioChoices().map((n, i) => `<option value="${n}" ${i ? "" : "selected"}>${esc(PRIOS[n - 1])}</option>`).join("") : options(S.upNames, 0);
  $("#bUp").title = prio ? "What the unit attacks first: the light blue button in its menu" : "";
  $("#bCount").innerHTML = place ? options(Array.from({ length: max }, (_, i) => String(i + 1)), 0)
    : abil || prio ? options(["All units", ...Array.from({ length: max }, (_, i) => "Unit " + (i + 1) + (i ? "" : " (first placed)"))], 0)
    : options(["All units", ...Array.from({ length: max }, (_, i) => (i + 1) + (i ? " units" : " unit"))], 0);
  $("#bCount").title = place ? "How many to place" : prio ? "Which of that slot's units gets this targeting (counted in the order they were placed)"
    : abil && bHow === 2 ? "Which of Chrollo's units uses the ability. All units = the first one it works for" : abil ? "Which of that slot's units uses its ability (counted in the order they were placed)"
    : "How many of that slot's units: all, or only the first ones placed";
  if (keep) { $("#bCount").value = old[0]; $("#bUp").value = old[1]; }
}
function bigEditor(on) {
  document.body.classList.toggle("build-full", on);
  $("#bBig").innerHTML = on ? icon("check") + "Done" : icon("maximize") + "Bigger";
}
$("#bBig").onclick = () => bigEditor(!document.body.classList.contains("build-full"));

function renderSpotsPage() {
  $("#spotMap").innerHTML = S.maps.map((m) => `<option ${m === spotMap ? "selected" : ""}>${esc(m)}</option>`).join("");
  $("#spotMap").onchange = (e) => spotMapSet(e.target.value);
}

let spotShot = "", spotPts = [], spotMode = "";
const spotIdle = () => run === "idle" || run === "stopped";
function spotMapSet(name) {
  spotViewClose();
  spotMap = name; spotShot = ""; spotPts = [];
  $("#spotMap").value = name;
  spotThumbDraw();
  send("spots", { map: name });
}
function spotThumbDraw() {
  const b = $("#spotThumb"), img = $("img", b);
  b.classList.toggle("none", !spotShot);
  img.hidden = !spotShot; $("span", b).hidden = !!spotShot;
  if (spotShot) img.src = spotShot; else img.removeAttribute("src");
}
const spotBoxCss = (b) => `left:${b[0]}px;top:${b[1]}px;width:${b[2] - b[0]}px;height:${b[3] - b[1]}px`;
function spotDotsDraw() {
  $("#spotDots").innerHTML = spotPts.map((p, i) => p.length > 2
    ? `<div class="sbox" data-i="${i}" style="${spotBoxCss(p)}"><b>${i + 1}</b>${["nw", "ne", "sw", "se"].map((c) => `<u data-c="${c}"></u>`).join("")}</div>`
    : `<i data-i="${i}" style="left:${p[0]}px;top:${p[1]}px">${i + 1}</i>`).join("");
}
function spotBtnText() {
  const on = spotMode === "pick";
  $("#recMap span").textContent = on ? "Done" : "Choose on the map";
  $("#spotPickBtn span").textContent = on ? "Done" : "Pick spots or boxes";
}
function spotViewOpen(mode) {
  if (!spotShot) return toast(mode === "pick" ? "No picture of this map yet. Use Walk there and place, or Test the walk, to take one" : "No picture of this map yet. The macro takes one after its camera and walk", "bad");
  if (!spotIdle()) return toast("Stop the macro first", "bad");
  spotMode = mode;
  const v = $("#spotView");
  $("img", v).src = spotShot;
  v.classList.toggle("pick", mode === "pick");
  $("#spotTip").textContent = mode === "pick" ? "Click: add a spot. Drag: draw a box. Drag one to move it, right-click to remove it. Esc when you're done" : "Click to close. Press Pick spots or boxes to add some here";
  spotDotsDraw();
  v.hidden = false;
  spotBtnText();
  send("spotView", { on: 1 });
}
function spotViewHide() {
  spotMode = "";
  $("#spotView").hidden = true;
  spotBtnText();
}
function spotViewClose() {
  if (!spotMode) return;
  send("spotView", { on: 0 });
}
$("#spotThumb").onclick = () => spotMode ? spotViewClose() : spotViewOpen("view");
$("#recMap").onclick = () => spotMode === "pick" ? spotViewClose() : spotViewOpen("pick");
$("#spotView").addEventListener("click", (e) => {
  if (spotMode !== "pick") return spotViewClose();
  if (spotDragged || e.target.closest("#spotDots [data-i]")) return;
  const r = $("#spotView").getBoundingClientRect();
  send("spotAdd", { map: spotMap, x: Math.round(e.clientX - r.left), y: Math.round(e.clientY - r.top) });
});
let spotDrag = null, spotDragged = false;
function spotBoxDrag(g, dx, dy, w, h) {
  const b = g.from.slice(), fit = (v, max) => Math.round(Math.min(max, Math.max(0, v)));
  if (!g.c) {
    dx = Math.min(w - b[2], Math.max(-b[0], dx)); dy = Math.min(h - b[3], Math.max(-b[1], dy));
    return [b[0] + dx, b[1] + dy, b[2] + dx, b[3] + dy].map(Math.round);
  }
  const ix = g.c[1] === "w" ? 0 : 2, iy = g.c[0] === "n" ? 1 : 3;
  b[ix] = fit(b[ix] + dx, w); b[iy] = fit(b[iy] + dy, h);
  return [Math.min(b[0], b[2]), Math.min(b[1], b[3]), Math.max(b[0], b[2]), Math.max(b[1], b[3])];
}
$("#spotView").addEventListener("pointerdown", (e) => {
  spotDragged = false; spotDrag = null;
  if (spotMode !== "pick" || e.button) return;
  const d = e.target.closest("#spotDots [data-i]"), p = d && spotPts[+d.dataset.i], r = $("#spotView").getBoundingClientRect();
  if (!p || p.length > 2) {
    spotDrag = { d: p ? d : null, i: p ? +d.dataset.i : -1, c: p ? e.target.dataset.c || "" : "se", sx: e.clientX, sy: e.clientY, map: spotMap,
      from: p ? p.slice() : [e.clientX - r.left, e.clientY - r.top, e.clientX - r.left, e.clientY - r.top].map(Math.round) };
    (p ? d : $("#spotView")).setPointerCapture(e.pointerId);
    return;
  }
  spotDrag = { d, i: +d.dataset.i, sx: e.clientX, sy: e.clientY, px: p[0], py: p[1], x: p[0], y: p[1], map: spotMap };
  d.setPointerCapture(e.pointerId);
});
$("#spotView").addEventListener("pointermove", (e) => {
  const g = spotDrag;
  if (!g) return;
  if (!spotDragged && Math.hypot(e.clientX - g.sx, e.clientY - g.sy) < (g.from && g.i < 0 ? 8 : 3)) return;
  spotDragged = true;
  const r = $("#spotView").getBoundingClientRect();
  if (g.from) {
    g.box = spotBoxDrag(g, e.clientX - g.sx, e.clientY - g.sy, r.width - 1, r.height - 1);
    if (!g.d) { g.d = document.createElement("div"); g.d.className = "sbox"; $("#spotDots").append(g.d); }
    g.d.classList.add("drag");
    g.d.style.cssText = spotBoxCss(g.box);
    return;
  }
  g.x = Math.round(Math.min(r.width - 1, Math.max(0, g.px + e.clientX - g.sx)));
  g.y = Math.round(Math.min(r.height - 1, Math.max(0, g.py + e.clientY - g.sy)));
  g.d.classList.add("drag");
  g.d.style.left = g.x + "px"; g.d.style.top = g.y + "px";
});
$("#spotView").addEventListener("pointerup", () => {
  const g = spotDrag;
  spotDrag = null;
  if (!g || !spotDragged) return;
  g.d.classList.remove("drag");
  if (g.from) {
    const [x, y, x2, y2] = g.box;
    if (spotMode === "pick" && g.map === spotMap) send("spotBox", { map: g.map, i: g.i + 1, x, y, x2, y2 });
    return;
  }
  if (spotMode === "pick" && g.map === spotMap) send("spotSet", { map: g.map, i: g.i + 1, x: g.x, y: g.y });
});
$("#spotView").addEventListener("pointercancel", () => { spotDrag = null; spotDotsDraw(); });
$("#spotView").addEventListener("contextmenu", (e) => {
  e.preventDefault();
  const d = e.target.closest("#spotDots [data-i]");
  if (d && spotMode === "pick") send("spotEdit", { map: spotMap, i: +d.dataset.i + 1, a: "del" });
});
document.addEventListener("keydown", (e) => { if (e.key === "Escape") spotViewClose(); });
setInterval(() => {
  if (S && !spotMode && spotIdle() && !document.hidden && $(".page.on")?.id === "p-spots") send("spotDetect", { fresh: 0 });
}, 4000);

const MODES = ["Dungeon", "NewDungeons", "Infinity Castle", "Fool's Hunt", "Legend", "Infinite", "Raid", "Portal", "Misty Tower", "Nightmare"];
const isLegend = () => S.cfg.mode === "Legend";
const isInf = () => S.cfg.mode === "Infinite";
const isRaid = () => S.cfg.mode === "Raid";
const isPortal = () => S.cfg.mode === "Portal";
const isMistyTower = () => S.cfg.mode === "Misty Tower";
const isNightmare = () => S.cfg.mode === "Nightmare";
const isNewDungeons = () => S.cfg.mode === "NewDungeons";
const isIC = () => S.cfg.mode === "Infinity Castle";
const isFool = () => S.cfg.mode === "Fool's Hunt";
const modeLabel = (m) => m === "Fool's Hunt" ? "Summer Hunt" : m === "Portal" ? "Portals" : m;
const PORTAL_NAMES = ["Sky Portal", "Sky God's Portal", "Shibuya Portal"];
const portalWhat = () => (S.cfg.portalName || "any portal") + ((+S.cfg.portalTier || 1) > 1 ? " T" + S.cfg.portalTier + "+" : "");
function portalSteps() {
  const name = S.cfg.portalName ? `'${S.cfg.portalName}'` : "nothing (all portals)", t = +S.cfg.portalTier || 1;
  const pick = ["Portals tab", "search " + name, t > 1 ? `first T${t}+ card` : "first card"];
  const first = ["Lobby: green Items square", "Items", ...pick, "Use", "Open (Friends Only)", "Start", "load map + play"];
  const next = ["Pick Next Portal", ...pick, "Select", "load map + play", "repeat"];
  let n = 0;
  const li = (s) => `<li><b>${++n}</b>${esc(s)}</li>`;
  return first.map(li).join("") + `<li class="sep">After each round:</li>` + next.map(li).join("");
}
const ND_ROOMS = {
  "Normal Chest Room": "A chest, opened after the boss",
  "Battle Room": "Coins, and sometimes a treasure",
  "Shrine": "A treasure, a chest and luck for a curse. Rejects the curses on your list",
  "Floor Boss": "Goes to the next floor",
  "Vault": "Needs 2 keys. Hard. A treasure from your Vault list and a chest",
  "Key Room": "A Room Key for locked rooms",
  "Treasure Room": "A treasure for this run",
  "Coin Room": "Coins for the shop",
  "Star Room": "Pick a Mythic or Secret treasure without a fight, from your Vault list",
  "Lotus Garden": "Needs 2 keys. Hard boss that can drop Lotus Demon",
  "Secret Room": "Free: a key, coins, chest or treasure. 15% chance of a random curse",
  "Forge": "Hard. Upgrades a treasure for the season",
  "Cursed Room": "A rare chest, but you keep the curse. Skips the ones under Curses to avoid",
  "Shop": "Buys what is on your Shop list",
};
function ndRooms() {
  const list = String(S.cfg.ndRooms || "").split(",").map((r) => ({ off: r[0] === "-", name: r.replace(/^-/, "") })).filter((r) => ND_ROOMS[r.name]);
  for (const name of Object.keys(ND_ROOMS)) if (!list.some((r) => r.name === name)) list.push({ off: false, name });
  return list;
}
function renderNdRooms() {
  const el = $("#ndRooms"), list = ndRooms();
  const save = () => { setVal("ndRooms", list.map((r) => (r.off ? "-" : "") + r.name).join(",")); renderNdRooms(); };
  el.innerHTML = list.map((r, i) => `<div class="item drag tall ${r.off ? "dim" : ""}" data-i="${i}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span>
    <span class="txt">${esc(r.name)}<small>${esc(ND_ROOMS[r.name])}</small></span>
    <i class="switch ${r.off ? "" : "on"}" data-i="${i}" role="switch" aria-checked="${!r.off}" aria-label="Go to ${esc(r.name)}"></i></div>`).join("");
  el.onclick = (e) => { const sw = e.target.closest(".switch"); if (!sw) return; const r = list[+sw.dataset.i]; r.off = !r.off; save(); };
  sortable(el, (from, to) => { list.splice(to, 0, list.splice(from, 1)[0]); save(); });
}
function renderNdKeys() {
  const runPick = (v) => { setVal("ndRunPick", v); seg($("#segNdRun"), ["Keep Old", "Use New", "Stop"], v, runPick); };
  seg($("#segNdRun"), ["Keep Old", "Use New", "Stop"], Math.min(2, Math.max(0, +S.cfg.ndRunPick || 0)), runPick);
  stepper($("#ndKeyMin"), Math.min(20, Math.max(1, +S.cfg.ndKeyMin || 1)), 1, 20, (v) => setVal("ndKeyMin", v));
  const on = String(S.cfg.ndKeyRooms || "").split(",").filter(Boolean), el = $("#ndKeyRooms");
  el.innerHTML = Object.keys(ND_ROOMS).filter((n) => n !== "Floor Boss").map((n) => `<button class="chip ${on.includes(n) ? "on" : ""}" data-n="${esc(n)}" aria-pressed="${on.includes(n)}">${esc(n)}</button>`).join("");
  el.onclick = (e) => {
    const b = e.target.closest(".chip"); if (!b) return;
    const n = b.dataset.n;
    setVal("ndKeyRooms", (on.includes(n) ? on.filter((x) => x !== n) : [...on, n]).join(",")); renderNdKeys();
  };
}
const ND_SHOP = ["inverted_spear", "sacred_mirrorblade", "archmages_hat", "three_sword_set", "flash_beads", "heavens_disc", "idol_mic", "warlords_wheel", "philosophers_stone", "zodiac_keys", "cursed_finger", "shimmering_moon_fragment", "mist_katana", "bloodcurdling_katana", "wisteria_stinger", "engine_boots", "kanabo", "grimoire", "spirit_bow", "great_tomb_ring", "lucky_cat", "operating_room", "golden_fruit", "mana_staff", "ice_lily", "wish_plush", "perfect_soul_orb", "stolen_page", "periapt_of_sacrifice", "elf_staff", "power_scouter", "treasure_radar", "katana", "burning_horn", "ice_war_fan", "ninja_headband", "freezing_rapier", "devil_chainsaw", "yumi", "room_key", "kunai", "haori", "shuriken"];
const ND_VAULT = ND_SHOP.filter((id) => id !== "room_key");
function treasureOrder(key, ids, verb) {
  const el = $("#" + key), all = [...TREASURES, { name: "Room Key", effect: "Vault, Lotus Garden: 2. Others: 1", img: "room_key" }];
  const list = String(S.cfg[key] || "").split(",").map((r) => ({ off: r[0] === "-", id: r.replace(/^-/, "") })).filter((r) => ids.includes(r.id));
  for (const id of ids) if (!list.some((r) => r.id === id)) list.push({ off: false, id });
  const save = () => { setVal(key, list.map((r) => (r.off ? "-" : "") + r.id).join(",")); treasureOrder(key, ids, verb); };
  el.innerHTML = list.map((r, i) => {
    const t = all.find((x) => x.img === r.id);
    return `<div class="item drag tall treasure ${r.off ? "dim" : ""}" data-i="${i}" title="${esc(t.name + ": " + t.effect)}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span><img src="img/treasures/${t.img}.png" alt="">
    <span class="txt">${esc(t.name)}<small>${esc(t.effect)}</small></span>
    <i class="switch ${r.off ? "" : "on"}" data-i="${i}" role="switch" aria-checked="${!r.off}" aria-label="${verb} ${esc(t.name)}"></i></div>`;
  }).join("");
  el.onclick = (e) => { const sw = e.target.closest(".switch"); if (!sw) return; const r = list[+sw.dataset.i]; r.off = !r.off; save(); };
  sortable(el, (from, to) => { list.splice(to, 0, list.splice(from, 1)[0]); save(); });
}
function renderNdShop() {
  treasureOrder("ndShop", ND_SHOP, "Buy");
  treasureOrder("ndVault", ND_VAULT, "Pick");
}
const ND_CURSES = [
  { name: "Curse of Banishment", text: "Your last 3 unit slots are locked", img: "curse_banishment" },
  { name: "Curse of Warding", text: "Every room bans 3 more elements", img: "curse_warding" },
  { name: "Curse of Chaos", text: "Every enemy has 2 random modifiers", img: "curse_chaos" },
  { name: "Curse of Exhaustion", text: "Units you placed in a room you won can't be used in the next room", img: "curse_exhaustion" },
  { name: "Curse of Vitality", text: "3x Enemy Health, except Bosses", img: "curse_vitality" },
  { name: "Curse of Purity", text: "Traits don't work, but Boosted Elements are 2x as strong", img: "curse_purity" },
  { name: "Curse of Eruption", text: "+24 Explosive Deaths Range", img: "curse_eruption" },
  { name: "Curse of Vampirism", text: "+5% Enemy Regen, except Bosses", img: "curse_vampirism" },
  { name: "Curse of the Rift", text: "Enemies come out of a portal halfway down the path, but Bosses are slower", img: "curse_rift" },
  { name: "Curse of Vampire", text: "Enemies gain 50% regeneration", img: "curse_vampire" },
  { name: "Curse of Sky", text: "All enemies are soaring", img: "curse_sky" },
  { name: "Curse of Thief", text: "Steals 2 of your chests", img: "curse_thief" },
  { name: "Curse of Pallidification", text: "+80 Enemy Elemental Resistance", img: "curse_pallidification" },
];
const ND_ROOM_CURSES = [
  { name: "Curse of Isolation", text: "Units can't buff other units", img: "curse_isolation" },
  { name: "Curse of the Summoner", text: "Summons can't be created", img: "curse_summoner" },
  { name: "Curse of Adaptation", text: "Enemies are immune to Physical or Magic, random for each room", img: "curse_adaptation" },
  { name: "Curse of Burst", text: "Every enemy has Burst", img: "curse_burst" },
  { name: "Curse of Solitude", text: "You can only place 1 of each unit", img: "curse_solitude" },
  { name: "Curse of Shielding", text: "+5 Enemy Shields", img: "curse_shielding" },
  { name: "Curse of Flying", text: "Every enemy is Flying", img: "curse_flying" },
  { name: "Curse of Misfortune", text: "Units can't crit", img: "curse_misfortune" },
  { name: "Curse of Poverty", text: "You earn half the Yen from everything", img: "curse_poverty" },
  { name: "Curse of the Lost", text: "Every room but the boss shows as ? until you unlock or enter it", img: "curse_lost" },
  { name: "Curse of Confusion", text: "Your units attack random enemies", img: "curse_confusion" },
  { name: "Curse of Undeath", text: "Enemies revive once at half health", img: "curse_undeath" },
  { name: "Curse of Repulsion", text: "Units take up 3x as much space", img: "curse_repulsion" },
  { name: "Curse of Armor", text: "Every enemy is Armored", img: "curse_armor" },
  { name: "Curse of Health", text: "1.8x Enemy Health, except Bosses", img: "curse_health" },
  { name: "Curse of Resolve", text: "Enemies can't be stunned, frozen or knocked back", img: "curse_resolve" },
  { name: "Curse of Blindness", text: "You can't see what a treasure is until you own it", img: "curse_blindness" },
  { name: "Curse of Shopping", text: "Shop prices are doubled", img: "curse_shopping" },
  { name: "Curse of the Mage", text: "Magic damage is halved", img: "curse_mage" },
];
function curseList(key, curses, id, verb) {
  const list = String(S.cfg[key] || "").split(",").map((x) => x.trim()).filter(Boolean), same = (a, b) => a.toLowerCase() === b.toLowerCase();
  const save = (l) => { setVal(key, l.join(",")); curseList(key, curses, id, verb); };
  const known = curses.map((c) => ({ ...c, on: list.some((x) => same(x, c.name)) }));
  const own = list.filter((x) => !curses.some((c) => same(c.name, x)));
  const el = $(id);
  el.innerHTML = known.map((c) => `<div class="item tall treasure ${c.on ? "" : "dim"}"><img src="img/treasures/${c.img}.png" alt=""><span class="txt">${esc(c.name)}<small>${esc(c.text)}</small></span>
    <i class="switch ${c.on ? "on" : ""}" data-n="${esc(c.name)}" role="switch" aria-checked="${c.on}" aria-label="${verb} ${esc(c.name)}"></i></div>`).join("")
    + own.map((n) => `<div class="item"><span class="txt">${esc(n)}</span><span class="acts"><button class="del" data-n="${esc(n)}" aria-label="Remove ${esc(n)}">${icon("x")}</button></span></div>`).join("");
  el.onclick = (e) => {
    const b = e.target.closest(".switch, .del"); if (!b) return;
    const n = b.dataset.n;
    save(list.some((x) => same(x, n)) ? list.filter((x) => !same(x, n)) : [...list, n]);
  };
  const box = $(id + "Add");
  const add = () => {
    const n = box.value.replace(/[^A-Za-z' -]/g, "").replace(/\s+/g, " ").trim();
    if (n.replace(/[^A-Za-z]/g, "").length < 3) return;
    box.value = "";
    if (!list.some((x) => same(x, n))) save([...list, n]);
  };
  $(id + "AddBtn").onclick = add;
  box.onkeydown = (e) => { if (e.key === "Enter") add(); };
}
function renderNdHave() {
  const el = $("#ndHave"); if (!el) return;
  const same = (a, b) => a.toLowerCase() === b.toLowerCase(), names = (x) => String(x || "").split(",").map((n) => n.trim()).filter(Boolean);
  const have = names(S.cfg.ndHave), all = [...ND_ROOM_CURSES, ...ND_CURSES];
  for (const n of [...have, ...names(S.cfg.ndCurseAvoid), ...names(S.cfg.ndCurseReject)])
    if (!all.some((c) => same(c.name, n))) all.push({ name: n, text: "Added by you" });
  const save = (l) => { setVal("ndHave", l.join(",")); renderNdHave(); };
  el.innerHTML = all.map((c) => { const on = have.some((n) => same(n, c.name)); return `<button class="${on ? "on" : ""}" data-n="${esc(c.name)}" title="${esc(c.name + ": " + c.text)}" aria-pressed="${on}">${c.img ? `<img src="img/treasures/${c.img}.png" alt="">` : ""}<span>${esc(c.name.replace(/^Curse of (the )?/, ""))}</span></button>`; }).join("");
  el.onclick = (e) => {
    const b = e.target.closest("button"); if (!b) return;
    const n = b.dataset.n;
    save(have.some((x) => same(x, n)) ? have.filter((x) => !same(x, n)) : [...have, n]);
  };
  $("#ndHaveReset").onclick = () => save([]);
  $$(".nd-slots[data-slots]").forEach((sl) => {
    const key = sl.dataset.slots, slots = String(S.cfg[key] || "");
    sl.innerHTML = [1, 2, 3, 4, 5, 6].map((k) => `<button class="${slots.includes(k) ? "on" : ""}" data-k="${k}" aria-pressed="${slots.includes(k)}" aria-label="Don't place slot ${k}">${k}</button>`).join("");
    sl.onclick = (e) => {
      const b = e.target.closest("button"); if (!b) return;
      const k = b.dataset.k;
      setVal(key, slots.includes(k) ? slots.replace(k, "") : [...slots, k].sort().join("")); renderNdHave();
    };
  });
}
const ND_ELEMENTS = ["Fire", "Aqua", "Storm", "Air", "Rose", "Dark", "Light"];
let ndElemAt = 0;
function renderNdElems() {
  const el = $("#ndElemSlots"), pick = $("#ndElemPick"), have = String(S.cfg.ndSlotElems || "").split(",");
  const list = [0, 1, 2, 3, 4, 5].map((i) => (ND_ELEMENTS.includes(have[i]) ? have[i] : ""));
  const pic = (n) => `<img src="img/teamelements/${n.toLowerCase()}.png" alt="">`;
  el.innerHTML = list.map((n, i) => `<button class="${ndElemAt === i + 1 ? "on" : ""}" data-i="${i + 1}" aria-pressed="${ndElemAt === i + 1}" aria-label="Slot ${i + 1}: ${n || "no element"}"><b>${i + 1}</b>${n ? pic(n) : "<i>–</i>"}<small>${n || "None"}</small></button>`).join("");
  el.onclick = (e) => { const b = e.target.closest("button"); if (!b) return; ndElemAt = ndElemAt === +b.dataset.i ? 0 : +b.dataset.i; renderNdElems(); };
  const auto = $("#ndElemAuto");
  auto.onclick = () => { auto.disabled = true; send("ndElemDetect"); setTimeout(() => { auto.disabled = false; }, 8000); };
  pick.hidden = !ndElemAt;
  pick.innerHTML = ndElemAt ? `<span>Slot ${ndElemAt}</span>` + ["", ...ND_ELEMENTS].map((n) => `<button class="${list[ndElemAt - 1] === n ? "on" : ""}" data-n="${n}" title="${n || "None"}" aria-label="${n || "None"}">${n ? pic(n) : "<i>–</i>"}</button>`).join("") : "";
  pick.onclick = (e) => { const b = e.target.closest("button"); if (!b) return; list[ndElemAt - 1] = b.dataset.n; ndElemAt = 0; setVal("ndSlotElems", list.join(",")); renderNdElems(); };
}
function renderNdCurses() {
  renderNdHave();
  renderNdElems();
  curseList("ndCurseReject", ND_CURSES, "#ndCurse", "Reject");
  curseList("ndCurseAvoid", ND_ROOM_CURSES, "#ndAvoid", "Avoid");
}
function newDungeonsSteps() {
  return ["Lobby: Dungeon", "Enter Dungeon", "zoom the map out", "rest the mouse on the rooms to see what they are", "pick a room: the highest on your Room priority (ModeConfig)", "Battle (Reveal at a Crossroads, Unlock with a Room Key)", "Start Battle? Battle", "load map + play", "Next, Open Dungeon, back to step 4", +S.cfg.ndLossLobby ? "After a defeat: Return to lobby, back to step 1" : "After a defeat: Retry", "Vault and Star Room: pick from your Vault list", "Shop: buy from your list, Leave Shop", "Shrine: Reject or Accept from your curse list, unknown curses as you set", "After the Floor Boss: Open Later, Next Floor"]
    .map((s, i) => `<li><b>${i + 1}</b>${esc(s)}</li>`).join("");
}
function mistyTowerSteps() {
  const walk = ((+S.cfg.mtWalkMs || 2500) / 1000).toFixed(1);
  const first = ["Lobby: Play", "Pick Teleport: Misty Village", `hold W ${walk} s to Flutter`, "press E", "View Event Tower", "Start", "Play Here (if asked)", "Open (Friends Only)", "Start", "load map", "zoom in + drag camera down (no straightening)", "play"];
  const next = +S.cfg.mtLobby ? ["Return to lobby", "back to step 1"]
    : ["Next Floor (Retry after a defeat)", "load map + play", "repeat"];
  let n = 0;
  const li = (s) => `<li><b>${++n}</b>${esc(s)}</li>`;
  return first.map(li).join("") + `<li class="sep">After each round:</li>` + next.map(li).join("");
}
function nightmareSteps() {
  const surv = !!+S.cfg.nightmareKind, ask = !!+S.cfg.nmAskStart;
  const walk = +S.cfg.nmWalkMs || 0;
  const load = ["map loads", ...(walk ? [`walk forward (W ${(walk / 1000).toFixed(1)} s)`] : []), "zoom in + drag camera down", "teleport to spawn"];
  const play = (s) => [...load, ...(ask ? ["start vote gone: No (Auto Hordes)"] : []), s];
  const first = surv ? ["Play", "Survival Mode", "Host Lobby", "Start", ...play("play the round")]
    : ["Play", "Stadium Fight", "Climb Floor (the next floor)", "Start", ...play("play")];
  const next = surv ? ["click the popups away", "Replay (Victory or Defeat)", ...play("play"), "repeat"] : ["click the popups away", "Next Floor", ...play("play"), "repeat"];
  const way = ["Play", "Heaven's Stadium", "Go to Floor", "Public Lobby", "wait for the Stadium lobby"];
  let n = 0;
  const li = (s) => `<li><b>${++n}</b>${esc(s)}</li>`;
  return `<li class="sep">From the first lobby:</li>` + way.map(li).join("") + `<li class="sep">In the Stadium lobby:</li>` + first.map(li).join("") + (next.length ? `<li class="sep">After each round:</li>` + next.map(li).join("") : "");
}
function pickMode(i) {
  modeMenu(false);
  setVal("mode", MODES[i]);
  renderMode(); renderBuild(); renderCfg(); builderKinds(); if (run) setRun(run);
}
function renderMode() {
  const cur = Math.max(0, MODES.indexOf(S.cfg.mode || "Dungeon"));
  seg($("#segModeHome"), MODES.map(modeLabel), cur, pickMode);
  $("#modeCur").textContent = modeLabel(MODES[cur]);
  seg($("#segUnits"), MODES.map(modeLabel), cur, (i) => { dropMenu("#unitsPick", false); pickMode(i); });
  $("#unitsCur").textContent = modeLabel(MODES[cur]);
  const mb = $("#segModeHome");
  if (!mb.dataset.wheel) {
    mb.dataset.wheel = "1";
    mb.addEventListener("wheel", (e) => {
      if (mb.scrollWidth <= mb.clientWidth || Math.abs(e.deltaX) > Math.abs(e.deltaY)) return;
      e.preventDefault();
      mb.scrollLeft += e.deltaY;
    }, { passive: false });
  }
  requestAnimationFrame(() => {
    const on = $("button.on", mb);
    if (on && (on.offsetLeft < mb.scrollLeft || on.offsetLeft + on.offsetWidth > mb.scrollLeft + mb.clientWidth))
      mb.scrollLeft = on.offsetLeft - (mb.clientWidth - on.offsetWidth) / 2;
  });
  $("#modeSub").classList.toggle("open", isIC());
  $("#foolSub").classList.toggle("open", isFool());
  document.body.classList.toggle("fool-mode", isFool());
  $("#legendSub").classList.toggle("open", isLegend());
  $("#infSub").classList.toggle("open", isInf());
  $("#raidSub").classList.toggle("open", isRaid());
  $("#autoChallenge").classList.toggle("dim", isFool() || isNewDungeons());
  $("#portalSub").classList.toggle("open", isPortal());
  const pn = $("#portalName");
  $("#portalNames").innerHTML = PORTAL_NAMES.map((n) => `<option value="${esc(n)}"></option>`).join("");
  pn.value = S.cfg.portalName ?? "Sky Portal";
  pn.onchange = () => { setVal("portalName", pn.value.trim().slice(0, 40)); $("#portalSteps").innerHTML = portalSteps(); if (run) setRun(run); };
  stepper($("#portalTier"), Math.max(1, +S.cfg.portalTier || 1), 1, 15, (v) => { setVal("portalTier", v); $("#portalSteps").innerHTML = portalSteps(); if (run) setRun(run); });
  $("#portalSteps").innerHTML = portalSteps();
  $("#newDungeonsSub").classList.toggle("open", isNewDungeons());
  $("#newDungeonsSteps").innerHTML = newDungeonsSteps();
  $("#mistyTowerSub").classList.toggle("open", isMistyTower());
  seg($("#segMtEnd"), ["Next Floor / Retry", "Return to lobby"], +S.cfg.mtLobby ? 1 : 0, (i) => { setVal("mtLobby", i); $("#mistyTowerSteps").innerHTML = mistyTowerSteps(); });
  stepper($("#mtWalkMs"), Math.min(10000, Math.max(500, +S.cfg.mtWalkMs || 2500)), 500, 10000, (v) => { setVal("mtWalkMs", v); $("#mistyTowerSteps").innerHTML = mistyTowerSteps(); }, 100);
  $("#mistyTowerSteps").innerHTML = mistyTowerSteps();
  $("#nightmareSub").classList.toggle("open", isNightmare());
  document.body.classList.toggle("dungeon-mode", (S.cfg.mode || "Dungeon") === "Dungeon");
  document.body.classList.toggle("nightmare-mode", isNightmare());
  document.body.classList.toggle("portal-mode", isPortal());
  document.body.dataset.mode = S.cfg.mode || "Dungeon";
  const nmSurv = () => document.body.classList.toggle("nm-survival", isNightmare() && !!+S.cfg.nightmareKind);
  nmSurv();
  seg($("#segNightmareKind"), ["Stadium Fight", "Survival Mode"], +S.cfg.nightmareKind ? 1 : 0, (i) => { setVal("nightmareKind", i); nmSurv(); $("#nightmareSteps").innerHTML = nightmareSteps(); if (run) setRun(run); });
  $("#nightmareSteps").innerHTML = nightmareSteps();
  stepper($("#nmWalkMs"), Math.min(10000, Math.max(0, +S.cfg.nmWalkMs || 0)), 0, 10000, (v) => { setVal("nmWalkMs", v); $("#nightmareSteps").innerHTML = nightmareSteps(); }, 100);
  const lw = $("#legendWorld"), worlds = S.legendWorlds || ["Magic Hills (Elf Invasion)"];
  lw.innerHTML = options(worlds, Math.max(0, worlds.indexOf(S.cfg.legendWorld || worlds[0])));
  lw.onchange = () => { setVal("legendWorld", worlds[+lw.value]); if (run) setRun(run); };
  const ls = $("#legendStage"), stages = [1, 2, 3, 4, 5, 6].map((n) => "Stage " + n);
  ls.innerHTML = options(stages, Math.min(5, Math.max(0, (+S.cfg.legendStage || 1) - 1)));
  ls.onchange = () => { setVal("legendStage", +ls.value + 1); if (run) setRun(run); };
  const im = $("#infMap"), infMaps = S.infMaps || ["Planet Greenie"];
  im.innerHTML = options(infMaps, Math.max(0, infMaps.indexOf(S.cfg.infMap || "Planet Greenie")));
  im.onchange = () => { setVal("infMap", infMaps[+im.value]); if (run) setRun(run); };
  stepper($("#infStopWave"), +S.cfg.infStopWave || 0, 0, 999, (v) => setVal("infStopWave", v));
  const rw = $("#raidWorld"), raidWorlds = S.raidWorlds || ["Sacred Planet"];
  rw.innerHTML = options(raidWorlds, Math.max(0, raidWorlds.indexOf(S.cfg.raidWorld || "Sacred Planet")));
  rw.onchange = () => { setVal("raidWorld", raidWorlds[+rw.value]); if (run) setRun(run); };
  const ra = $("#raidAct"), acts = [1, 2, 3, 4, 5].map((n) => "Raid " + n);
  ra.innerHTML = options(acts, Math.min(4, Math.max(0, (+S.cfg.raidAct || 1) - 1)));
  ra.onchange = () => { setVal("raidAct", +ra.value + 1); if (run) setRun(run); };
  seg($("#segRaidJoin"), ["Play Here", "Find Match"], +S.cfg.raidMatch ? 1 : 0, (i) => setVal("raidMatch", i));
  seg($("#segFoolJoin"), ["Play Here", "Find Match"], +S.cfg.foolMatch ? 1 : 0, (i) => {
    setVal("foolMatch", i);
  });
  seg($("#segIcDiff"), ["Normal", "Hard"], +S.cfg.icHard ? 1 : 0, (i) => setVal("icHard", i));
  stepper($("#icStop"), +S.cfg.icStopFloors || 0, 0, 500, (v) => setVal("icStopFloors", v));
}

const TREASURES = [
  { name: "Inverted Spear", rarity: "Mythic", effect: "+555% True Damage", img: "inverted_spear" },
  { name: "Sacred Mirrorblade", rarity: "Secret", effect: "1 extra unit past each unit's limit", img: "sacred_mirrorblade" },
  { name: "Archmage's Hat", rarity: "Mythic", effect: "+150% Magic Damage", img: "archmages_hat" },
  { name: "Three-Sword Set", rarity: "Mythic", effect: "+30% Crit Chance, +75% Crit Damage", img: "three_sword_set" },
  { name: "Flash Beads", rarity: "Mythic", effect: "Crits plant a bomb (600% of the crit)", img: "flash_beads" },
  { name: "Heaven's Disc", rarity: "Mythic", effect: "-30% Attack Cooldown (max -60%)", img: "heavens_disc" },
  { name: "Idol Mic", rarity: "Mythic", effect: "-20% Place / Upgrade Cost (max -50%)", img: "idol_mic" },
  { name: "Warlord's Wheel", rarity: "Mythic", effect: "+120% for your most common element", img: "warlords_wheel" },
  { name: "Philosopher's Stone", rarity: "Mythic", effect: "Normal Chests become Rare Chests", img: "philosophers_stone" },
  { name: "Zodiac Keys", rarity: "Mythic", effect: "Get 5 room keys", img: "zodiac_keys" },
  { name: "Cursed Finger", rarity: "Mythic", effect: "+20% Attack for each curse you carry", img: "cursed_finger" },
  { name: "Shimmering Moon Fragment", rarity: "Mythic", effect: "+1 Star Remnant from each Chest", img: "shimmering_moon_fragment" },
  { name: "Mist Katana", rarity: "Legendary", effect: "+30% Attack", img: "mist_katana" },
  { name: "Bloodcurdling Katana", rarity: "Legendary", effect: "+15% Bleed (+75% if it Bleeds)", img: "bloodcurdling_katana" },
  { name: "Wisteria Stinger", rarity: "Legendary", effect: "+30% Poison (+250% if it Poisons)", img: "wisteria_stinger" },
  { name: "Engine Boots", rarity: "Legendary", effect: "-20% Attack Cooldown (max -60%)", img: "engine_boots" },
  { name: "Kanabo", rarity: "Legendary", effect: "+75% Physical Damage", img: "kanabo" },
  { name: "Grimoire", rarity: "Legendary", effect: "+75% Magic Damage", img: "grimoire" },
  { name: "Spirit Bow", rarity: "Legendary", effect: "+75% Range", img: "spirit_bow" },
  { name: "Great Tomb Ring", rarity: "Legendary", effect: "Summons +75% Health/Damage/Range", img: "great_tomb_ring" },
  { name: "Lucky Cat", rarity: "Legendary", effect: "+40% Luck (max +230%)", img: "lucky_cat" },
  { name: "Operating Room", rarity: "Legendary", effect: "First locked room on each floor is free", img: "operating_room" },
  { name: "Golden Fruit", rarity: "Legendary", effect: "-12% Place / Upgrade Cost (max -50%)", img: "golden_fruit" },
  { name: "Mana Staff", rarity: "Legendary", effect: "-30% Active Cooldown (max -60%)", img: "mana_staff" },
  { name: "Ice Lily", rarity: "Legendary", effect: "-18% Enemy Speed (max -50% in total)", img: "ice_lily" },
  { name: "Wish Plush", rarity: "Legendary", effect: "1 more treasure to choose from in Treasure Rooms, Vaults and Star Rooms", img: "wish_plush" },
  { name: "Perfect Soul Orb", rarity: "Secret", effect: "Treasures +1 rarity. Use it yourself", img: "perfect_soul_orb" },
  { name: "Stolen Page", rarity: "Secret", effect: "Copies a treasure twice. Use it yourself", img: "stolen_page" },
  { name: "Periapt of Sacrifice", rarity: "Secret", effect: "Swaps all treasures. Use it yourself", img: "periapt_of_sacrifice" },
  { name: "Elf Staff", rarity: "Epic", effect: "Hill units: +40% damage, +12% range", img: "elf_staff" },
  { name: "Power Scouter", rarity: "Epic", effect: "Boosted Elements are 40% stronger", img: "power_scouter" },
  { name: "Treasure Radar", rarity: "Epic", effect: "Shows what's in Vaults before you spend keys", img: "treasure_radar" },
  { name: "Katana", rarity: "Epic", effect: "+15% Attack", img: "katana" },
  { name: "Burning Horn", rarity: "Epic", effect: "Burns deal +60% to Bleeding enemies", img: "burning_horn" },
  { name: "Ice War Fan", rarity: "Epic", effect: "-10% Enemy Speed (max -50% in total)", img: "ice_war_fan" },
  { name: "Ninja Headband", rarity: "Epic", effect: "-10% Attack Cooldown (max -60%)", img: "ninja_headband" },
  { name: "Freezing Rapier", rarity: "Epic", effect: "Stunned, Frozen and Slowed enemies take +75% damage", img: "freezing_rapier" },
  { name: "Devil Chainsaw", rarity: "Epic", effect: "Bleeding enemies take +75% damage", img: "devil_chainsaw" },
  { name: "Yumi", rarity: "Epic", effect: "+20% Range", img: "yumi" },
  { name: "Kunai", rarity: "Rare", effect: "+8% Attack", img: "kunai" },
  { name: "Haori", rarity: "Rare", effect: "-5% Attack Cooldown (max -60%)", img: "haori" },
  { name: "Shuriken (name not seen yet)", rarity: "Rare", effect: "+15% Range", img: "shuriken" },
];
const REWARDS = [
  { name: "Random Treasure", kind: "Treasure", text: "Legendary, Mythic or Secret. In a Vault you pick 1 of 2 or 3", img: "random_treasure" },
  { name: "Normal Chest", kind: "Chest", text: "Opens after you beat the floor boss", img: "normal_chest" },
  { name: "Rare Chest", kind: "Chest", text: "Opens after you beat the floor boss. Better than a Normal Chest", img: "rare_chest" },
  { name: "Treasure Upgrade", kind: "Upgrade", text: "From a Forge. Pick 1 of 3 treasures to upgrade, 1 of them from your bag. Lasts the whole season", img: "treasure_upgrade" },
  { name: "Room Key", kind: "Key", text: "Vault and Lotus Garden need 2, other rooms 1", img: "room_key" },
  { name: "Coins", kind: "Currency", text: "Buys treasures and keys at Shops", img: "coins" },
  { name: "Luck", kind: "Luck", text: "Better chests and a higher chance at Lotus Demon. Each curse gives +20%", img: "luck" },
  { name: "Random Curse", kind: "Super Curse", text: "From a Shrine. You see the curse before you accept", img: "random_curse" },
];
function renderTreasures() {
  $("#rewardList").innerHTML = REWARDS.map((r) => `<div class="item tall treasure"><img src="img/treasures/${r.img}.png" alt="">
    <span class="txt">${esc(r.name)}<small>${esc(r.text)}</small></span><b>${r.kind}</b></div>`).join("");
  const only = !!+S.cfg.ndOnlyWanted, off = String(S.cfg.ndItemsOff || "").split(",").filter(Boolean);
  const el = $("#treasureList");
  el.innerHTML = TREASURES.map((t) => {
    const on = !off.includes(t.img);
    return `<div title="${esc(t.name + " (" + t.rarity + "): " + t.effect)}" class="item tall treasure ${only && !on ? "dim" : ""}" data-rarity="${t.rarity}"><img src="img/treasures/${t.img}.png" alt="">
    <span class="txt">${esc(t.name)}<small>${esc(t.effect)}</small></span><b>${t.rarity}</b>${only ? `<i class="switch ${on ? "on" : ""}" data-id="${t.img}" role="switch" aria-checked="${on}" aria-label="Want ${esc(t.name)}"></i>` : ""}</div>`;
  }).join("");
  el.onclick = (e) => {
    const sw = e.target.closest(".switch"); if (!sw) return;
    const id = sw.dataset.id;
    setVal("ndItemsOff", (off.includes(id) ? off.filter((x) => x !== id) : [...off, id]).join(",")); renderTreasures();
  };
}
const CFG_HAS = ["Dungeon", "NewDungeons", "Fool's Hunt", "Nightmare"];
const ND_TABS = ["Rooms & Curses", "Shop", "Vault", "Treasures", "Conditionals"];
let ndTab = 0, ndBig = false;
try { ndTab = Math.min(ND_TABS.length - 1, Math.max(0, +localStorage.getItem("ndPage") || 0)); } catch (e) { ndTab = 0; }
try { ndBig = localStorage.getItem("ndBig") === "1"; } catch (e) { ndBig = false; }
let ndWideWas = null;
function ndWideAsk() {
  const page = $("#p-dungeon"), want = page.classList.contains("on") && page.classList.contains("nd-big");
  if (want === ndWideWas) return;
  ndWideWas = want;
  send("ndWide", { on: want ? 1 : 0 });
}
function renderNdTab() {
  const on = isNewDungeons();
  seg($("#segNdTab"), ND_TABS, ndTab, (i) => { ndTab = i; try { localStorage.setItem("ndPage", i); } catch (e) { ndTab = i; } renderNdTab(); });
  $$("#p-dungeon [data-nd]").forEach((el) => el.classList.toggle("cfg-hide", !on || +el.dataset.nd !== ndTab));
  $("#p-dungeon").classList.toggle("nd-big", on && ndBig && ndTab > 0 && ndTab < 4);
  const b = $("#ndBigBtn");
  b.classList.toggle("cfg-hide", ndTab === 0 || ndTab === 4);
  b.innerHTML = icon(ndBig ? "x" : "maximize") + (ndBig ? "Make smaller" : "Make bigger");
  b.setAttribute("aria-pressed", ndBig);
  b.onclick = () => { ndBig = !ndBig; try { localStorage.setItem("ndBig", ndBig ? "1" : "0"); } catch (e) { b.blur(); } renderNdTab(); };
  ndWideAsk();
  for (const id of ["ndShop", "ndVault", "treasureList", "rewardList"]) { const el = $("#" + id); el.style.setProperty("--rows", Math.ceil(el.children.length / 2) || 1); el.style.setProperty("--rows3", Math.ceil(el.children.length / 3) || 1); }
}
function renderCfg() {
  if (!$("#segCfg") || !S) return;
  const i = Math.max(0, MODES.indexOf(S.cfg.mode || "Dungeon"));
  seg($("#segCfg"), MODES.map(modeLabel), i, (j) => { dropMenu("#cfgPick", false); pickMode(j); });
  $("#cfgCur").textContent = modeLabel(MODES[i]);
  renderNdRooms();
  renderNdKeys();
  renderNdShop();
  renderNdCurses();
  renderTreasures();
  const has = CFG_HAS.includes(MODES[i]);
  $$("#p-dungeon [data-cfg]").forEach((el) => el.classList.toggle("cfg-hide", el.dataset.cfg === "other" ? has : el.dataset.cfg !== MODES[i]));
  renderNdTab();
  $("#cfgEmptyTitle").textContent = `${modeLabel(MODES[i])} has no settings on this page`;
}

function renderDungeon() {
  $("#route").innerHTML = S.cfg.route.map((key, i) => `
    <div class="route"><span class="num">${i + 1}</span><select data-i="${i}">${options(S.roomNames, Math.max(0, S.roomKeys.indexOf(key)))}</select></div>`).join("");
  $$("#route select").forEach((sel) => sel.onchange = () => {
    const i = +sel.dataset.i; S.cfg.route[i] = S.roomKeys[+sel.value];
    send("route", { i: i + 1, key: S.cfg.route[i] });
  });
  renderMode();
  renderCurses();
  renderShop();
  renderLookIgnore();
  foolSortInit();
  renderFoolCards();
  renderCfg();
  stepper($("#skipWorst"), S.cfg.skipWorst, 0, S.curses.length, (v) => { setVal("skipWorst", v); renderCurses(); });
  stepper($("#stopDefeats"), +S.cfg.stopDefeats || 1, 1, 99, (v) => setVal("stopDefeats", v));
  const names = ["Burst", "Armor", "Chaos", "Vamparism", "Frenzy", "Eruption", "Vitality"];
  const chips = names.map((n) => `<button class="chip ${S.cfg.denyShrine[n] ? "on" : ""}" data-n="${n}" data-tip="${esc(SHRINE_INFO[n])}">${icon("ban")}${n}</button>`);
  chips.push(`<button class="chip ${S.cfg.denyUnknownShrine ? "on" : ""}" data-k="denyUnknownShrine" data-tip="A shrine whose curse the macro couldn't read">${icon("ban")}Unknown</button>`);
  chips.push(`<button class="chip ${S.cfg.denyAllShrines ? "on" : ""}" data-k="denyAllShrines" data-tip="Turn down every shrine, whatever its curse">${icon("ban")}Every shrine</button>`);
  $("#shrines").innerHTML = chips.join("");
  $("#shrines").onclick = (e) => {
    const c = e.target.closest(".chip"); if (!c) return;
    if (c.dataset.n) { const v = S.cfg.denyShrine[c.dataset.n] ? 0 : 1; S.cfg.denyShrine[c.dataset.n] = v; c.classList.toggle("on", !!v); send("deny", { name: c.dataset.n, value: v }); }
    else { const k = c.dataset.k, v = +S.cfg[k] ? 0 : 1; c.classList.toggle("on", !!v); setVal(k, v); }
  };
}

const SHOP_INFO = {
  "Philosophers Stone": "Turns all current chests into rare chests (rare)", "Mask of Riches": "-50% placement and upgrade cost (rare)",
  "Golden Mushroom": "-30% placement and upgrade cost", "Golden Branch": "-15% placement and upgrade cost",
  "Genie Lamp": "+100% chest luck (rare)", "Golden Fishhook": "+40% chest luck", "Fish Hook": "+20% chest luck (Fishhook)",
  "Shimmering Moon Fragment": "+1 star remnant for each chest you open (rare)", "Celestial Blade": "+777% true damage (rare)",
  "Archmage's Hat": "+250% magic damage (rare)", "Aures Maul": "Physical damage boost", "Magic Tome": "+100% magic damage",
  "Solar Cleaver": "+100% physical crit chance (rare)", "Mage Coat": "+50% magic damage", "Reaper Scythe": "+75% boss damage",
  "Glacial Axe": "-30% enemy speed", "Ninja Belt": "-12% attack cooldown", "Elf Bow": "+50% range", "Bow": "+20% range",
  "Headsplitter": "+75% physical damage", "Ice Dagger": "-20% enemy speed", "Dagger": "+15% attack",
  "Stormbringer": "-50% attack cooldown (rare, 1000 coins)", "Nimble Cloak": "-7% attack cooldown",
  "Axe": "+50% physical crit chance", "Longbow": "+30% range", "Scimitar": "+75% attack", "Sword": "+30% attack", "Speedy Boots": "-20% attack cooldown",
};
const SHOP_MAGIC = ["Archmage's Hat", "Magic Tome", "Mage Coat"], SHOP_PHYSICAL = ["Aures Maul", "Solar Cleaver", "Headsplitter", "Axe"];
const DMG = ["Magic", "Physical", "Both"];
function renderShop() {
  const list = S.cfg.shopRank || [], off = S.cfg.shopOff || (S.cfg.shopOff = {}), dmg = S.cfg.dmgType || "Both";
  [["#shopMin", "shopMinCoins"], ["#ndShopMin", "ndShopMin"], ["#hoardMax", "hoardMaxCoins"]].forEach(([id, key]) => {
    const box = $(id);
    if (document.activeElement !== box) box.value = Math.max(0, +S.cfg[key] || 0);
    box.onchange = () => {
      const v = Math.max(0, Math.min(99999, Math.round(+box.value || 0)));
      box.value = v;
      if (v !== (+S.cfg[key] || 0)) setVal(key, v);
    };
  });
  seg($("#segDmg"), DMG, Math.max(0, DMG.indexOf(dmg)), (i) => { S.cfg.dmgType = DMG[i]; send("set", { key: "dmgType", value: DMG[i] }); renderShop(); });
  const wrongType = (n) => (dmg === "Magic" && SHOP_PHYSICAL.includes(n)) || (dmg === "Physical" && SHOP_MAGIC.includes(n));
  const el = $("#shopList");
  el.innerHTML = list.map((n, i) => {
    const wrong = wrongType(n), on = !+off[n] && !wrong;
    return `<div class="item drag tall ${on ? "" : "dim"}" data-i="${i}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span>
      <span class="txt">${esc(n)}<small>${esc(wrong ? "Not your damage type" : SHOP_INFO[n] || "")}</small></span>
      <i class="switch ${on ? "on" : ""} ${wrong ? "locked" : ""}" data-n="${esc(n)}" role="switch" aria-checked="${on}" aria-label="Buy ${esc(n)}"></i></div>`;
  }).join("");
  el.onclick = (e) => {
    const sw = e.target.closest(".switch"); if (!sw || sw.classList.contains("locked")) return;
    const n = sw.dataset.n, v = +off[n] ? 0 : 1;
    off[n] = v; send("shopOff", { name: n, value: v }); renderShop();
  };
  sortable(el, (from, to) => { list.splice(to, 0, list.splice(from, 1)[0]); send("shopRank", { list }); renderShop(); });
}

const FOOL_DB = [
  ["shield1", "Enemy Shield I", "Enemy", 30, "+3 enemy shield"],
  ["shield2", "Enemy Shield II", "Enemy", 70, "+6 enemy shield, +25% secret drop rate"],
  ["shield3", "Enemy Shield III", "Enemy", 150, "Even more enemy shield, +50% secret drop rate", 1],
  ["regen1", "Enemy Regen I", "Enemy", 30, "+0.5% enemy regen"],
  ["regen2", "Enemy Regen II", "Enemy", 70, "More enemy regen, +25% secret drop rate"],
  ["regen3", "Enemy Regen III", "Enemy", 150, "Even more enemy regen, +50% secret drop rate", 1],
  ["health1", "Enemy Health I", "Enemy", 30, "+50% enemy health"],
  ["health2", "Enemy Health II", "Enemy", 70, "+80% enemy health, +25% secret drop rate"],
  ["health3", "Enemy Health III", "Enemy", 150, "+200% enemy health, +50% secret drop rate"],
  ["speed1", "Enemy Speed I", "Enemy", 30, "+25% enemy speed"],
  ["speed2", "Enemy Speed II", "Enemy", 70, "+50% enemy speed, +25% secret drop rate"],
  ["speed3", "Enemy Speed III", "Enemy", 150, "+100% enemy speed, +50% secret drop rate"],
  ["resistant1", "Resistant Enemies I", "Enemy", 30, "+50 enemy physical AND magic resist"],
  ["resistant2", "Resistant Enemies II", "Enemy", 70, "+100 enemy physical AND magic resist"],
  ["resistant3", "Resistant Enemies III", "Enemy", 150, "+200 enemy physical AND magic resist, +50% secret drop rate"],
  ["spellproof1", "Spellproof Enemies I", "Enemy", 30, "+75 enemy magic resist"],
  ["plated1", "Plated Enemies I", "Enemy", 30, "+75 enemy physical resist"],
  ["plated2", "Plated Enemies II", "Enemy", 70, "+150 enemy physical resist"],
  ["explosive1", "Explosive Deaths I", "Enemy", 30, "Enemies explode when they die (+6 range)"],
  ["explosive2", "Explosive Deaths II", "Enemy", 70, "Enemies explode when they die (+12 range), +25% secret drop rate"],
  ["explosive3", "Explosive Deaths III", "Enemy", 150, "Enemies explode when they die (bigger range), +50% secret drop rate", 1],
  ["randomcurse1", "Random Curses I", "Enemy", 70, "Gain 2 random tier 1 curses, +25% secret drop rate"],
  ["randomcurse2", "Random Curses II", "Enemy", 150, "Gain 2 random tier 2 curses, +50% secret drop rate"],
  ["boss", "Boss Damage", "Enemy", 30, "Bosses get stronger", 1],
  ["yen1", "Yen I", "Buff", 0, "+3000 yen right away"],
  ["yen2", "Yen II", "Buff", 0, "+6000 yen right away"],
  ["attack1", "Attack I", "Buff", 0, "+12% attack for your units"],
  ["attack2", "Attack II", "Buff", 0, "+25% attack for your units"],
  ["attack3", "Attack III", "Buff", 0, "+40% attack for your units"],
  ["range1", "Range I", "Buff", 0, "+15% range for your units"],
  ["range2", "Range II", "Buff", 0, "+25% range for your units"],
  ["cooldown1", "Cooldown I", "Buff", 0, "-5% cooldown for your units"],
  ["cooldown2", "Cooldown II", "Buff", 0, "-10% cooldown for your units", 1],
  ["cooldown3", "Cooldown III", "Buff", 0, "-15% cooldown for your units"],
  ["activecd2", "Active Cooldown II", "Buff", 0, "-30% active ability cooldown"],
  ["doubleatk", "Double Attack, Half Range", "Buff", 0, "Doubles your attack, halves your range"],
  ["whiteout", "Whiteout", "Blizzard", 100, "+50% enemy health, -15% range"],
  ["permafrost", "Permafrost", "Blizzard", 50, "+3 enemy shield"],
  ["bonfire", "Bonfire", "Blizzard", 0, "+75% fire damage taken by enemies"],
  ["icebreaker", "Ice Breaker", "Blizzard", 0, "+50% boss damage"],
  ["hailstorm", "Hailstorm", "Blizzard", 50, "Not on a screenshot yet: values are a guess", 1],
  ["frostbite", "Frostbite", "Blizzard", 50, "Not on a screenshot yet: values are a guess", 1],
  ["dispel", "Dispel", "Magical", 0, "-110 enemy physical resist"],
  ["arcanestorm", "Arcane Storm", "Magical", 100, "+50% enemy health, +150 enemy physical resist"],
  ["arcaneward", "Arcane Ward", "Magical", 50, "+75 enemy physical resist"],
  ["leyline", "Leyline", "Magical", 0, "-15% cooldown for your units"],
  ["manasurge", "Mana Surge", "Magical", 0, "+40% magic damage taken by enemies"],
  ["manashield", "Mana Shield", "Magical", 50, "+3 enemy shield"],
  ["tidalsurge", "Tidal Surge", "Flooded", 50, "+50% burst enemy speed"],
  ["risingtide", "Rising Tide", "Flooded", 50, "+50% enemy health"],
  ["salvage", "Salvage", "Flooded", 0, "+6000 yen"],
  ["lowtide", "Low Tide", "Flooded", 0, "-25% enemy speed"],
  ["tsunami", "Tsunami", "Flooded", 100, "+50% enemy speed, +50% enemy health"],
  ["sandarmor", "Sand Armor", "Sandstorm", 50, "+3 enemy shield"],
  ["sandblast", "Sandblast", "Sandstorm", 0, "+40% physical damage taken by enemies"],
  ["buriedtreasure", "Buried Treasure", "Sandstorm", 0, "+6000 yen"],
  ["clearskies", "Clear Skies", "Sandstorm", 0, "-55 enemy magic resist"],
  ["dustdevil", "Dust Devil", "Sandstorm", 50, "+40 enemy magic resist"],
  ["haboob", "Haboob", "Sandstorm", 100, "+50% enemy health, +75 enemy physical resist"],
  ["rainbarrel", "Rain Barrel", "Rainy", 0, "+6000 yen"],
  ["washout", "Washout", "Rainy", 50, "+50% enemy health"],
  ["flashflood", "Flash Flood", "Rainy", 50, "+25% enemy speed"],
  ["mud", "Mud", "Rainy", 0, "-25% enemy speed"],
  ["torrent", "Torrent", "Rainy", 100, "+50% enemy speed, +50% enemy health"],
  ["gale", "Gale", "Windy", 50, "+15% enemy flying chance"],
  ["updraft", "Updraft", "Windy", 50, "+25% flyers soaring"],
  ["grounded", "Grounded", "Windy", 0, "-20% enemy flying chance"],
  ["cyclone", "Cyclone", "Windy", 100, "+30% enemy flying chance, +25% enemy speed"],
  ["crosswind", "Crosswind", "Windy", 50, "+15% cooldown for your units"],
  ["phoenix", "Phoenix", "Inferno", 100, "+50% enemy health, +25% enemy speed"],
  ["cinders", "Cinders", "Inferno", 0, "+50% boss damage"],
  ["firebreak", "Firebreak", "Inferno", 0, "-30% enemy speed"],
  ["heatwave", "Heatwave", "Inferno", 50, "+25% enemy speed"],
  ["scorch", "Scorch", "Inferno", 50, "+15% cooldown for your units"],
  ["thunderhead", "Thunderhead", "Stormy", 50, "-15% range for your units"],
  ["squall", "Squall", "Stormy", 50, "+25% enemy speed"],
  ["eyestorm", "Eye of the Storm", "Stormy", 0, "+25% range for your units"],
  ["supercell", "Supercell", "Stormy", 100, "+50% enemy health, -15% range"],
  ["conductor", "Conductor", "Stormy", 0, "+75% storm damage taken by enemies"],
  ["lightningrod", "Lightning Rod", "Stormy", 0, "-50% lightning strikes"],
  ["wishingstar", "Wishing Star", "Starfall", 0, "+100% star golem chance"],
  ["stardust", "Stardust", "Starfall", 0, "+6000 yen"],
  ["starforged", "Starforged", "Starfall", 50, "+50% secret drop rate, +50% enemy health"],
  ["doomsday", "Doomsday", "Starfall", 100, "+100% secret drop rate, +100% enemy health"],
  ["cosmicrays", "Cosmic Rays", "Starfall", 50, "+15% cooldown for your units"],
];
const FOOL_CATS = ["Enemy", "Buff", "Blizzard", "Flooded", "Inferno", "Magical", "Rainy", "Sandstorm", "Starfall", "Stormy", "Windy"];
const FOOL_CAT_NAMES = { Enemy: "Enemy cards", Buff: "Your buffs" };
const FOOL_INFO = Object.fromEntries(FOOL_DB.map(([k, n, c, p, e, g]) => [k, { name: n, cat: c, pearls: p, info: e, guess: !!g }]));
const foolBase = (k) => FOOL_INFO[k].name.replace(/\s+(I|II|III)$/, "");
const foolLvl = (k) => { const m = FOOL_INFO[k].name.match(/\s(I{1,3})$/); return m ? m[1].length : 0; };
const foolCmp = (a, b) => FOOL_CATS.indexOf(FOOL_INFO[a].cat) - FOOL_CATS.indexOf(FOOL_INFO[b].cat) || FOOL_INFO[b].pearls - FOOL_INFO[a].pearls
  || foolBase(a).localeCompare(foolBase(b)) || foolLvl(b) - foolLvl(a);
const FOOL_DEFAULT = FOOL_DB.map((r) => r[0]).sort(foolCmp);
function foolFix(list) {
  const out = [], legacy = { shield: ["shield3", "shield2", "shield1"], regen: ["regen3", "regen2", "regen1"], health: ["health3", "health2", "health1"], speed: ["speed3", "speed2", "speed1"],
    yen: ["yen2", "yen1"], range: ["range2", "range1"], cooldown: ["cooldown3", "cooldown2", "cooldown1"], attack: ["attack3", "attack2", "attack1"], slow: ["firebreak"],
    explosive: ["explosive3", "explosive2", "explosive1"], resistant: ["resistant3", "resistant2", "resistant1"], spellproof: ["spellproof1"], plated: ["plated2", "plated1"] };
  for (const k of list || []) for (const v of FOOL_INFO[k] ? [k] : legacy[k] || []) if (!out.includes(v)) out.push(v);
  for (const k of FOOL_DEFAULT) if (!out.includes(k)) out.push(k);
  return out;
}
let foolFilter = "All";
function foolSave(list) { S.cfg.foolCards = list; send("foolCards", { list }); renderFoolCards(); }
function renderFoolCards() {
  const el = $("#foolCards");
  if (!el) return;
  const list = (S.cfg.foolCards = foolFix(S.cfg.foolCards));
  const shown = list.map((k, i) => [k, i]).filter(([k]) => foolFilter === "All" || FOOL_INFO[k].cat === foolFilter);
  el.innerHTML = shown.map(([k, i]) => {
    const c = FOOL_INFO[k], pr = c.pearls ? `<span class="pearl" data-tip="SummerPearls this card gives">+${c.pearls}%</span>` : `<span class="pearl none" data-tip="No SummerPearls">0%</span>`;
    return `<div class="item drag tall" data-i="${i}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span>
      <span class="txt">${esc(c.name)}<small>${esc(c.info)}${c.guess ? " (guess)" : ""}</small></span>
      <span class="ctag cat-${c.cat}">${esc(FOOL_CAT_NAMES[c.cat] || c.cat)}</span>${pr}</div>`;
  }).join("");
  const bar = $("#foolFilter");
  if (bar && !bar._on) {
    bar._on = true;
    bar.innerHTML = ["All", ...FOOL_CATS].map((c) => `<button class="chip" data-c="${c}">${esc(FOOL_CAT_NAMES[c] || c)}</button>`).join("");
    bar.addEventListener("click", (e) => { const b = e.target.closest(".chip"); if (!b) return; foolFilter = b.dataset.c; renderFoolCards(); });
  }
  if (bar) bar.querySelectorAll(".chip").forEach((b) => b.classList.toggle("on", b.dataset.c === foolFilter));
  const all = foolFilter === "All";
  el.classList.toggle("filtered", !all);
  if (all) sortable(el, (from, to) => { const l = S.cfg.foolCards; l.splice(to, 0, l.splice(from, 1)[0]); foolSave(l); });
  else el._onMove = () => renderFoolCards();
}
function foolSortInit() {
  const by = (id, fn) => { const b = $(id); if (b && !b._on) { b._on = true; b.addEventListener("click", fn); } };
  by("#foolSortCat", () => { foolFilter = "All"; foolSave([...S.cfg.foolCards].sort(foolCmp)); });
  by("#foolSortPearls", () => { foolFilter = "All"; const cur = S.cfg.foolCards; foolSave([...cur].sort((a, b) => FOOL_INFO[b].pearls - FOOL_INFO[a].pearls || cur.indexOf(a) - cur.indexOf(b))); });
  by("#foolSortReset", () => { foolFilter = "All"; foolSave([...FOOL_DEFAULT]); });
}

const SHRINE_INFO = {
  Burst: "Enemies get +100% chance to spawn with the Burst trait. Lasts the rest of the dungeon.",
  Armor: "Enemies get +100% chance to spawn with the Armor trait. Lasts the rest of the dungeon.",
  Chaos: "All curses are random. Lasts the rest of the dungeon.",
  Vamparism: "Enemies regenerate 3% health. Lasts the rest of the dungeon.",
  Frenzy: "Enemies move 50% faster. Lasts the rest of the dungeon.",
  Eruption: "Enemies explode further when they die (+24 range). Lasts the rest of the dungeon.",
  Vitality: "Enemies get +200% health. Lasts the rest of the dungeon.",
};
const CURSE_INFO = {
  Flying: "+20% chance of Flying enemies (Curse of Flight). Lasts the rest of the dungeon",
  Wind: "Enemies move 25% faster. Lasts the rest of the dungeon",
  Money: "Curse of Money (-10% hoard money) and Curse of Shopping (+10% shop prices). Lasts the rest of the dungeon",
  Health: "Enemies have +80% HP ([*] Vitality: +200%). Lasts the rest of the dungeon",
  Shielding: "Enemies get +3 shield. Lasts the rest of the dungeon",
  Regen: "Enemies regenerate 1% health. Lasts the rest of the dungeon",
  Exploding: "Enemies explode further when they die: +12 range ([*] Eruption: +24). Lasts the rest of the dungeon",
};

function renderCurses() {
  const rank = S.cfg.curseRank, skip = S.cfg.skipWorst;
  $("#curses").innerHTML = rank.map((c, i) => `
    <div class="item drag sm ${i < skip ? "skip" : ""}" data-i="${i}" data-tip="${esc(CURSE_INFO[c] || "")}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span><span class="txt">${esc(c === "Money" ? "Shopping" : c)}</span>
      ${i < skip ? '<span class="tag">avoided</span>' : ""}
    </div>`).join("");
  sortable($("#curses"), (from, to) => { rank.splice(to, 0, rank.splice(from, 1)[0]); send("curses", { list: rank }); renderCurses(); });
}

const KEYBOARDS = [["Auto", "Auto (detect it)"], ["QWERTY", "QWERTY (English and most others)"], ["AZERTY", "AZERTY (French, Belgian)"],
  ["QWERTZ", "QWERTZ (German, Swiss, Czech...)"], ["Non-Latin", "Russian, Greek, other non-Latin"]];
function camFineDim() {
  const r = $("#camFineTolRow"), q = $("#camQuickRow");
  if (r) r.classList.toggle("dim", !+S.cfg.camFine || !!+S.cfg.camQuick);
  if (q) q.classList.toggle("dim", !+S.cfg.camFine);
}

function renderSettings() {
  if ($("#camFineTol")) {
    const tol = Number.isFinite(+S.cfg.camFineTol) && S.cfg.camFineTol !== "" ? +S.cfg.camFineTol : 5;
    stepper($("#camFineTol"), Math.min(30, Math.max(0, tol)), 0, 30, (v) => setVal("camFineTol", v));
    camFineDim();
  }
  const kb = $("#kbSel");
  if (kb) {
    kb.innerHTML = options(KEYBOARDS.map((k) => k[1]), Math.max(0, KEYBOARDS.findIndex((k) => k[0] === (S.cfg.keyboard || "Auto"))));
    kb.onchange = () => setVal("keyboard", KEYBOARDS[+kb.value][0]);
  }
  const spOrder = S.speeds.map((t, i) => i).sort((a, b) => (b === 7) - (a === 7));
  $("#speed").innerHTML = spOrder.map((i) => `<option value="${i}" ${i === S.cfg.placeSpeed - 1 ? "selected" : ""}>${esc(S.speeds[i])}</option>`).join("");
  $("#speed").onchange = (e) => setVal("placeSpeed", +e.target.value + 1);
  seg($("#segPartyRole"), ["Member", "Host"], S.cfg.partyRole === "Host" ? 1 : 0, (i) => setVal("partyRole", i ? "Host" : "Member"));
  for (const id of ["webhook", "chestHook", "psLink", "partyName", "partyDir"]) {
    const inp = $("#" + id);
    inp.value = S.cfg[id] || "";
    inp.onchange = () => setVal(id, inp.value.trim());
  }
  renderHookMore();
  renderGridEd();
  renderNmSpotsEd();
}

const BOX_DEF = [180, 150, 600, 450], BOX_LIM = [30, 90, 770, 540], BOX_MIN = 60;
const NOPLACE = [[13, 9, 205, 59], [621, 11, 783, 55], [642, 56, 794, 136], [204, 509, 595, 575], [77, 533, 137, 593], [6, 553, 49, 595], [755, 278, 792, 325]];
const noPlaceZones = () => isNewDungeons() ? [...NOPLACE, [13, 275, 190, 480]] : NOPLACE;
const CUT_MIN = 20;
function placeCut() {
  const f = String(S.cfg.placeCut || "").split(",").map(Number);
  return f.length === 4 && f.every(Number.isFinite) ? f : null;
}
function fitCut(c, b) {
  if (!c) return null;
  let w = Math.min(c[2] - c[0], b[2] - b[0]), h = Math.min(c[3] - c[1], b[3] - b[1]);
  w = Math.max(CUT_MIN, w); h = Math.max(CUT_MIN, h);
  const x1 = Math.max(b[0], Math.min(b[2] - w, c[0])), y1 = Math.max(b[1], Math.min(b[3] - h, c[1]));
  return [x1, y1, x1 + w, y1 + h];
}
const inCut = (c, x, y) => c && x >= c[0] && x <= c[2] && y >= c[1] && y <= c[3];
function placeBox() {
  const f = String(S.cfg.placeBox || "").split(",").map(Number);
  return f.length === 4 && f.every(Number.isFinite) ? f : BOX_DEF.slice();
}
function farmSpot() {
  const f = String(S.cfg.farmSpot || "").split(",").map(Number);
  return f.length === 2 && f.every(Number.isFinite) ? f : null;
}
const FARM_MIN = 40;
function farmBox() {
  const f = String(S.cfg.farmBox || "").split(",").map(Number);
  return f.length === 4 && f.every(Number.isFinite) ? f : null;
}
function farmBoxSpots(f) {
  if (!f) return [];
  const pts = [], mx = (f[0] + f[2]) / 2, my = (f[1] + f[3]) / 2;
  for (let y = f[1] + 15; y <= f[3] - 5; y += 30) for (let x = f[0] + 15; x <= f[2] - 5; x += 30) pts.push([Math.round(x), Math.round(y)]);
  const noPlace = (x, y) => noPlaceZones().some((z) => x >= z[0] - 6 && x <= z[2] + 6 && y >= z[1] - 6 && y <= z[3] + 6);
  return pts.filter(([x, y]) => !noPlace(x, y) && !(x < 295 && y < 120)).sort((a, b) => ((a[0] - mx) ** 2 + (a[1] - my) ** 2) - ((b[0] - mx) ** 2 + (b[1] - my) ** 2));
}
function patternSpots(b, name) {
  let pts = [];
  const cx = 390, cy = 300;
  if (name === "Grid" || name === "Line") {
    const rows = []; for (let y = b[1]; y <= b[3]; y += 30) rows.push(y);
    if (name === "Line") { const m = Math.floor((rows.length + 1) / 2) - 1; rows.splice(0, rows.length, ...rows.slice(m), ...rows.slice(0, m).reverse()); }
    for (const y of rows) for (let x = b[0]; x <= b[2]; x += 30) pts.push([x, y]);
  } else {
    if (name === "Circle") for (const r of [45, 90, 135, 180]) { const n = r === 45 ? 8 : 16; for (let i = 0; i < n; i++) pts.push([Math.round(cx + r * Math.cos(i * 6.283185 / n)), Math.round(cy + r * Math.sin(i * 6.283185 / n))]); }
    else if (name === "Random") for (let i = 0; i < 400 && pts.length < 45; i++) { const p = [cx - 200 + Math.random() * 400, cy - 150 + Math.random() * 300]; if (pts.every((q) => (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= 1600)) pts.push(p); }
    else { const d = [[1, 0], [0, 1], [-1, 0], [0, -1]]; let x = cx, y = cy, len = 1, dir = 0; pts.push([x, y]); while (pts.length < 81) { for (let k = 0; k < 2; k++) { for (let j = 0; j < len; j++) { x += d[dir][0] * 40; y += d[dir][1] * 40; pts.push([x, y]); } dir = (dir + 1) % 4; } len++; } }
    const sx = (b[2] - b[0]) / 420, sy = (b[3] - b[1]) / 300, mx = (b[0] + b[2]) / 2, my = (b[1] + b[3]) / 2;
    pts = pts.map(([x, y]) => [Math.round(mx + (x - cx) * sx), Math.round(my + (y - cy) * sy)]);
  }
  const noPlace = (x, y) => noPlaceZones().some((z) => x >= z[0] - 6 && x <= z[2] + 6 && y >= z[1] - 6 && y <= z[3] + 6);
  return pts.filter(([x, y]) => !(x < 30 || x > 770 || y < 90 || y > 540) && !(x < 295 && y < 120) && !noPlace(x, y)
    && !(x >= 655 && y >= 135 && y <= 260) && !(x >= 735 && y >= 260 && y <= 340));
}
function renderGridEd() {
  const ed = $("#gridEd");
  if (!ed || !S) return;
  let b = placeBox(), c = fitCut(placeCut(), b);
  const pc = (v, of) => (v / of * 100).toFixed(3) + "%";
  ed.innerHTML = (S.gridBg ? `<img src="${esc(S.gridBg)}" alt="" draggable="false">` : '<div class="ge-empty">Press Game picture while you\'re in a stage to see the map here</div>')
    + noPlaceZones().map((z) => `<div class="nz" style="left:${pc(z[0], 800)};top:${pc(z[1], 600)};width:${pc(z[2] - z[0], 800)};height:${pc(z[3] - z[1], 600)}"></div>`).join("")
    + '<svg viewBox="0 0 800 600" preserveAspectRatio="none"></svg><div id="gridBox"><span>Units</span><i class="nw"></i><i class="ne"></i><i class="sw"></i><i class="se"></i></div>'
    + '<div id="gridCut"><span>No units</span><i class="nw"></i><i class="ne"></i><i class="sw"></i><i class="se"></i></div>'
    + '<div id="gridFarm"><span>Farm</span><i class="nw"></i><i class="ne"></i><i class="sw"></i><i class="se"></i></div>';
  const svg = $("svg", ed), box = $("#gridBox", ed), cut = $("#gridCut", ed), farm = $("#gridFarm", ed);
  let fb = farmBox();
  const draw = () => {
    box.style.left = pc(b[0], 800); box.style.top = pc(b[1], 600);
    box.style.width = pc(b[2] - b[0], 800); box.style.height = pc(b[3] - b[1], 600);
    cut.style.display = c ? "" : "none";
    if (c) { cut.style.left = pc(c[0], 800); cut.style.top = pc(c[1], 600); cut.style.width = pc(c[2] - c[0], 800); cut.style.height = pc(c[3] - c[1], 600); }
    $("#gridCutBtn").innerHTML = c ? '<svg class="i" data-icon="x"></svg>Remove restricted area' : '<svg class="i" data-icon="square"></svg>Add restricted area';
    fillIcons($("#gridCutBtn"));
    farm.style.display = fb ? "" : "none";
    if (fb) { farm.style.left = pc(fb[0], 800); farm.style.top = pc(fb[1], 600); farm.style.width = pc(fb[2] - fb[0], 800); farm.style.height = pc(fb[3] - fb[1], 600); }
    $("#gridFarmBtn").innerHTML = fb ? '<svg class="i" data-icon="x"></svg>Remove farm area' : '<svg class="i" data-icon="square"></svg>Add farm area';
    fillIcons($("#gridFarmBtn"));
    const fPts = farmBoxSpots(fb);
    const pts = patternSpots(b, S.cfg.pattern).filter(([x, y]) => !inCut(c, x, y) && !inCut(fb, x, y)), fs = farmSpot();
    svg.innerHTML = pts.map(([x, y], i) => fs && x === fs[0] && y === fs[1] ? "" : `<circle cx="${x}" cy="${y}" r="${i ? 3 : 6}" style="fill:${i ? "#fff" : "#ffd60a"};stroke:#000;stroke-width:${i ? 1.2 : 2}"/>`).join("")
      + fPts.map(([x, y]) => fs && x === fs[0] && y === fs[1] ? "" : `<circle cx="${x}" cy="${y}" r="3" style="fill:#4ade80;stroke:#000;stroke-width:1.2"/>`).join("")
      + (fs ? `<circle cx="${fs[0]}" cy="${fs[1]}" r="6" style="fill:#22c55e;stroke:rgba(0,0,0,.7);stroke-width:1.5"/>` : "");
    lastPts = pts.concat(fPts);
    ["#gridX1", "#gridY1", "#gridX2", "#gridY2"].forEach((id, i) => { const el = $(id); if (el && document.activeElement !== el) el.value = b[i]; });
    const def = b.every((v, i) => v === BOX_DEF[i]);
    $("#gridTxt").textContent = `x ${b[0]}–${b[2]}, y ${b[1]}–${b[3]}${def ? " (default)" : ""}${c ? ` · no units in x ${c[0]}–${c[2]}, y ${c[1]}–${c[3]}` : ""} · ${pts.length} spots with ${S.cfg.pattern}${S.cfg.pattern === "Random" ? " (a sample)" : ""} · ${fs ? `Farm spot ${fs[0]}, ${fs[1]} (green)` : "click a dot to make it the Farm spot"}${fb ? ` · farm area x ${fb[0]}–${fb[2]}, y ${fb[1]}–${fb[3]} (${fPts.length} spots)` : ""}`;
  };
  let lastPts = [];
  const pickFarm = (ev) => {
    const r = ed.getBoundingClientRect(), x = (ev.clientX - r.left) * 800 / r.width, y = (ev.clientY - r.top) * 600 / r.height, fs = farmSpot();
    if (fs && (fs[0] - x) ** 2 + (fs[1] - y) ** 2 <= 144) { setVal("farmSpot", ""); toast("Farm spot removed", "good"); draw(); return; }
    let best = null, bd = 144;
    for (const p of lastPts) { const d = (p[0] - x) ** 2 + (p[1] - y) ** 2; if (d <= bd) bd = d, best = p; }
    if (!best) return;
    setVal("farmSpot", best.join(","));
    toast(`Farm spot set to ${best[0]}, ${best[1]}: your Farm unit is placed there first`, "good");
    draw();
  };
  draw();
  ["#gridX1", "#gridY1", "#gridX2", "#gridY2"].forEach((id) => {
    const el = $(id);
    if (!el) return;
    el.onchange = () => {
      const v = ["#gridX1", "#gridY1", "#gridX2", "#gridY2"].map((q, i) => { const n = Math.round(+$(q).value); return Number.isFinite(n) && $(q).value !== "" ? n : b[i]; });
      let [x1, y1, x2, y2] = [Math.min(v[0], v[2]), Math.min(v[1], v[3]), Math.max(v[0], v[2]), Math.max(v[1], v[3])];
      x1 = Math.max(BOX_LIM[0], Math.min(BOX_LIM[2] - BOX_MIN, x1)); y1 = Math.max(BOX_LIM[1], Math.min(BOX_LIM[3] - BOX_MIN, y1));
      x2 = Math.min(BOX_LIM[2], Math.max(x1 + BOX_MIN, x2)); y2 = Math.min(BOX_LIM[3], Math.max(y1 + BOX_MIN, y2));
      const nb = [x1, y1, x2, y2], changed = nb.some((n, i) => n !== b[i]);
      b = nb;
      if (c) { const nc = fitCut(c, b); if (nc.some((n, i) => n !== c[i])) { c = nc; setVal("placeCut", c.join(",")); } }
      if (changed) { setVal("placeBox", b.every((n, i) => n === BOX_DEF[i]) ? "" : b.join(",")); renderBoxSaves(); }
      el.blur(); draw();
    };
    el.onkeydown = (e) => { if (e.key === "Enter") el.onchange(); };
  });
  ed.onclick = (e) => { if (e.target === ed) pickFarm(e); };
  box.onpointerdown = (e) => {
    if (e.button !== 0) return;
    e.preventDefault();
    const mode = e.target.matches("i") ? e.target.className : "move", start = b.slice(), cStart = c && c.slice(), r = ed.getBoundingClientRect();
    const k = 800 / r.width, x0 = e.clientX, y0 = e.clientY;
    let moved = false;
    box.setPointerCapture(e.pointerId);
    box.onpointermove = (ev) => {
      if (!moved && Math.abs(ev.clientX - x0) + Math.abs(ev.clientY - y0) < 4) return;
      moved = true;
      const dx = Math.round((ev.clientX - x0) * k), dy = Math.round((ev.clientY - y0) * k);
      let [x1, y1, x2, y2] = start;
      if (mode === "move") {
        const w = x2 - x1, h = y2 - y1;
        x1 = Math.max(BOX_LIM[0], Math.min(BOX_LIM[2] - w, x1 + dx)); y1 = Math.max(BOX_LIM[1], Math.min(BOX_LIM[3] - h, y1 + dy));
        x2 = x1 + w; y2 = y1 + h;
      } else {
        if (mode.includes("w")) x1 = Math.max(BOX_LIM[0], Math.min(x2 - BOX_MIN, x1 + dx));
        if (mode.includes("e")) x2 = Math.min(BOX_LIM[2], Math.max(x1 + BOX_MIN, x2 + dx));
        if (mode.includes("n")) y1 = Math.max(BOX_LIM[1], Math.min(y2 - BOX_MIN, y1 + dy));
        if (mode.includes("s")) y2 = Math.min(BOX_LIM[3], Math.max(y1 + BOX_MIN, y2 + dy));
      }
      b = [x1, y1, x2, y2];
      if (cStart) {
        const mx = mode === "move" ? x1 - start[0] : 0, my = mode === "move" ? y1 - start[1] : 0;
        c = fitCut([cStart[0] + mx, cStart[1] + my, cStart[2] + mx, cStart[3] + my], b);
      }
      draw();
    };
    box.onpointerup = box.onpointercancel = (ev) => {
      box.onpointermove = box.onpointerup = box.onpointercancel = null;
      if (!moved && ev.type === "pointerup" && mode === "move") { pickFarm(ev); return; }
      if (b.some((v, i) => v !== start[i])) setVal("placeBox", b.every((v, i) => v === BOX_DEF[i]) ? "" : b.join(","));
      if (c && cStart && c.some((v, i) => v !== cStart[i])) setVal("placeCut", c.join(","));
      renderBoxSaves();
    };
  };
  cut.onpointerdown = (e) => {
    if (e.button !== 0 || !c) return;
    e.preventDefault(); e.stopPropagation();
    const mode = e.target.matches("i") ? e.target.className : "move", start = c.slice(), r = ed.getBoundingClientRect();
    const k = 800 / r.width, x0 = e.clientX, y0 = e.clientY;
    cut.setPointerCapture(e.pointerId);
    cut.onpointermove = (ev) => {
      const dx = Math.round((ev.clientX - x0) * k), dy = Math.round((ev.clientY - y0) * k);
      let [x1, y1, x2, y2] = start;
      if (mode === "move") {
        const w = x2 - x1, h = y2 - y1;
        x1 = Math.max(b[0], Math.min(b[2] - w, x1 + dx)); y1 = Math.max(b[1], Math.min(b[3] - h, y1 + dy));
        x2 = x1 + w; y2 = y1 + h;
      } else {
        if (mode.includes("w")) x1 = Math.max(b[0], Math.min(x2 - CUT_MIN, x1 + dx));
        if (mode.includes("e")) x2 = Math.min(b[2], Math.max(x1 + CUT_MIN, x2 + dx));
        if (mode.includes("n")) y1 = Math.max(b[1], Math.min(y2 - CUT_MIN, y1 + dy));
        if (mode.includes("s")) y2 = Math.min(b[3], Math.max(y1 + CUT_MIN, y2 + dy));
      }
      c = [x1, y1, x2, y2]; draw();
    };
    cut.onpointerup = cut.onpointercancel = () => {
      cut.onpointermove = cut.onpointerup = cut.onpointercancel = null;
      if (c.some((v, i) => v !== start[i])) setVal("placeCut", c.join(","));
    };
  };
  farm.onpointerdown = (e) => {
    if (e.button !== 0 || !fb) return;
    e.preventDefault(); e.stopPropagation();
    const mode = e.target.matches("i") ? e.target.className : "move", start = fb.slice(), r = ed.getBoundingClientRect();
    const k = 800 / r.width, x0 = e.clientX, y0 = e.clientY;
    let moved = false;
    farm.setPointerCapture(e.pointerId);
    farm.onpointermove = (ev) => {
      if (!moved && Math.abs(ev.clientX - x0) + Math.abs(ev.clientY - y0) < 4) return;
      moved = true;
      const dx = Math.round((ev.clientX - x0) * k), dy = Math.round((ev.clientY - y0) * k);
      let [x1, y1, x2, y2] = start;
      if (mode === "move") {
        const w = x2 - x1, h = y2 - y1;
        x1 = Math.max(BOX_LIM[0], Math.min(BOX_LIM[2] - w, x1 + dx)); y1 = Math.max(BOX_LIM[1], Math.min(BOX_LIM[3] - h, y1 + dy));
        x2 = x1 + w; y2 = y1 + h;
      } else {
        if (mode.includes("w")) x1 = Math.max(BOX_LIM[0], Math.min(x2 - FARM_MIN, x1 + dx));
        if (mode.includes("e")) x2 = Math.min(BOX_LIM[2], Math.max(x1 + FARM_MIN, x2 + dx));
        if (mode.includes("n")) y1 = Math.max(BOX_LIM[1], Math.min(y2 - FARM_MIN, y1 + dy));
        if (mode.includes("s")) y2 = Math.min(BOX_LIM[3], Math.max(y1 + FARM_MIN, y2 + dy));
      }
      fb = [x1, y1, x2, y2]; draw();
    };
    farm.onpointerup = farm.onpointercancel = (ev) => {
      farm.onpointermove = farm.onpointerup = farm.onpointercancel = null;
      if (!moved && ev.type === "pointerup" && mode === "move") { pickFarm(ev); return; }
      if (fb.some((v, i) => v !== start[i])) setVal("farmBox", fb.join(","));
    };
  };
  $("#gridFarmBtn").onclick = () => {
    if (fb) { setVal("farmBox", ""); toast("Farm area removed", "good"); }
    else {
      const w = 120, h = 90, x1 = Math.max(BOX_LIM[0], Math.min(BOX_LIM[2] - w, b[0])), y1 = Math.max(BOX_LIM[1], Math.min(BOX_LIM[3] - h, b[1]));
      setVal("farmBox", [x1, y1, x1 + w, y1 + h].join(","));
      toast("Farm area added: drag the green box where your Farm units should go", "good");
    }
    renderGridEd();
  };
  $("#gridCutBtn").onclick = () => {
    if (c) { setVal("placeCut", ""); toast("Restricted area removed", "good"); }
    else {
      const w = Math.max(CUT_MIN, Math.round((b[2] - b[0]) / 3)), h = Math.max(CUT_MIN, Math.round((b[3] - b[1]) / 3));
      const x1 = Math.round((b[0] + b[2] - w) / 2), y1 = Math.round((b[1] + b[3] - h) / 2);
      setVal("placeCut", [x1, y1, x1 + w, y1 + h].join(","));
      toast("Restricted area added: drag it where no units should go", "good");
    }
    renderGridEd();
  };
  $("#gridReset").onclick = () => { setVal("placeBox", ""); if (c) setVal("placeCut", fitCut(c, BOX_DEF).join(",")); renderGridEd(); toast("Placing area back to the default", "good"); };
  renderBoxSaves();
  $("#gridShot").onclick = () => send("gridShot");
}

let heroTimers = [], heroTimerTick = 0;
function renderHeroTimers() {
  const el = $("#heroTimers"); if (!el) return;
  if (!heroTimers.length) { el.hidden = true; el.innerHTML = ""; clearInterval(heroTimerTick); heroTimerTick = 0; return; }
  const now = Date.now();
  el.hidden = false;
  el.innerHTML = heroTimers.map((t) => {
    const left = Math.ceil((t.due - now) / 1000), p = t.gap ? Math.min(100, Math.max(0, 100 - (t.due - now) / t.gap * 100)) : 0;
    const txt = left > 0 ? (left >= 60 ? Math.floor(left / 60) + ":" + String(left % 60).padStart(2, "0") : left + " s") : "due";
    return `<span class="tmr${left > 0 ? "" : " due"}" title="${esc(t.name)}: every ${Math.round(t.gap / 1000)} s until VICTORY / DEFEAT, done ${t.n} time${t.n === 1 ? "" : "s"} so far${left > 0 ? "" : ". Due: it goes as soon as nothing is held and no menu is open"}">${esc(t.name)} <b>${txt}</b><i style="--p:${p.toFixed(1)}%"></i></span>`;
  }).join("");
  if (!heroTimerTick) heroTimerTick = setInterval(renderHeroTimers, 250);
}

const NM_SPOT_ITEMS = ["Wall", "Decoy", "Landmine", "Cannon", "Gummy", "Sniper Tower"];
const NM_SPOT_COL = ["#f8fafc", "#f472b6", "#facc15", "#fb923c", "#4ade80", "#60a5fa"];
const NM_SPOT_MAX = 20, NM_TURNS = 4, NM_SETUP_MAX = 20;
const NM_TURN_ITEMS = ["Cannon", "Gummy"];
const nmTurns = (n) => NM_TURN_ITEMS.includes(n);
const NM_SETUP_COL = ["#a78bfa", "#f87171", "#34d399", "#fbbf24", "#38bdf8", "#e879f9", "#a3e635", "#fb7185"];
let nmSpotItem = 0, nmHandRot = 0, nmOver = null, nmPtr = null, nmSel = -1;
const nmOverlays = new Set();
function nmSpotsParse(txt) {
  const out = {};
  NM_SPOT_ITEMS.forEach((n) => (out[n] = []));
  String(txt || "").split("|").forEach((e) => {
    const i = e.indexOf("="); if (i < 1) return;
    const n = e.slice(0, i); if (!out[n]) return;
    out[n] = e.slice(i + 1).split(";").map((p) => p.split(",").map(Number))
      .filter((p) => (p.length === 2 || p.length === 3) && p.every(Number.isFinite))
      .map((p) => [p[0], p[1], nmTurns(n) ? ((Math.round(p[2] || 0) % NM_TURNS) + NM_TURNS) % NM_TURNS : 0]);
  });
  return out;
}
const nmSpotsText = (all) => NM_SPOT_ITEMS.filter((n) => all[n].length)
  .map((n) => n + "=" + all[n].map(([x, y, r]) => x + "," + y + (r ? "," + r : "")).join(";")).join("|");
const nmSpotsGet = () => nmSpotsParse(S.cfg.nmSpots);
const nmSpotsSave = (all) => setVal("nmSpots", nmSpotsText(all));
function nmSetups() {
  return String(S.cfg.nmSpotSaves || "").split("~").map((e) => {
    const i = e.indexOf(":"); if (i < 1) return null;
    const txt = nmSpotsText(nmSpotsParse(e.slice(i + 1)));
    return txt ? { name: e.slice(0, i), txt } : null;
  }).filter(Boolean);
}
const nmSetupsSave = (list) => setVal("nmSpotSaves", list.map((s) => s.name + ":" + s.txt).join("~"));
const nmSetupCode = (txt, name) => `AA spots${name ? " (" + name.replace(/[()~:|=,;]/g, " ").replace(/\s+/g, " ").trim() + ")" : ""}: ${txt}`;
function nmSetupFromCode(code) {
  const m = /aa spots\s*(?:\(([^)]*)\))?\s*:\s*(.*)/i.exec(String(code || "").replace(/\s*[\r\n]+\s*/g, " "));
  if (!m) return null;
  const all = nmSpotsParse(m[2].trim());
  NM_SPOT_ITEMS.forEach((n) => (all[n] = all[n].slice(0, NM_SPOT_MAX).map(([x, y, r]) =>
    [Math.max(0, Math.min(800, Math.round(x))), Math.max(0, Math.min(600, Math.round(y))), r])));
  const txt = nmSpotsText(all);
  return txt ? { name: (m[1] || "").replace(/[~:|=,;]/g, " ").trim().slice(0, 24), txt, all } : null;
}
const nmTurnTxt = (r) => (r ? ` · turned ${r * 90}° counter-clockwise` : "");

document.addEventListener("keydown", (e) => {
  if (e.key.toLowerCase() !== "r" || e.ctrlKey || e.altKey || e.metaKey || !nmOver || !S) return;
  if (e.target.closest && e.target.closest("input, textarea, select")) return;
  const ed = $("#nmSpotsEd"); if (!ed || !ed.offsetParent) return;
  e.preventDefault();
  const d = e.shiftKey ? -1 : 1, all = nmSpotsGet(), cur = NM_SPOT_ITEMS[nmSpotItem];
  if (!nmTurns(cur)) return toast(`Only the ${NM_TURN_ITEMS.join(" and ")} turn. The ${cur} always goes down straight`, "bad");
  const j = nmOver.j >= 0 ? nmOver.j : nmSel;
  if (nmOver.j >= 0 && all[cur][j]) {
    all[cur][j][2] = (all[cur][j][2] + d + NM_TURNS) % NM_TURNS; nmSel = j;
    nmSpotsSave(all); renderNmSpotsEd();
  } else {
    nmHandRot = (nmHandRot + d + NM_TURNS) % NM_TURNS; renderNmSpotsEd();
  }
});

function renderNmSetups() {
  const sel = $("#nmSetupSel"), ov = $("#nmOverlay");
  if (!sel || !S) return;
  const list = nmSetups(), now = nmSpotsText(nmSpotsGet());
  [...nmOverlays].forEach((n) => { if (!list.some((s) => s.name === n)) nmOverlays.delete(n); });
  const cur = list.findIndex((s) => s.txt === now);
  sel.innerHTML = `<option value="-1" ${cur < 0 ? "selected" : ""}>${list.length ? "Saved setups…" : "No saved setups yet"}</option>`
    + list.map((s, i) => {
      const a = nmSpotsParse(s.txt), n = NM_SPOT_ITEMS.reduce((t, k) => t + a[k].length, 0);
      return `<option value="${i}" ${i === cur ? "selected" : ""}>${esc(s.name)} (${n} spot${n === 1 ? "" : "s"})</option>`;
    }).join("");
  sel.onchange = () => {
    const s = nmSetups()[+sel.value]; if (!s) return;
    setVal("nmSpots", s.txt); nmSel = -1; renderNmSpotsEd(); toast(`Setup "${s.name}" loaded`, "good");
  };
  ov.innerHTML = list.length ? `<span class="lbl">Overlay</span>` + list.map((s, i) =>
    `<button class="chip ${nmOverlays.has(s.name) ? "on" : ""}" data-i="${i}" style="--c:${NM_SETUP_COL[i % NM_SETUP_COL.length]}" title="Show ${esc(s.name)}'s spots as rings">${esc(s.name)}</button>`).join("") : "";
  ov.onclick = (e) => {
    const b = e.target.closest("button.chip"); if (!b) return;
    const s = nmSetups()[+b.dataset.i]; if (!s) return;
    if (nmOverlays.has(s.name)) nmOverlays.delete(s.name); else nmOverlays.add(s.name);
    renderNmSpotsEd();
  };
  $("#nmSetupSave").onclick = () => {
    if (!now) return toast("Pick some spots first, then save them as a setup", "bad");
    modal("Save this setup", `<p class="sub">Give it a name. A name you already have is replaced.</p>
      <input type="text" id="nmSetupName" maxlength="24" style="width:100%" placeholder="e.g. Floor 40 funnel" value="${cur >= 0 ? esc(list[cur].name) : ""}">`, "Save", (m) => {
      const name = $("#nmSetupName", m).value.replace(/[~:|=,;]/g, " ").trim().slice(0, 24);
      if (!name) { toast("Type a name for it", "bad"); return false; }
      const all = nmSetups(), at = all.findIndex((s) => s.name.toLowerCase() === name.toLowerCase());
      if (at >= 0) all[at] = { name, txt: now };
      else if (all.length >= NM_SETUP_MAX) { toast(`You have ${NM_SETUP_MAX} saved setups: delete one first`, "bad"); return false; }
      else all.push({ name, txt: now });
      nmSetupsSave(all); renderNmSetups(); toast(`Setup "${name}" saved`, "good");
    });
    setTimeout(() => { const i = $("#nmSetupName"); if (i) { i.focus(); i.select(); } }, 30);
  };
  $("#nmSetupCopy").onclick = () => {
    if (!now) return toast("Pick some spots first, then copy them", "bad");
    send("copyText", { text: nmSetupCode(now, cur >= 0 ? list[cur].name : "") });
    toast("Setup code copied. Paste it to a friend", "good");
  };
  $("#nmSetupPaste").onclick = () => send("pasteSpots");
  $("#nmSetupDel").onclick = () => {
    const i = +sel.value, all = nmSetups();
    if (i < 0 || !all[i]) return toast("Pick a saved setup in the list first", "bad");
    modal("Delete a saved setup", `<p class="sub">Delete "${esc(all[i].name)}"? The spots on the picture stay.</p>`, "Delete", () => {
      const name = all[i].name; all.splice(i, 1); nmOverlays.delete(name); nmSetupsSave(all); renderNmSpotsEd(); toast(`"${name}" deleted`, "good");
    });
  };
}

function renderNmSpotsEd() {
  const ed = $("#nmSpotsEd");
  if (!ed || !S) return;
  const all = nmSpotsGet();
  seg($("#segNmSpotItem"), NM_SPOT_ITEMS.map((n) => n + (all[n].length ? ` (${all[n].length})` : "")), nmSpotItem, (i) => { nmSpotItem = i; nmSel = -1; renderNmSpotsEd(); });
  const pc = (v, of) => (v / of * 100).toFixed(3) + "%";
  const cur = NM_SPOT_ITEMS[nmSpotItem], k0 = nmSpotItem;
  if (nmSel >= all[cur].length) nmSel = -1;
  let h = S.gridBg ? `<img src="${esc(S.gridBg)}" alt="" draggable="false">` : '<div class="ge-empty">Press Game picture in Heaven\'s Stadium to see the map here</div>';
  nmSetups().forEach((s, si) => {
    if (!nmOverlays.has(s.name)) return;
    const a = nmSpotsParse(s.txt), c = NM_SETUP_COL[si % NM_SETUP_COL.length];
    NM_SPOT_ITEMS.forEach((n) => a[n].forEach(([x, y, r], j) => {
      h += `<i class="nmov" style="left:${pc(x, 800)};top:${pc(y, 600)};--c:${c};--r:${r}"${r ? ` data-r="${r}"` : ""} title="${esc(s.name)}: ${esc(n)} ${j + 1}${nmTurnTxt(r)}">${n[0]}</i>`;
    }));
  });
  NM_SPOT_ITEMS.forEach((n, k) => all[n].forEach(([x, y, r], j) => {
    const me = n === cur;
    h += `<i class="nmsp${me ? " cur" : ""}${me && j === nmSel ? " sel" : ""}" data-n="${k}" data-j="${j}" style="left:${pc(x, 800)};top:${pc(y, 600)};--c:${NM_SPOT_COL[k]};--r:${r}"${r ? ` data-r="${r}"` : ""} title="${esc(n)} ${j + 1}${nmTurnTxt(r)}${me ? " · drag to move" + (nmTurns(n) ? ", R to turn" : "") + ", right-click to remove" : ""}">${j + 1}</i>`;
  }));
  h += `<i class="nmsp ghost" id="nmGhost" style="display:${nmPtr ? "" : "none"};left:${nmPtr ? pc(nmPtr[0], 800) : 0};top:${nmPtr ? pc(nmPtr[1], 600) : 0};--c:${NM_SPOT_COL[k0]};--r:${nmTurns(cur) ? nmHandRot : 0}"${nmTurns(cur) && nmHandRot ? ` data-r="${nmHandRot}"` : ""}>+</i>`;
  ed.innerHTML = h;
  const n = all[cur].length, used = NM_SPOT_ITEMS.filter((x) => all[x].length);
  $("#nmSpotsTxt").textContent = `${cur}: ${n ? n + " spot" + (n === 1 ? "" : "s") : "no spots, it finds its own on screen"}`
    + (nmTurns(cur) ? ` · In hand: ${nmHandRot ? "turned " + nmHandRot * 90 + "° counter-clockwise (R " + nmHandRot + "x)" : "not turned"}` : " · never turned")
    + (used.length ? ` · Items with spots: ${used.join(", ")}` : "") + (+S.cfg.nmMySpots ? "" : " · Use my spots is off");
  renderNmSetups();
  const toGame = (e) => {
    const r = ed.getBoundingClientRect();
    return [Math.max(0, Math.min(800, Math.round((e.clientX - r.left) / r.width * 800))), Math.max(0, Math.min(600, Math.round((e.clientY - r.top) / r.height * 600)))];
  };
  const ghost = $("#nmGhost", ed);
  ed.onpointerleave = () => { nmOver = null; nmPtr = null; ghost.style.display = "none"; };
  ed.onmouseover = ed.onpointerenter = (e) => {
    const d = e.target.closest && e.target.closest("i.nmsp.cur");
    nmOver = { j: d ? +d.dataset.j : -1 };
  };
  const track = (e) => {
    if (ed.onpointermove && ed.onpointermove !== track) return;
    const d = e.target.closest && e.target.closest("i.nmsp.cur");
    nmOver = { j: d ? +d.dataset.j : -1 };
    nmPtr = toGame(e);
    ghost.style.display = d ? "none" : "";
    ghost.style.left = pc(nmPtr[0], 800); ghost.style.top = pc(nmPtr[1], 600);
  };
  ed.onpointermove = track;
  ed.oncontextmenu = (e) => {
    e.preventDefault();
    const d = e.target.closest("i.nmsp.cur"); if (!d) return;
    all[cur].splice(+d.dataset.j, 1); nmSel = -1; nmSpotsSave(all); renderNmSpotsEd();
  };
  ed.onpointerdown = (e) => {
    if (e.button !== 0) return;
    const d = e.target.closest("i.nmsp.cur");
    if (!d) {
      if (all[cur].length >= NM_SPOT_MAX) return toast(NM_SPOT_MAX + " spots per item at most", "bad");
      const [x, y] = toGame(e);
      all[cur].push([x, y, nmTurns(cur) ? nmHandRot : 0]); nmSel = all[cur].length - 1; nmSpotsSave(all); renderNmSpotsEd();
      return;
    }
    e.preventDefault();
    const j = +d.dataset.j, start = all[cur][j].slice();
    nmSel = j; $$("i.nmsp.sel", ed).forEach((x) => x.classList.remove("sel")); d.classList.add("sel");
    ed.setPointerCapture(e.pointerId);
    ed.onpointermove = (ev) => {
      const p = toGame(ev); all[cur][j][0] = p[0]; all[cur][j][1] = p[1];
      d.style.left = pc(p[0], 800); d.style.top = pc(p[1], 600);
    };
    ed.onpointerup = ed.onpointercancel = () => {
      ed.onpointermove = track; ed.onpointerup = ed.onpointercancel = null;
      if (all[cur][j].some((v, i) => v !== start[i])) nmSpotsSave(all);
    };
  };
  $("#nmSpotsUndo").onclick = () => {
    if (!all[cur].length) return toast("No " + cur + " spots to undo", "bad");
    all[cur].pop(); nmSel = -1; nmSpotsSave(all); renderNmSpotsEd();
  };
  $("#nmSpotsClear").onclick = () => {
    if (!all[cur].length) return toast("No " + cur + " spots to clear", "bad");
    all[cur] = []; nmSel = -1; nmSpotsSave(all); renderNmSpotsEd(); toast(cur + " spots cleared", "good");
  };
  $("#nmSpotsClearAll").onclick = () => {
    if (!used.length) return toast("No spots to clear", "bad");
    setVal("nmSpots", ""); nmSel = -1; renderNmSpotsEd(); toast("All defense spots cleared", "good");
  };
  $("#nmSpotsShot").onclick = () => send("gridShot");
}

function boxSaves() {
  return String(S.cfg.placeBoxSaves || "").split("|").map((e) => {
    const i = e.indexOf("="); if (i < 1) return null;
    const f = e.slice(i + 1).split(",").map(Number);
    return f.length === 4 && f.every(Number.isFinite) ? { name: e.slice(0, i), box: f } : null;
  }).filter(Boolean);
}
const saveBoxes = (list) => setVal("placeBoxSaves", list.map((s) => s.name + "=" + s.box.join(",")).join("|"));
function renderBoxSaves() {
  const sel = $("#gridSaved");
  if (!sel || !S) return;
  const list = boxSaves(), b = placeBox();
  const cur = list.findIndex((s) => s.box.every((v, i) => v === b[i]));
  sel.innerHTML = `<option value="-1" ${cur < 0 ? "selected" : ""}>${list.length ? "Saved areas…" : "No saved areas yet"}</option>`
    + list.map((s, i) => `<option value="${i}" ${i === cur ? "selected" : ""}>${esc(s.name)} (x ${s.box[0]}–${s.box[2]}, y ${s.box[1]}–${s.box[3]})</option>`).join("");
  sel.onchange = () => {
    const s = boxSaves()[+sel.value]; if (!s) return;
    setVal("placeBox", s.box.every((v, i) => v === BOX_DEF[i]) ? "" : s.box.join(","));
    const cc = fitCut(placeCut(), s.box); if (cc) setVal("placeCut", cc.join(","));
    renderGridEd(); toast(`Placing area "${s.name}" in use`, "good");
  };
  $("#gridSave").onclick = () => {
    modal("Save this placing area", `<p class="sub">Give it a name. A name you already have is replaced.</p>
      <input type="text" id="boxName" maxlength="24" style="width:100%" placeholder="e.g. Space Center" value="${cur >= 0 ? esc(list[cur].name) : ""}">`, "Save", (m) => {
      const name = $("#boxName", m).value.replace(/[|=,]/g, " ").trim().slice(0, 24);
      if (!name) { toast("Type a name for it", "bad"); return false; }
      const all = boxSaves(), box = placeBox(), at = all.findIndex((s) => s.name.toLowerCase() === name.toLowerCase());
      if (at >= 0) all[at] = { name, box }; else if (all.length >= 30) { toast("You have 30 saved areas: delete one first", "bad"); return false; } else all.push({ name, box });
      saveBoxes(all); renderBoxSaves(); toast(`Placing area "${name}" saved`, "good");
    });
    setTimeout(() => { const i = $("#boxName"); if (i) { i.focus(); i.select(); } }, 30);
  };
  $("#gridDel").onclick = () => {
    const i = +sel.value, all = boxSaves();
    if (i < 0 || !all[i]) return toast("Pick a saved area in the list first", "bad");
    modal("Delete a saved area", `<p class="sub">Delete "${esc(all[i].name)}"? The box stays where it is.</p>`, "Delete", () => {
      const name = all[i].name; all.splice(i, 1); saveBoxes(all); renderBoxSaves(); toast(`"${name}" deleted`, "good");
    });
  };
}

let hookMore = null;
function renderHookMore() {
  const box = $("#hookMore");
  if (!box) return;
  if (hookMore === null) hookMore = String(S.cfg.webhookMore || "").split("|").map((u) => u.trim()).filter(Boolean);
  const save = () => setVal("webhookMore", hookMore.map((u) => u.trim()).filter(Boolean).join("|"));
  box.innerHTML = hookMore.map((u, i) => `<div class="row"><input type="text" data-i="${i}" placeholder="https://discord.com/api/webhooks/… (link ${i + 2})" style="flex:1">` +
    `<button class="btn sq" data-del="${i}" title="Remove this link" aria-label="Remove this link">${icon("x")}</button></div>`).join("");
  $$("input[data-i]", box).forEach((inp) => {
    inp.value = hookMore[+inp.dataset.i];
    inp.onchange = () => { hookMore[+inp.dataset.i] = inp.value.trim(); save(); };
  });
  $$("button[data-del]", box).forEach((b) => b.onclick = () => { hookMore.splice(+b.dataset.del, 1); save(); renderHookMore(); });
  $("#hookAdd").onclick = () => {
    hookMore.push("");
    renderHookMore();
    const all = $$("input[data-i]", box);
    if (all.length) all[all.length - 1].focus();
  };
}

function accentOf(name) {
  name = OLD_ACCENTS[name] || name;
  if (name === "Custom") return ["Custom", lookHex("lookAcc"), ""];
  return ACCENTS.find((a) => a[0] === name) || ACCENTS.find((a) => a[0] === "Crimson");
}
const isHex = (v) => /^#[0-9a-f]{6}$/i.test(v || "");
const lookHex = (key) => isHex(S.cfg[key]) ? S.cfg[key] : LOOK[key];
const lookNum = (key, max) => { const v = parseInt(S.cfg[key], 10); return v >= 0 && v <= max ? v : LOOK[key]; };
function lum(hex) {
  const f = (i) => { const c = parseInt(hex.slice(i, i + 2), 16) / 255; return c <= .03928 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4; };
  return .2126 * f(1) + .7152 * f(3) + .0722 * f(5);
}
const inkOn = (hex, light = "#f5f2ec") => (lum(hex) + .05) / .053 >= (lum(light) + .05) / (lum(hex) + .05) ? "#0c0c0f" : light;
function themeOf(name) {
  const t = THEMES.find((x) => x[0] === name);
  return t || (name === "Custom" ? ["Custom", lookHex("lookPaper")] : THEMES[0]);
}
function lookPicker(box, cls, key, colorKey, list, style) {
  const cur = key === "accent" ? accentOf(S.cfg[key])[0] : themeOf(S.cfg[key])[0], dot = cls === "theme" ? "<i></i>" : "";
  const mine = lookHex(colorKey);
  $(box).innerHTML = list.map(([n, c]) => `<button class="${cls} ${n === cur ? "on" : ""}" data-n="${n}" aria-pressed="${n === cur}" style="${style(c)}">${dot}${n}</button>`).join("")
    + `<label class="${cls} ${cur === "Custom" ? "on" : ""}" data-n="Custom" style="${style(mine)}">${dot}Custom<input type="color" value="${mine}" aria-label="Pick your own color"></label>`;
  const mark = (n) => $$("." + cls, $(box)).forEach((x) => { x.classList.toggle("on", x.dataset.n === n); if (x.tagName === "BUTTON") x.setAttribute("aria-pressed", x.dataset.n === n); });
  $(box).onclick = (e) => {
    const b = e.target.closest("button"); if (!b) return;
    mark(b.dataset.n); setVal(key, b.dataset.n); applyLook();
  };
  const inp = $("input", $(box)), tile = inp.closest("label");
  inp.onclick = () => { if (S.cfg[key] !== "Custom") { mark("Custom"); setVal(key, "Custom"); applyLook(); } };
  inp.oninput = () => { S.cfg[colorKey] = inp.value; tile.style.cssText = style(inp.value); applyLook(); };
  inp.onchange = () => setVal(colorKey, inp.value);
}
function renderLook() {
  for (const k in LOOK) if (S.cfg[k] === undefined) S.cfg[k] = LOOK[k];
  lookPicker("#themes", "theme", "lookTheme", "lookPaper", THEMES, (c) => `--tp:${c};--ti:${inkOn(c)}`);
  lookPicker("#swatches", "swatch", "accent", "lookAcc", ACCENTS, (c) => `--sw:${c};--si:${inkOn(c, "#ffffff")}`);
  const pick = (id, key, names) => seg($(id), names, lookNum(key, names.length - 1), (i) => { setVal(key, i); applyLook(); });
  pick("#segCorner", "lookCorner", ["Square", "Soft", "Round"]);
  pick("#segLine", "lookLine", ["Thin", "Normal", "Bold"]);
  pick("#segFont", "lookFont", ["Comic", "Clean", "Simple"]);
  pick("#segDots", "lookDots", ["Off", "Light", "Strong"]);
  $$('.toggle[data-key="lookStrip"] .switch').forEach((s) => s.classList.toggle("on", !!+S.cfg.lookStrip));
  $("#lookReset").onclick = () => {
    for (const k in LOOK) if (S.cfg[k] !== LOOK[k]) setVal(k, LOOK[k]);
    renderLook(); applyLook(); toast("Look reset", "good");
  };
}
function applyLook() {
  const [, c, d] = accentOf(S.cfg.accent), st = document.documentElement.style;
  const paper = themeOf(S.cfg.lookTheme)[1], ink = inkOn(paper), dark = ink !== "#0c0c0f";
  const corner = lookNum("lookCorner", 2), font = lookNum("lookFont", 2);
  const vars = {
    "--paper": paper, "--cloud": ink, "--acc": c, "--on-acc": inkOn(c, "#ffffff"),
    "--acc-deep": dark ? `color-mix(in srgb, ${c} 75%, white)` : d || `color-mix(in srgb, ${c} 50%, black)`,
    "--good": dark ? "#7be3a3" : "#0a6b37", "--warn": dark ? "#fcd34d" : "#7d4700", "--bad": dark ? "#ff93a8" : "#b81239",
    "--r": ["0px", "10px", "18px"][corner], "--rs": ["0px", "6px", "12px"][corner],
    "--lw": [.6, 1, 1.5][lookNum("lookLine", 2)], "--dots": [0, .12, .3][lookNum("lookDots", 2)],
    "--big": ['"Dela Gothic One", "Inter", sans-serif', '"Zen Kaku Gothic New", "Inter", sans-serif', '"Inter", "Segoe UI", sans-serif'][font],
    "--bw": [400, 700, 700][font], "--txt": font === 2 ? '"Inter", "Segoe UI", sans-serif' : '"Zen Kaku Gothic New", "Inter", "Segoe UI", sans-serif',
    "color-scheme": dark ? "dark" : "light",
  };
  for (const k in vars) st.setProperty(k, vars[k]);
  document.body.classList.toggle("dark", dark);
}

function buildTrail() {
  const bar = $("#trail");
  bar.style.setProperty("--rooms", total);
}
function setDepth(depth) {
  const d = Math.max(0, Math.min(total, +depth || 0));
  $("#trailFill").style.width = (d / total * 100).toFixed(2) + "%";
  $(".progress .boss").classList.toggle("on", d >= total);
  $("#depthText").innerHTML = d ? `Room <em>${d}</em> of ${total}` : "";
}

const RUN_TEXT = { idle: ["Idle", "Ready to farm"], running: ["Farming", "Farming dungeons"], paused: ["Paused", "Paused"], stopping: ["Stopping", "Finishing up"], stopped: ["Stopped", "Stopped"] };
function setRun(state) {
  if (state === "running" && (run === "idle" || run === "stopped")) komaNow = 6;
  run = state;
  komaDraw();
  document.body.dataset.run = state;
  $("#pillText").textContent = RUN_TEXT[state][0];
  $("#heroTitle").textContent = state === "running" && isIC() ? "Climbing Infinity Castle" : state === "running" && isFool() ? "Hunting in Summer Hunt" : state === "running" && isPortal() ? "Portals: " + portalWhat() : state === "running" && isMistyTower() ? "Climbing Misty Tower" : state === "running" && isNewDungeons() ? "Exploring NewDungeons" : state === "running" && isNightmare() ? (+S.cfg.nightmareKind ? "Nightmare: Survival Mode" : "Climbing Heaven's Stadium") : state === "running" && isLegend() ? "Legend: " + (S.cfg.legendWorld || "Magic Hills (Elf Invasion)") + " stage " + (+S.cfg.legendStage || 1) : state === "running" && isInf() ? "Infinite: " + (S.cfg.infMap || "Planet Greenie") : state === "running" && isRaid() ? "Raid: " + (S.cfg.raidWorld || "Sacred Planet") + " raid " + (+S.cfg.raidAct || 1) : RUN_TEXT[state][1];
  $(".controls .btn.go").lastChild.textContent = state === "running" ? "Farming…" : state === "paused" ? "Paused" : "Start farming";
  $(".controls [data-cmd=pause]").lastChild.textContent = state === "paused" ? "Resume" : "Pause";
}

const KOMA_DEF = ["wall", "decoy", "sniper", "gummy", "cannon", "landmine"];
let komaNow = 6, komaEnd = 3, komaUntil = 0, komaT = 0, komaDef = 0, komaQ = [];
function komaAt(text) {
  const t = String(text || "").toLowerCase();
  const def = /^nightmare: (wall|decoy|sniper|gummy|cannon|landmine)\b|: your (wall|decoy|sniper|gummy|cannon|landmine)\b/.exec(t);
  const i = def ? 10 + KOMA_DEF.indexOf(def[1] || def[2]) : /opening chest/.test(t) ? 8 : /loading the map|loading screen|reading the map name|to load$/.test(t) ? 9 : /abilit/.test(t) ? 7 : /^upgrading|upgraded/.test(t) ? 1 : /wait|countdown/.test(t) ? 6
    : /placing slot/.test(t) ? 0 : /done, watching the stage/.test(t) ? 2 : -1;
  if (i >= 0) komaNow = i;
  else if (komaNow > 7) komaNow = 6;
  if (i === 8) komaUntil = 0;
  if (i === 8 || i === 9) komaQ = [];
  if (i > 9 && i !== (komaQ.length ? komaQ[komaQ.length - 1] : komaDef)) komaQ = [...komaQ, i].slice(-2);
  komaDraw();
}
function komaResult(r) {
  if (r !== "win" && r !== "loss") return;
  komaQ = [];
  komaNow = komaEnd = r === "win" ? 3 : 4;
  komaUntil = Date.now() + 6000;
  komaDraw();
}
function komaDraw() {
  const on = run === "running" || run === "stopping";
  if (!on) komaQ = [];
  if (Date.now() >= komaUntil || (!on && komaEnd > 9)) {
    komaUntil = 0;
    if (komaQ.length) {
      komaDef = komaEnd = komaQ.shift();
      komaUntil = Date.now() + 2500;
    } else if (komaNow < 10) komaDef = 0;
  }
  const left = komaUntil - Date.now();
  clearTimeout(komaT);
  if (left > 0) komaT = setTimeout(komaDraw, left + 20);
  document.body.dataset.koma = run === "paused" ? 16 : left > 0 ? komaEnd : on ? komaNow : 5;
}

function logLine(time, msg) {
  const el = $("#log"), atEnd = el.scrollHeight - el.scrollTop - el.clientHeight < 30;
  const d = document.createElement("div");
  const t = msg.toLowerCase();
  d.className = /defeat|couldn't|wouldn't|can't|didn't|doesn't|won't|failed|lost|error|disconnect|stuck|only works|send logs|not seen|no .+ seen|not found/.test(t) ? "bad"
    : /curse|shrine|skipping|denied|no preferred|paused|screenshot/.test(t) ? "warn"
    : /victory|cleared|opened|saved|works|snapped/.test(t) ? "good" : "";
  d.innerHTML = `<span>${esc(time)}</span><span title="${esc(msg)}">${esc(msg)}</span>`;
  el.appendChild(d);
  while (el.children.length > 300) el.firstChild.remove();
  if (atEnd) el.scrollTop = el.scrollHeight;
}

function toast(msg, kind = "", action = "", onAction = null) {
  const t = document.createElement("div");
  t.className = "toast " + kind; t.textContent = msg;
  const out = () => { t.classList.add("out"); setTimeout(() => t.remove(), 350); };
  if (action) {
    const b = document.createElement("button");
    b.textContent = action; b.onclick = () => { b.disabled = true; out(); onAction(); };
    t.appendChild(b);
  }
  $("#toasts").appendChild(t);
  setTimeout(out, action ? 6000 : 2600);
}

function renderAll() {
  bEdit = -1; bOpen = false;
  spotMap = S.maps.includes(S.cfg.lastSpotMap) ? S.cfg.lastSpotMap : S.maps[0];
  for (const f of [bindToggles, renderOrder, renderTeams, renderUnits, renderBuild, initBuilder, renderSpotsPage, renderDungeon, renderSettings, renderLook, applyLook]) {
    try { f(); } catch (e) { console.error(e); send("jsError", { msg: (f.name || "?") + ": " + (e && e.message || e) }); }
  }
}

function buildCode(list) {
  const up = (n) => (n == -2 ? "auto" : n < 0 ? "max" : n);
  return "AA build: " + list.map((st) => st.kind === "prio" ? `T${st.slot}p${+st.prio || 1}` + (+st.units ? "n" + st.units : "") : st.kind === "auto" ? `Z${st.slot}` + (+st.units ? "n" + st.units : "") + (+st.manual ? "m" + (+st.count || 1) + (+st.rep ? "e" + (+st.repSecs || 30) : "") + (+st.onSlot ? "t" + st.onSlot + (+st.onUnit > 1 ? "o" + st.onUnit : "") + (+st.onAcc ? "a" + st.onAcc : "") : "") : "") : st.kind === "wait" ? `S${st.count}` : st.kind === "hordes" ? `H${+st.count === 3 ? "y" : "n"}` : st.kind === "charm" ? `C${st.slot}` + (+st.rep ? "e" + st.count : "") : st.kind === "walls" ? "L" + (+st.rep ? "e" + st.count : "") : st.kind === "yen" ? `Y${st.amount}` : st.kind === "buff" ? `B${st.slot}s${st.secs}` + (+st.pairs ? "p" : "") : isPair(st) ? `${st.kind === "wenda" ? "W" : "E"}${st.slot}` + (st.up ? "u" + up(st.up) : "") + (pairSecs(st) !== 30 ? "s" + pairSecs(st) : "") + (pairGap(st) !== 4 ? "g" + pairGap(st) : "") : st.kind === "ability"
    ? `A${st.slot}w${st.wave}` + (+st.units ? "n" + st.units : "") + (+st.every < 0 ? "a" : +st.every ? "e" + st.every : "")
    : st.kind === "place"
    ? `P${st.slot}x${st.count}` + (st.up ? "u" + up(st.up) : "") + (+st.hill ? "h" : "") + (+st.farm ? "f" : "") + (+st.near ? "r" + st.near + (+st.nearUnit > 1 ? "o" + st.nearUnit : "") : "")
    : `U${st.slot}` + (+st.units ? "n" + st.units : "") + `u${up(st.up)}`).join(" ");
}
function parseBuildCode(text) {
  const out = [];
  const mv = /^([PU])([1-6])(?:x(\d{1,2}))?(?:n(\d{1,2}))?(?:u(max|auto|\d{1,2}))?(h?)(f?)(?:r([1-6])(?:o(\d{1,2}))?)?$/i, ab = /^A([1-6])w(\d{1,3})(?:n(\d{1,2}))?(?:e(\d{1,2})|(a))?$/i;
  for (const tok of String(text).split(/[\s,]+/)) {
    let m;
    if ((m = /^([EW])([1-6])(?:u(max|auto|\d{1,2}))?(?:s(\d{2,3}))?(?:g(\d{1,2}))?$/i.exec(tok))) { out.push({ kind: m[1].toUpperCase() === "W" ? "wenda" : "erwin", slot: +m[2], count: 4, up: m[3] ? (m[3].toLowerCase() === "max" ? -1 : m[3].toLowerCase() === "auto" ? -2 : Math.min(10, +m[3])) : 0, secs: m[4] ? Math.max(10, Math.min(120, +m[4])) : 30, gap: m[5] ? Math.max(1, Math.min(30, +m[5])) : 4 }); continue; }
    if ((m = /^T([1-6])p([1-9]|1[01])(?:n(\d{1,2}))?$/i.exec(tok))) { out.push({ kind: "prio", slot: +m[1], count: +m[2], prio: +m[2], up: 0, units: Math.min(20, +m[3] || 0) }); continue; }
    if ((m = /^Z([1-6])(?:n(\d{1,2}))?(?:m(\d{1,3})(?:e(\d{1,4}))?(?:t([1-6])(?:o(\d{1,2}))?(?:a(\d{1,2}))?)?)?$/i.exec(tok))) { out.push(m[3] ? { kind: "auto", slot: +m[1], count: Math.max(1, Math.min(999, +m[3])), up: 0, units: Math.min(20, +m[2] || 0), manual: 1, rep: m[4] ? 1 : 0, repSecs: m[4] ? Math.max(1, Math.min(3600, +m[4])) : 30, onSlot: +m[5] || 0, onUnit: Math.max(1, Math.min(20, +m[6] || 1)), onAcc: +m[7] || 0 } : { kind: "auto", slot: +m[1], count: 1, up: 0, units: Math.min(20, +m[2] || 0) }); continue; }
    if ((m = /^H([any])$/i.exec(tok))) { out.push({ kind: "hordes", slot: 1, count: m[1].toLowerCase() === "y" ? 3 : 1, up: 0, units: 0 }); continue; }
    if ((m = /^L(?:e(\d{1,4}))?$/i.exec(tok))) { out.push({ kind: "walls", slot: 1, count: m[1] ? Math.max(1, Math.min(3600, +m[1])) : 30, up: 0, units: 0, rep: m[1] ? 1 : 0 }); continue; }
    if ((m = /^C([1-3])(?:e(\d{1,4}))?$/i.exec(tok))) { out.push({ kind: "charm", slot: +m[1], count: m[2] ? Math.max(1, Math.min(3600, +m[2])) : 30, up: 0, units: 0, rep: m[2] ? 1 : 0 }); continue; }
    if ((m = /^S(\d{1,4})$/i.exec(tok))) { if (+m[1] > 0) out.push({ kind: "wait", slot: 1, count: Math.min(3600, +m[1]), up: 0, units: 0 }); continue; }
    if ((m = /^Y(\d{1,6})$/i.exec(tok))) { if (+m[1] > 0) out.push({ kind: "yen", slot: 1, count: 1, up: 0, amount: +m[1] }); continue; }
    if ((m = /^B([1-6])s(\d{2,3})(p?)$/i.exec(tok))) { out.push({ kind: "buff", slot: +m[1], count: 1, up: 0, secs: Math.max(10, Math.min(120, +m[2])), pairs: m[3] ? 1 : 0 }); continue; }
    if ((m = ab.exec(tok))) { out.push({ kind: "ability", slot: +m[1], count: 1, up: 0, wave: Math.max(1, +m[2]), units: Math.min(20, +m[3] || 0), every: m[5] ? -1 : Math.min(50, +m[4] || 0) }); continue; }
    if (!(m = mv.exec(tok))) continue;
    const kind = m[1].toUpperCase() === "P" ? "place" : "upgrade";
    const up = m[5] ? (m[5].toLowerCase() === "max" ? -1 : m[5].toLowerCase() === "auto" ? -2 : Math.min(10, +m[5])) : 0;
    if (kind === "upgrade" && !up) continue;
    out.push({ kind, slot: +m[2], count: kind === "place" ? Math.min(S.maxCount || 6, +m[3] || 1) : 1, up, units: kind === "upgrade" ? Math.min(20, +m[4] || 0) : 0, hill: kind === "place" && m[6] ? 1 : 0, farm: kind === "place" && m[7] ? 1 : 0, near: kind === "place" && m[8] ? +m[8] : 0, nearUnit: Math.max(1, Math.min(20, +m[9] || 1)) });
  }
  return out.slice(0, 100);
}

function modal(title, bodyHtml, okText, onOk, cancelText = "Cancel", onCancel = null) {
  $("#modal")?.remove();
  const m = document.createElement("div");
  m.id = "modal";
  m.innerHTML = `<div class="pane dialog" role="dialog" aria-label="${esc(title)}"><h3>${esc(title)}</h3>${bodyHtml}
    <div class="row end"><button class="btn" data-x="cancel">${esc(cancelText)}</button><button class="btn acc" data-x="ok">${esc(okText)}</button></div></div>`;
  document.body.appendChild(m);
  const close = () => { m.remove(); document.removeEventListener("keydown", key); };
  const key = (e) => { if (e.key === "Escape") close(); };
  document.addEventListener("keydown", key);
  m.addEventListener("click", (e) => {
    const t = e.target.closest(".toggle");
    if (t) { e.preventDefault(); $(".switch", t).classList.toggle("on"); return; }
    const b = e.target.closest("[data-x]");
    if (b && b.dataset.x === "cancel") { close(); if (onCancel) onCancel(); }
    else if (e.target === m) close();
    else if (b && b.dataset.x === "ok" && onOk(m) !== false) close();
  });
  $('[data-x="ok"]', m).focus();
}

const TOKEN_MSG = {
  ask: "", check: "Checking...", busy: "Checking...",
  wrong: "That token isn't right. Check for typos, or get the newest one in the Discord",
  changed: "The token was changed. Get the new one in the Discord",
  offline: "Couldn't check the token. Check your internet and try again",
};
let tokenT = 0, tokenAt = 0;
function renderToken(state) {
  S.token = state;
  clearTimeout(tokenT);
  let el = document.getElementById("token");
  const tried = el && el.dataset.tried, left = tokenAt + 900 - Date.now();
  if (state === "busy") tokenAt = Date.now();
  else if (tried && left > 0) { tokenT = setTimeout(() => renderToken(S.token), left); return; }
  const locked = state !== "ok", main = document.querySelector("main");
  if (main) main.inert = locked;
  if (!locked) {
    ndWideWas = null; ndWideAsk();
    const end = () => { el.classList.add("out"); setTimeout(() => el.remove(), 250); if (tried) toast("Token accepted. Have fun!", "good"); };
    if (tried) {
      el.dataset.s = "ok";
      el.classList.remove("bad");
      $("#tokenMsg").textContent = "Unlocked!";
      tokenT = setTimeout(end, 1700);
    } else if (el) end();
    return;
  }
  if (!el) {
    el = document.createElement("div");
    el.id = "token";
    el.innerHTML = `<form class="tk-card" autocomplete="off">
      ${window.TOKEN_ART || ""}
      <h2>Enter your token</h2>
      <p>You need a token to use the macro. Join our Discord to get it.</p>
      <input type="text" id="tokenBox" maxlength="60" spellcheck="false" autocomplete="off" placeholder="Paste your token here" aria-label="Token" aria-describedby="tokenMsg">
      <p class="tk-msg" id="tokenMsg" role="status"></p>
      <button type="submit" class="btn acc" id="tokenGo">Unlock</button>
      <div class="tk-or"><span>No token yet?</span></div>
      <button type="button" class="btn" data-cmd="discord">${icon("link")}Join Discord</button>
      <small class="tk-link">discord.gg/rMU5AGkJhR</small></form>`;
    document.body.appendChild(el);
    $("form", el).onsubmit = (e) => {
      e.preventDefault();
      const text = $("#tokenBox").value.trim();
      if (!text) { $("#tokenMsg").textContent = "Type or paste your token first"; $("#tokenBox").focus(); return; }
      el.dataset.tried = 1;
      renderToken("busy");
      send("tokenTry", { text });
    };
    $("#tokenBox").oninput = () => { el.classList.remove("bad"); el.dataset.s = $("#tokenBox").value.trim() ? "type" : "ask"; $("#tokenMsg").textContent = ""; };
  }
  const busy = state === "busy" || state === "check";
  $("#tokenMsg").textContent = TOKEN_MSG[state] || "";
  $("#tokenBox").disabled = $("#tokenGo").disabled = busy;
  el.classList.toggle("bad", !busy && state !== "ask");
  el.dataset.s = state === "check" ? "ask" : state === "ask" || state === "busy" ? state : "bad";
  if (!busy) $("#tokenBox").focus();
}

$("#bCopy").onclick = () => {
  if (!S || !S.cfg.build.length) return toast("Add some steps first", "bad");
  send("copyText", { text: buildCode(S.cfg.build) });
  toast("Build code copied. Paste it to a friend", "good");
};
$("#bPaste").onclick = () => send("pasteBuild");

const HOVER_TIP = document.createElement("div");
HOVER_TIP.id = "hoverTip";
document.body.appendChild(HOVER_TIP);
document.addEventListener("mouseover", (e) => {
  const t = e.target.closest("[data-tip]");
  if (!t || !t.dataset.tip || document.body.classList.contains("dragging")) { HOVER_TIP.classList.remove("show"); return; }
  HOVER_TIP.textContent = t.dataset.tip;
  HOVER_TIP.classList.add("show");
  const r = t.getBoundingClientRect(), w = HOVER_TIP.offsetWidth, h = HOVER_TIP.offsetHeight;
  let y = r.top - h - 8;
  if (y < 6) y = r.bottom + 8;
  const side = $("#side").getBoundingClientRect().left, from = r.left >= side ? side + 6 : 6;
  const x = Math.max(from, Math.min(document.documentElement.clientWidth - w - 6, r.left + r.width / 2 - w / 2));
  HOVER_TIP.style.left = x + "px"; HOVER_TIP.style.top = y + "px";
});
document.addEventListener("mousedown", () => HOVER_TIP.classList.remove("show"));

function unitsTab(i) {
  $("#p-build").classList.toggle("area", i === 1);
  seg($("#unitsTabs"), ["Build order", "Placing Area"], i, (n) => {
    unitsTab(n);
    if (S) renderGridEd();
    $("#p-build").scrollTop = 0;
    try { localStorage.setItem("unitsTab", n); } catch (e) {}
  });
}
{ let t = 0; try { t = +localStorage.getItem("unitsTab") === 1 ? 1 : 0; } catch (e) {} unitsTab(t); }

function showCtab(id) {
  $$("#customTabs .tteam").forEach((b) => b.classList.toggle("on", b.dataset.ctab === id));
  $$("#p-custom .ctab").forEach((c) => c.classList.toggle("on", c.dataset.ctab === id));
  try { localStorage.setItem("ctab", id); } catch (e) {}
}
$("#customTabs").addEventListener("click", (e) => { const b = e.target.closest("[data-ctab]"); if (b) showCtab(b.dataset.ctab); });
(function drawChangelog() {
  const box = $("#changelogList");
  if (!box) return;
  const log = Array.isArray(window.CHANGELOG) ? window.CHANGELOG : [];
  if (!log.length) { box.innerHTML = '<p class="hint">Nothing here yet.</p>'; return; }
  box.innerHTML = log.map((u, n) =>
    '<div class="cl-ver">' +
      '<div class="cl-head"><b>' + esc(u.v) + '</b>' + (n === 0 ? '<span class="cl-new">Latest</span>' : '') +
      (u.date ? '<span class="muted">' + esc(u.date) + '</span>' : '') + '</div>' +
      '<ul>' + (u.items || []).map((t) => '<li>' + esc(t) + '</li>').join("") + '</ul>' +
    '</div>').join("");
})();
try { const t = localStorage.getItem("ctab"); if (t === "debug" || t === "multi") showCtab(t); } catch (e) {}

const DBG_STEPS = [
  ["Focus Roblox", "Brings Roblox to the front and puts the pointer on the camera click spot (400, 300)"],
  ["Zoom all the way in", "25 mouse-wheel notches up: first person"],
  ["Click", "Then closes a player's profile if the click opened one"],
  ["Read the minimap arrow", "Which way the camera faces, and how many degrees off up"],
  ["Turn to face up", "Holds an arrow key (or moves the mouse when the keys don't turn it) until the arrow points up"],
  ["Straighten exactly", "Taps the arrow keys until the arrow is within Close enough. Runs here even with Straighten the camera off"],
  ["Tilt down (drag down)", "Moves the pointer 100 px down: zoomed in, that tilts the camera down"],
  ["Zoom back out", "20 mouse-wheel notches down, pointer back to the click spot"],
  ["Clean up", "Closes a unit's menu or a player's profile the click opened"],
];
const DBG_WHOLE = [
  ["lineup", "Camera line-up", "Steps 1-9 as the macro runs them (Straighten only if it's on), up to 3 tries"],
  ["tp", "Teleport to spawn", "Opens the game's Settings, finds Teleport to Spawn and clicks it"],
  ["tplineup", "Teleport, then line up", "Exactly what happens before each round's walk"],
];
const DBG_PRIO = [
  ["prioread", "Read targeting", "Finds the button and reads it, opens its list and reads every row, marks them over Roblox for 5 s (yellow = button, pink = rows), then closes the list. Says if the rows match the order the macro expects. Picture in Logs\\prio_debug_….bmp"],
  ["prioset", "Set targeting", "Sets the open unit's targeting to the one picked above, the way the build order's Prio step does, and reads it back"],
];
let dbgNext = 1, dbgSlow = false;
try { dbgSlow = localStorage.getItem("dbgSlow") === "1"; } catch (e) {}

function renderDbg() {
  const row = (key, n, name, sub) => `<div class="item" data-dbg="${key}"><span class="num">${n}</span>
    <span class="txt">${esc(name)}<small>${esc(sub)}</small><span class="res"></span></span>
    <button class="dbg-go" title="Run this" aria-label="Run ${esc(name)}">${icon("play")}</button></div>`;
  $("#dbgSteps").innerHTML = DBG_STEPS.map((s, i) => row(i + 1, i + 1, s[0], s[1])).join("");
  $("#dbgWhole").innerHTML = DBG_WHOLE.map((w) => row(w[0], icon("camera"), w[1], w[2])).join("");
  $("#dbgPrio").innerHTML = DBG_PRIO.map((w) => row(w[0], icon("crosshair"), w[1], w[2])).join("");
  $$("#dbgWhole .num .i, #dbgPrio .num .i").forEach((i) => { i.style.width = i.style.height = "13px"; });
  $(".switch", $("#dbgSlow")).classList.toggle("on", dbgSlow);
  dbgMarkNext();
}
function dbgMarkNext() {
  $("#dbgNextN").textContent = dbgNext;
  $$("#dbgSteps .item").forEach((it) => it.classList.toggle("next", +it.dataset.dbg === dbgNext));
}
function dbgRun(steps) { send("dbg", { what: "steps", steps, gap: steps.length > 1 && dbgSlow ? 1500 : 0 }); }
$("#dbgSteps").addEventListener("click", (e) => { const b = e.target.closest(".dbg-go"); if (b) dbgRun([+b.closest(".item").dataset.dbg]); });
$("#dbgWhole").addEventListener("click", (e) => { const b = e.target.closest(".dbg-go"); if (b) send("dbg", { what: b.closest(".item").dataset.dbg }); });
let dbgPrioPick = "Strongest";
try { const v = localStorage.getItem("dbgPrioPick"); if (PRIOS.includes(v)) dbgPrioPick = v; } catch (e) {}
$("#dbgPrioPick").innerHTML = PRIOS.map((n, i) => `<option ${n === dbgPrioPick ? "selected" : ""}>${esc(n)}${i >= 7 ? " (Nightmare)" : ""}</option>`).join("");
$("#dbgPrioPick").onchange = (e) => { dbgPrioPick = PRIOS[e.target.selectedIndex]; try { localStorage.setItem("dbgPrioPick", dbgPrioPick); } catch (er) {} };
$("#dbgPrio").addEventListener("click", (e) => { const b = e.target.closest(".dbg-go"); if (b) send("dbg", { what: b.closest(".item").dataset.dbg, item: dbgPrioPick }); });
$("#dbgAll").addEventListener("click", () => dbgRun(DBG_STEPS.map((_, i) => i + 1)));
$("#dbgNext").addEventListener("click", () => dbgRun([dbgNext]));
$("#dbgClear").addEventListener("click", () => { dbgNext = 1; renderDbg(); });
$("#dbgSlow").addEventListener("click", (e) => {
  e.preventDefault();
  dbgSlow = !dbgSlow;
  $(".switch", $("#dbgSlow")).classList.toggle("on", dbgSlow);
  try { localStorage.setItem("dbgSlow", dbgSlow ? "1" : "0"); } catch (er) {}
});
function dbgShow(list, key, state, text) {
  const it = $(`${list} .item[data-dbg="${key}"]`);
  if (!it) return;
  it.classList.remove("run", "ok", "bad");
  it.classList.add(state);
  $(".res", it).textContent = state === "run" ? "Running…" : text || "";
}
renderDbg();

let ramLast = null;
window.ui = {
  gridBg(url) { S.gridBg = url; renderGridEd(); renderNmSpotsEd(); toast("Game picture taken", "good"); },
  init(state) {
    S = state;
    $("#ver").textContent = "Public";
    renderAll();
    buildTrail(); setDepth(0);
    (S.logs || []).forEach((l) => logLine(l[0], l[1]));
    let page = "dash"; try { page = localStorage.getItem("page") || "dash"; } catch (e) {}
    if (page === "units") page = "build";
    showPage(PAGES.some((p) => p[0] === page) || page === "look" ? page : "dash");
    ui.roblox(S.hasRoblox);
    document.body.classList.toggle("fool-units", (S.maxCount || 6) > 6);
    if (S.stats) ui.stats(S.stats);
    ui.loot(S.loot);
    ui.remnants(S.remnantsAll);
    ui.pearls(S.pearls);
    ui.nmLoot(S.nmLoot);
    setRun(S.run || "idle");
    if (S.token && S.token !== "ok") renderToken(S.token);
  },
  token(state) { if (S) renderToken(state); },
  log(time, msg) { logLine(time, msg); },
  timers(list) { heroTimers = (list || []).map(([name, left, gap, n]) => ({ name, due: Date.now() + Math.max(0, +left || 0), gap: +gap || 0, n: +n || 0 })); renderHeroTimers(); },
  result(r) { komaResult(r); },
  ndElems(text) { S.cfg.ndSlotElems = text; ndElemAt = 0; renderNdElems(); const b = $("#ndElemAuto"); if (b) b.disabled = false; },
  ndHave(text) { S.cfg.ndHave = text; renderNdHave(); },
  wide(px) { document.documentElement.classList.toggle("nd-wide", +px > 0); document.documentElement.style.setProperty("--wide", (+px || 0) + "px"); },
  strip(on) { document.documentElement.classList.toggle("strip", !!+on); },
  step(text) { komaAt(text); $("#heroStep").innerHTML = text ? "<b>" + esc(text.charAt(0).toUpperCase() + text.slice(1)) + "</b>" : ""; },
  status(state) { setRun(state); },
  stats(o) {
    $("#sRuns").textContent = o.inf ? o.infRuns : o.runs;
    $("#sRuns").nextElementSibling.textContent = o.inf ? "Rounds" : "Stages";
    $("#sRate").textContent = o.wins + o.losses ? Math.round(o.wins / (o.wins + o.losses) * 100) + "%" : "–";
    $("#sRooms").textContent = o.rooms;
    $("#sChests").textContent = o.chests;
    $("#sClears").textContent = o.inf ? (+o.infBest || "–") : o.ic ? o.floors : o.dungeons;
    $("#sClears").nextElementSibling.textContent = o.inf ? "Best wave" : o.ic ? "Floors" : "Dungeons";
    $("#sHour").textContent = o.perHour;
    $("#sNdNormal").textContent = Number(o.ndNormal || 0).toLocaleString();
    $("#sNdRare").textContent = Number(o.ndRare || 0).toLocaleString();
    $("#heroTime").textContent = o.elapsed ? (o.inf ? `${o.infRuns} round${+o.infRuns === 1 ? "" : "s"}. ` : `${o.wins} won, ${o.losses} lost. `) + `Running for ${o.elapsed}` : "";
  },
  loot(list) {
    const el = $("#loot");
    if (!el) return;
    if (!el.onwheel) el.onwheel = (e) => { if (!e.deltaX) { el.scrollLeft += e.deltaY; e.preventDefault(); } };
    el.innerHTML = list && list.length
      ? list.map(([n, c]) => `<span class="chip-l">${esc(n)}<b>×${Number(c).toLocaleString()}</b></span>`).join("")
      : '<span class="loot-none">Nothing yet. What your chests give shows up here</span>';
  },
  remnants(n) {
    const b = $("#lootAll b");
    if (b) b.textContent = Number(n || 0).toLocaleString();
  },
  pearls(o) {
    if (!o) return;
    const fmt = (n) => Number(n || 0).toLocaleString();
    $("#sPearls").textContent = fmt(o.session);
    $("#sPearlLast").textContent = +o.last > 0 ? "+" + fmt(o.last) : (+o.rounds || +o.missed) ? "not read" : "–";
    const b = $("#pearlAll b");
    if (b) b.textContent = fmt(o.all);
  },
  nmLoot(o) {
    if (!o) return;
    const fmt = (n) => Number(n || 0).toLocaleString();
    const c = $("#candyAll b"), t = $("#ticketAll b");
    if (c) c.textContent = fmt(o.candy);
    if (t) t.textContent = fmt(o.ticket);
    $("#nmCandy").textContent = fmt(o.sCandy);
    $("#nmTicket").textContent = fmt(o.sTicket);
  },
  map(name, depth, tot, floor, cleared, label, diff) {
    if (+tot && +tot !== total) { total = +tot; buildTrail(); }
    const known = name && name !== "Unknown";
    $("#mapName").textContent = known ? name : "Unknown map";
    $("#mapNote").textContent = known ? "" : "Reading the map name…";
    const ic = (floor !== undefined && floor !== null && floor !== "") || !!label;
    $(".progress").style.display = ic ? "none" : "";
    $(".trail-head").style.marginBottom = ic ? "0" : "";
    if (label) $("#depthText").innerHTML = label;
    else if (ic) $("#depthText").innerHTML = (diff ? `<span class="diff ${diff === "Hard" ? "hard" : ""}">${esc(diff)}</span>` : "")
      + `Floor <em>${+floor > 0 ? +floor : "–"}</em>${+cleared ? ` · ${+cleared} cleared` : ""}`;
    else setDepth(depth);
  },
  toast(msg, kind) { toast(msg, kind); },
  roblox(on) { document.body.classList.toggle("has-roblox", !!on); },
  ram(d) {
    const size = (mb) => mb >= 1024 ? (mb / 1024).toFixed(1) + " GB" : Math.round(mb) + " MB";
    ramLast = d;
    if ($("#ramRows .sorting")) return;
    const rows = d.rows || [], box = $("#ramRows"), teams = (S && S.teams && S.teams.list) || [{ name: "Team 1" }];
    const view = +((S && S.cfg.multiView) || 0), head = $("#multiView");
    if (document.activeElement !== head) head.value = view;
    head.onchange = () => { setVal("multiView", +head.value); head.blur(); window.ui.ram(ramLast); };
    const sets = view && S ? (view === 1 ? boxSaves().map((s) => [s.name, s.box.join(",")]) : nmSetups().map((s) => [s.name, s.txt])) : [];
    const pickKey = view === 1 ? "multiAreas" : "multiSpots";
    const picks = Object.fromEntries(String((S && S.cfg[pickKey]) || "").split("|").filter(Boolean).map((e) => [e.slice(0, e.indexOf("=")), e.slice(e.indexOf("=") + 1)]));
    const mine = !view || !S ? "" : view === 1 ? placeBox().join(",") : nmSpotsText(nmSpotsGet());
    const key = JSON.stringify([rows.map((r) => [r.id, r.main, r.name, r.n, r.team, r.leech, r.tally]), teams.map((t) => t.name), view, sets, picks, mine]);
    if (box.dataset.key !== key) {
      box.dataset.key = key;
      const setPick = (r) => {
        const at = r.n === 1 ? sets.findIndex((s) => s[1] === mine) : sets.findIndex((s) => s[0] === picks[r.n]);
        const none = r.n > 1 ? "Same as main" : view === 1 ? "Not a saved area" : mine ? "Not a saved setup" : "No spots picked";
        return '<select data-n="' + r.n + '" aria-label="' + esc((view === 1 ? "Placing area for " : "Defense spots for ") + r.name) + '" data-tip="' + (view === 1 ? "Save areas on the Units page: Placing Area" : "Save setups in ModeConfig: Nightmare, My defense spots") + '">' +
          '<option value="-1">' + none + "</option>" + sets.map((s, i) => '<option value="' + i + '"' + (i === at ? " selected" : "") + ">" + esc(s[0]) + "</option>").join("") +
          (sets.length ? "" : "<option disabled>Nothing saved yet</option>") + "</select>";
      };
      const pick = (r) => !r.n ? "" : view ? setPick(r) : '<select data-n="' + r.n + '" aria-label="Build order for ' + esc(r.name) + '" data-tip="The team (units and build order) from the Units page">' +
        (r.n > 1 ? '<option value="0">Same as main</option>' : "") +
        teams.map((t, i) => '<option value="' + (i + 1) + '"' + (+r.team === i + 1 ? " selected" : "") + ">" + esc(t.name) + "</option>").join("") + "</select>";
      const leech = (r) => !r.n ? "" : '<button class="leech' + (+r.leech ? " on" : "") + '" data-n="' + r.n + '" aria-pressed="' + !!+r.leech + '" aria-label="' + esc(r.name) + ' leeches" data-tip="Leech: ' + (+r.leech ? "On" : "Off") + '">L</button>';
      const movable = rows.length > 1 && rows.every((r) => r.n);
      const crown = (r) => rows.length < 2 ? "" : '<button class="leech crown' + (+r.main ? " on" : "") + '" data-id="' + r.id + '" aria-pressed="' + !!+r.main + '" aria-label="' + (+r.main ? esc(r.name) + " is the main window" : "Make " + esc(r.name) + " the main window") + '" data-tip="' + (+r.main ? "Main window" : "Make this the main window") + '">' + icon("crown") + "</button>";
      const row = (name, extra, tag, acct) => '<div class="row' + (acct ? " acct" + (movable ? " drag" : "") : "") + '"' + (acct ? ' data-id="' + acct.id + '"' : "") + ">" + (acct && movable ? '<span class="grip" data-tip="Drag to move this account">' + icon("grip-vertical") + "</span>" : "") + '<div class="lbl">' + esc(name) + (tag || "") + "</div>" + extra + "<b></b></div>";
      box.innerHTML = rows.length
        ? '<div class="accts">' + rows.map((r) => row(r.name, pick(r), crown(r) + leech(r) + (r.tally ? "<small>" + esc(r.tally) + "</small>" : ""), r)).join("") + "</div>" + (rows.length > 1 ? row("All Robloxes together", "") : "")
        : '<p class="hint">No Roblox open</p>';
      if (movable) sortable(box.querySelector(".accts"), () => {
        delete box.dataset.key;
        send("multiOrder", { ids: [...box.querySelectorAll(".acct")].map((el) => +el.dataset.id) });
      });
      box.querySelectorAll(".crown").forEach((el) => { el.onclick = () => {
        if (el.classList.contains("on")) return;
        const id = +el.dataset.id;
        send("multiMain", { id });
        ramLast.rows.forEach((r) => { r.main = +r.id === id ? 1 : 0; });
        window.ui.ram(ramLast);
      }; });
      box.querySelectorAll(".leech:not(.crown)").forEach((el) => { el.onclick = () => {
        const on = !el.classList.contains("on");
        el.classList.toggle("on", on); el.setAttribute("aria-pressed", on);
        el.dataset.tip = HOVER_TIP.textContent = "Leech: " + (on ? "On" : "Off");
        send("multiLeech", { n: +el.dataset.n, on: on ? 1 : 0 });
      }; });
      box.querySelectorAll("select").forEach((el) => { el.onchange = () => {
        const n = +el.dataset.n, s = sets[+el.value];
        if (!view) return send("multiTeam", { n, i: +el.value });
        if (n > 1) {
          if (s) picks[n] = s[0]; else delete picks[n];
          setVal(pickKey, Object.keys(picks).map((k) => k + "=" + picks[k]).join("|"));
        } else if (s && view === 1) {
          const b = s[1].split(",").map(Number);
          setVal("placeBox", b.every((v, i) => v === BOX_DEF[i]) ? "" : s[1]);
          const cc = fitCut(placeCut(), b); if (cc) setVal("placeCut", cc.join(","));
          renderGridEd();
        } else if (s) { setVal("nmSpots", s[1]); renderNmSpotsEd(); }
        window.ui.ram(ramLast);
      }; });
    }
    box.querySelectorAll(".row > b").forEach((b, i) => {
      const mb = i < rows.length ? rows[i].mb : d.sum;
      b.textContent = mb ? size(mb) : "?";
    });
    $("#ramFree").textContent = d.total ? size(d.free) : "?";
    $("#ramOf").textContent = d.total ? "of " + size(d.total) + " in total" : "";
    const used = d.total ? 100 * (1 - d.free / d.total) : 0;
    $("#ramBar").style.width = used + "%";
    $("#ramFree").classList.toggle("low", used >= 90);
  },
  units(slots, build, max) {
    S.cfg.slots = slots; S.cfg.build = build; S.maxCount = +max || 6;
    document.body.classList.toggle("fool-units", S.maxCount > 6);
    builderState();
    renderUnits(); renderBuild();
  },
  multiCfg(d) {
    const area = d.placeBox !== (S.cfg.placeBox || "");
    Object.assign(S.cfg, d);
    if (area) { const cc = fitCut(placeCut(), placeBox()); if (cc) setVal("placeCut", cc.join(",")); renderGridEd(); }
    renderNmSpotsEd();
  },
  teams(info) { S.teams = info; renderTeams(); renderBuild(); if (ramLast) window.ui.ram(ramLast); },
  spotMap(name) {
    if (!S || !S.maps.includes(name) || name === spotMap) return;
    spotMapSet(name);
  },
  spotShot(map, url) { if (map === spotMap) { spotShot = url; spotThumbDraw(); } },
  spotViewOff() { spotViewHide(); },
  spots(map, list, walkKind, walkText, shot) {
    if (map !== spotMap) return;
    spotPts = list; spotShot = shot || "";
    spotThumbDraw(); spotDotsDraw();
    const el = $("#spotList");
    el.innerHTML = list.length ? list.map((p, i) => `
      <div class="item drag" data-i="${i}"><span class="grip">${icon("grip-vertical")}</span><span class="num">${i + 1}</span><span class="txt">${p.length > 2 ? `Box ${p[2] - p[0]} × ${p[3] - p[1]}<small>x ${p[0]}–${p[2]}, y ${p[1]}–${p[3]}</small>` : `x ${p[0]}, y ${p[1]}`}</span>
        <span class="acts"><button class="del" data-a="del" aria-label="Remove">${icon("x")}</button></span>
      </div>`).join("")
      : `<div class="empty">No spots for ${esc(map)}. The placement pattern does the work.</div>`;
    el.onclick = (e) => {
      const b = e.target.closest("button[data-a]"); if (!b) return;
      send("spotEdit", { map: spotMap, i: +b.closest(".item").dataset.i + 1, a: b.dataset.a });
    };
    sortable(el, (from, to) => send("spotMove", { map: spotMap, from: from + 1, to: to + 1 }));
    const w = $("#walkInfo");
    w.className = "walk " + walkKind;
    $("span", w).textContent = walkText;
  },
  refresh(state) {
    S = state;
    renderAll();
    if ($(".page.on")?.id === "p-spots") send("spots", { map: spotMap });
  },
  importAsk(from, parts) {
    const rows = parts.map((p) => `<label class="toggle" data-id="${p.id}"><span>${esc(p.label)}<small>${esc(p.detail)}</small></span><i class="switch ${p.on ? "on" : ""}"></i></label>`).join("");
    modal("Import settings", `<p class="sub">From ${esc(from)}. Your current settings are replaced for what you pick.</p><div class="list scroll" style="max-height:400px">${rows}</div>`, "Import", (m) => {
      const picked = $$(".toggle", m).filter((t) => $(".switch", t).classList.contains("on")).map((t) => t.dataset.id);
      if (!picked.length) { toast("Pick at least one thing to import", "bad"); return false; }
      send("importDo", { parts: picked });
    });
  },
  pasteSpots(text) {
    const got = nmSetupFromCode(text);
    if (!got) return modal("Paste a setup code", `<p class="sub">Paste the code here with Ctrl+V. It starts with "AA spots"</p>
      <textarea id="spotCodeIn" spellcheck="false" placeholder="AA spots (Floor 40): Wall=400,300,1;420,300|Decoy=380,250"></textarea>`, "Next", (m) => {
        const t = $("#spotCodeIn", m).value;
        if (!nmSetupFromCode(t)) { toast('That isn\'t a setup code. It starts with "AA spots"', "bad"); return false; }
        setTimeout(() => ui.pasteSpots(t), 0);
      }), setTimeout(() => $("#spotCodeIn")?.focus(), 30);
    const list = NM_SPOT_ITEMS.filter((n) => got.all[n].length).map((n, i) => {
      const turned = got.all[n].filter((p) => p[2]).length;
      return `<div class="item sm"><span class="num">${i + 1}</span><span class="txt">${esc(n)}: ${got.all[n].length} spot${got.all[n].length === 1 ? "" : "s"}${turned ? ` (${turned} turned)` : ""}</span></div>`;
    }).join("");
    const mine = NM_SPOT_ITEMS.reduce((t, k) => t + nmSpotsGet()[k].length, 0);
    modal("Use this setup?", `<p class="sub">${mine ? `Its spots replace your ${mine} spot${mine === 1 ? "" : "s"}.` : "You have no spots yet."} Type a name to keep it in Saved setups too (leave it empty to just use it).</p>
      <div class="list scroll" style="max-height:200px">${list}</div>
      <input type="text" id="spotCodeName" maxlength="24" style="width:100%;margin-top:8px" placeholder="Name (optional)" value="${esc(got.name)}">`, "Use it", (m) => {
      const name = $("#spotCodeName", m).value.replace(/[~:|=,;]/g, " ").trim().slice(0, 24);
      if (name) {
        const all = nmSetups(), at = all.findIndex((s) => s.name.toLowerCase() === name.toLowerCase());
        if (at >= 0) all[at] = { name, txt: got.txt };
        else if (all.length >= NM_SETUP_MAX) { toast(`You have ${NM_SETUP_MAX} saved setups: delete one first, or leave the name empty`, "bad"); return false; }
        else all.push({ name, txt: got.txt });
        nmSetupsSave(all);
      }
      setVal("nmSpots", got.txt); nmSel = -1; renderNmSpotsEd();
      toast(name ? `Setup "${name}" pasted and saved` : "Setup pasted", "good");
    });
  },
  pasteBuild(text) {
    const steps = /aa build/i.test(text || "") ? parseBuildCode(text) : [];
    if (!steps.length) return modal("Paste a build code", `<p class="sub">Paste the code here with Ctrl+V. It starts with "AA build:"</p>
      <textarea id="codeIn" spellcheck="false" placeholder="AA build: P1x2u2 P6x1umax"></textarea>`, "Next", (m) => {
        const t = $("#codeIn", m).value;
        if (!parseBuildCode(t).length) { toast('That isn\'t a build code. It starts with "AA build:"', "bad"); return false; }
        setTimeout(() => ui.pasteBuild(/aa build/i.test(t) ? t : "AA build: " + t), 0);
      }), setTimeout(() => $("#codeIn")?.focus(), 30);
    const list = steps.map((st, i) => `<div class="item sm"><span class="num">${i + 1}</span><span class="txt">${esc(stepText(st))}</span></div>`).join("");
    const mine = S.cfg.build.length;
    modal("Use this build order?", `<p class="sub">${mine ? `It replaces your ${mine} step${mine === 1 ? "" : "s"}.` : "Your build order is empty."}</p><div class="list scroll" style="max-height:250px">${list}</div>`, "Use it", () => {
      S.cfg.build.length = 0; S.cfg.build.push(...steps);
      send("build", { steps: S.cfg.build }); renderBuild(); buildOn();
      toast(`Build order set: ${steps.length} step${steps.length === 1 ? "" : "s"}`, "good");
    });
  },
  set(key, value) { S.cfg[key] = value; },
  dbgBusy(on) { document.body.classList.toggle("dbg-busy", !!+on); },
  dbgStep(n, state, text) {
    dbgShow("#dbgSteps", n, state, text);
    if (state !== "run") { dbgNext = +n % DBG_STEPS.length + 1; dbgMarkNext(); }
  },
  dbgWhole(what, state, text) { dbgShow(DBG_PRIO.some((w) => w[0] === what) ? "#dbgPrio" : "#dbgWhole", what, state, text); },
};

fillIcons();
buildRail();
send("ready");

if (!host) setTimeout(() => window.ui.init(window.DEMO || {
  version: "3.0", maps: ["Ant Kingdom", "Snowy Town", "Unknown"], patterns: ["Spiral", "Circle", "Grid", "Random", "Line"],
  roomKeys: ["Rare_Chest", "Chest", "Hoard", "Shop", "Shrine", "Boss", "None"], roomNames: ["Rare chest", "Chest", "Hoard", "Shop", "Shrine", "Boss", "(nothing)"],
  curses: ["Flying", "Wind", "Money", "Health", "Exploding", "Shielding", "Regen"], speeds: ["Super fast (1s)", "Fast (1.5s)"],
  upNames: ["no upgrades", "upgrade each 1 time", "upgrade each to max"], upValues: [0, 1, -1], hasRoblox: false,
  cfg: { slots: Array.from({ length: 6 }, (_, i) => ({ on: i < 5 ? 1 : 0, count: 2, prio: i + 1, up: 1, limit: 0, hill: 0, farm: 0 })), pattern: "Spiral", retries: 3,
    build: [], route: ["Rare_Chest", "Chest", "Shop", "Hoard", "Shrine", "Boss"], curseRank: ["Flying", "Money", "Health", "Shielding", "Regen", "Wind", "Exploding"],
    foolMatch: 0, foolImg: 0, foolFreeze: 80, foolCards: [], skipWorst: 5, denyShrine: { Burst: 0, Armor: 0, Chaos: 1, Vamparism: 0, Frenzy: 0, Eruption: 0, Vitality: 0 }, placeSpeed: 1, accent: "Crimson", orderOn: 1, orderRepeat: 1, order: [{ mode: "Dungeon", mins: 120 }, { mode: "Fool's Hunt", mins: 120 }] },
}), 50);
