"use strict";

const root = document.querySelector("#app");
const toast = document.querySelector("#toast");
const demoPassword = "unidoc-demo";
const demoDay = "2026-12-01";
const brandDescription = "Деканаттың цифрлық құжат айналымы";
const monthNames = ["қаңтар", "ақпан", "наурыз", "сәуір", "мамыр", "маусым", "шілде", "тамыз", "қыркүйек", "қазан", "қараша", "желтоқсан"];

const profiles = {
  deanery: { name: "Дана Серікқызы", role: "Деканат маманы", email: "deanery@demo.invalid", unit: "Деканат" },
  student: { name: "Айша Ермек", role: "Студент", email: "student@demo.invalid", unit: "Ақпараттық жүйелер" },
  executor: { name: "Ерлан Сапар", role: "Орындаушы", email: "executor@demo.invalid", unit: "Академиялық бөлім" },
  management: { name: "Салтанат Нұрлан", role: "Басшылық", email: "management@demo.invalid", unit: "Академиялық бөлім" },
  admin: { name: "Мәдина Асқар", role: "Әкімші", email: "admin@demo.invalid", unit: "Жүйе әкімшілігі" },
};
const stages = {
  draft: ["Жоба", "neutral"],
  registered: ["Тіркелген", ""],
  review: ["Қаралуда", "info"],
  assigned: ["Тағайындалған", "info"],
  inprogress: ["Орындалуда", "warning"],
  returned: ["Қайтарылған", "urgent"],
  completed: ["Аяқталған", "success"],
  archived: ["Архивте", "neutral"],
};
const transitions = {
  draft: ["registered", "Тіркеу"],
  registered: ["review", "Қарауға жіберу"],
  review: ["inprogress", "Орындауды бастау"],
  assigned: ["inprogress", "Орындауды бастау"],
  returned: ["assigned", "Қайта орындауға жіберу"],
  inprogress: ["completed", "Орындалды"],
};
const directions = ["Кіріс", "Шығыс", "Ішкі"];
const types = ["Өтініш", "Қызметтік жазба", "Бұйрық жобасы", "Хат"];
const priorities = ["Төмен", "Қалыпты", "Жоғары", "Шұғыл"];
const departments = ["Деканат", "Академиялық бөлім", "Оқу бөлімі"];

const seed = [
  { id: 101, number: "КІР-2026-0142", title: "Академиялық демалыс туралы өтініш", type: "Өтініш", direction: "Кіріс", status: "review", priority: "Қалыпты", owner: "student", date: "2026-12-01", due: "2026-12-04", unit: "Деканат", description: "Академиялық демалыс беру мүмкіндігін қарастыру туралы оқу мысалы." },
  { id: 102, number: "ІШК-2026-0087", title: "Емтихан кестесін бекіту", type: "Бұйрық жобасы", direction: "Ішкі", status: "inprogress", priority: "Жоғары", owner: "deanery", date: "2026-12-01", due: "2026-12-06", unit: "Академиялық бөлім", assignee: "executor", description: "Қысқы сессия кестесін кафедралармен келісіп, бекітуге ұсыну." },
  { id: 103, number: "ШЫҒ-2026-0031", title: "Оқу үлгерімі туралы ресми хат", type: "Хат", direction: "Шығыс", status: "completed", priority: "Төмен", owner: "deanery", date: "2026-11-27", due: "2026-12-02", unit: "Оқу бөлімі", assignee: "executor", description: "Сұрауға сәйкес оқу үлгерімі туралы жиынтық жауап." },
  { id: 104, number: "КІР-2026-0139", title: "Анықтама алу туралы өтініш", type: "Өтініш", direction: "Кіріс", status: "completed", priority: "Қалыпты", owner: "student", date: "2026-11-25", due: "2026-11-28", unit: "Деканат", description: "Университетте оқитынын растайтын анықтаманы алу." },
  { id: 105, number: "ІШК-2026-0082", title: "Кафедраның айлық есебі", type: "Қызметтік жазба", direction: "Ішкі", status: "registered", priority: "Қалыпты", owner: "management", date: "2026-11-24", due: "2026-11-30", unit: "Академиялық бөлім", assignee: "executor", description: "Қараша айында атқарылған жұмыстардың қысқаша есебі." },
  { id: 106, number: "ШЫҒ-2026-0029", title: "Оқу жүктемесі бойынша жауап", type: "Хат", direction: "Шығыс", status: "archived", priority: "Қалыпты", owner: "deanery", date: "2026-11-15", due: "2026-11-23", unit: "Оқу бөлімі", description: "Оқу жүктемесін бөлу бойынша аяқталған хат алмасу." },
];
const seedApprovals = [{ id: 1, documentId: 102, title: "Емтихан кестесін бекіту", received: "2026-12-01", result: "" }];
const seedNotices = [
  { id: 1, documentId: 102, recipients: ["deanery", "executor", "management", "admin"], title: "Емтихан кестесі жаңартылды", detail: "ІШК-2026-0087 құжаты орындалу сатысына өтті.", date: "2026-12-01", read: [] },
  { id: 2, documentId: 101, recipients: ["student", "deanery", "admin"], title: "Өтінішіңіз қаралуда", detail: "Құжаттың жаңа мәртебесі тіркелді.", date: "2026-12-01", read: [] },
];
const defaults = { documents: seed, approvals: seedApprovals, notices: seedNotices };
const storageKey = "unidoc-lab09-demo-v1";

function readStorage(kind, key) {
  try { return window[kind].getItem(key); } catch { return null; }
}

function writeStorage(kind, key, value) {
  try {
    if (value === null) window[kind].removeItem(key);
    else window[kind].setItem(key, value);
  } catch {
    // The demo stays functional in memory when browser storage is unavailable.
  }
}

function loadData() {
  try { return JSON.parse(readStorage("localStorage", storageKey)) || structuredClone(defaults); }
  catch { return structuredClone(defaults); }
}

let data = loadData();
let session = readStorage("sessionStorage", storageKey) || readStorage("localStorage", storageKey + "-role");
let theme = readStorage("localStorage", storageKey + "-theme") === "dark" ? "dark" : "light";
let filters = { query: "", direction: "", status: "" };
let calendarOffset = 0;
let activeDetailTab = "about";
let lastDetailId = null;
let toastTimer;

const titleMap = {
  home: "Басты бет", documents: "Барлық құжат", search: "Іздеу", create: "Құжат тіркеу",
  detail: "Құжат туралы", edit: "Құжатты өңдеу", tasks: "Тапсырмалар", approvals: "Келісу",
  deadlines: "Мерзімдер", archive: "Мұрағат", reports: "Есептер мен талдау", admin: "Басқару панелі",
  notices: "Хабарландырулар", profile: "Профиль", sitemap: "Сайт картасы",
};
const navGroups = [
  ["Жұмыс кеңістігі", [["home", "home"], ["documents", "files"], ["create", "plus"], ["search", "search"], ["sitemap", "folder"]]],
  ["Үрдістер", [["tasks", "check"], ["approvals", "check"], ["deadlines", "clock"], ["archive", "archive"]]],
  ["Талдау", [["reports", "chart"], ["admin", "shield"]]],
  ["Жеке бөлім", [["notices", "bell"], ["profile", "user"]]],
];

const htmlEscapes = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" };
const escapeHtml = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => htmlEscapes[char]);
const icon = (name) => `<svg class="icon" aria-hidden="true"><use href="#${name}"></use></svg>`;
const button = (name, label, glyph, extra = "") =>
  `<button type="button" class="icon-button" data-act="${name}" aria-label="${label}" title="${label}">${icon(glyph)}${extra}</button>`;
const link = (page, label, glyph = "", className = "button") =>
  `<a class="${className}" href="#${page}">${glyph ? icon(glyph) : ""}<span>${label}</span></a>`;
const tileIcon = (glyph) => `<span class="tile-icon">${icon(glyph)}</span>`;
const brand = () => `<span class="brand"><img alt="AIU" src="assets/aiu-mark.png" width="42" height="42"><span><strong>UniDoc <em>Space</em></strong><small>${brandDescription}</small></span></span>`;
const heading = (title, text) => `<div class="tight"><h1>${title}</h1><p class="muted">${text}</p></div>`;
const empty = (glyph, title, text = "") => `<div class="empty">${icon(glyph)}<strong>${title}</strong>${text ? `<p>${text}</p>` : ""}</div>`;
const panel = (title, content, action = "") => `<section class="card"><div class="card-head"><h2>${title}</h2>${action}</div>${content}</section>`;
const dateText = (value) => value ? value.split("-").reverse().join(".") : "Мерзім қойылмаған";
const badge = (status) => `<span class="badge ${stages[status][1]}">${stages[status][0]}</span>`;
const user = () => Object.hasOwn(profiles, session) ? profiles[session] : null;
const isStudent = () => session === "student";
const canManage = () => session === "admin" || session === "deanery";
const canTasks = () => canManage() || session === "executor";
const canApprovals = () => session === "admin" || session === "management";
const canReports = () => canManage() || session === "management";
const permissions = {
  create: () => canManage() || isStudent(), edit: canManage, tasks: canTasks,
  approvals: canApprovals, deadlines: canReports, archive: canManage,
  reports: canReports, admin: () => session === "admin",
};

function pageTitle(page) {
  if (page === "documents" && isStudent()) return "Өтініштерім";
  if (page === "create" && isStudent()) return "Өтініш беру";
  if (page === "tasks" && session === "executor") return "Менің тапсырмаларым";
  return Object.hasOwn(titleMap, page) ? titleMap[page] : "Бет табылмады";
}

function getRoute() {
  const [page = "", id] = location.hash.slice(1).split("/");
  return { page: page || (user() ? "home" : "login"), id: Number(id) };
}

function go(page) {
  if (location.hash === "#" + page) render();
  else location.hash = page;
}

function ownedDocuments() {
  if (isStudent()) return data.documents.filter((document) => document.owner === "student");
  if (session === "executor") {
    return data.documents.filter((document) => document.assignee === "executor" || document.owner === "executor");
  }
  return data.documents;
}

const activeDocuments = () => ownedDocuments().filter((document) => document.status !== "archived");
const inbox = () => data.notices.filter((notice) => notice.recipients.includes(session));
const unread = () => inbox().filter((notice) => !notice.read.includes(session)).length;

function showToast(message) {
  toast.textContent = message;
  toast.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { toast.hidden = true; }, 3400);
}

function saveData() {
  writeStorage("localStorage", storageKey, JSON.stringify(data));
}

function renderLogin() {
  return `<main id="content" class="login-layout" tabindex="-1">
    <section class="login-story">
      ${brand()}
      <span class="eyebrow">Бір кеңістік. Ортақ нәтиже.</span>
      <h2>Құжат айналымы<br>енді <em>айқын.</em></h2>
      <p>Деканаттың күнделікті жұмысын реттеп, әр құжаттың қозғалысын бір жерден бақылаңыз.</p>
    </section>
    <section class="login-main">
      <div class="login-top">${brand()}${button("theme", "Тақырып ауыстыру", theme === "dark" ? "sun" : "moon")}</div>
      <section class="card login-card stack" aria-labelledby="login-heading">
        <div class="tight"><span class="eyebrow">Қош келдіңіз</span><h1 id="login-heading">Жұмыс кеңістігіне кіру</h1><p class="muted">Жалғастыру үшін оқу профилін таңдаңыз.</p></div>
        <form id="login-form" class="stack">
          <div class="demo-selector">
            <label for="demo-profile">Демо профиль</label>
            <select id="demo-profile"><option value="">Рөлді таңдаңыз</option>${Object.entries(profiles).map(([id, profile]) => `<option value="${id}">${profile.role}</option>`).join("")}</select>
          </div>
          <div class="fields">
            <div class="field"><label for="email">Электрондық пошта</label><input id="email" name="email" type="email" autocomplete="username" placeholder="student@demo.invalid" required></div>
            <div class="field"><label for="password">Құпиясөз</label><div class="login-password"><input id="password" name="password" type="password" autocomplete="current-password" placeholder="Құпиясөзіңізді енгізіңіз" required><button type="button" class="password-toggle" data-act="toggle-password">Көрсету</button></div></div>
            <label><input type="checkbox" name="remember"> Мені есте сақтау</label>
          </div>
          <p class="login-status" role="alert" hidden></p>
          <button class="button primary" type="submit">Жүйеге кіру ${icon("arrow")}</button>
        </form>
      </section>
      <p class="login-note muted">${icon("shield")}<span>Мобильді прототип · оқу деректері. Рөлді таңдағанда демо кіру деректері автоматты толтырылады.</span></p>
      <p class="auth-footer">UniDoc Space · Құжат. Бақылау. Нәтиже.</p>
    </section>
  </main>`;
}

function navigationLinks(page, className) {
  return navGroups.map(([label, items]) => {
    const visible = items.filter(([item]) => !permissions[item] || permissions[item]());
    if (!visible.length) return "";
    return `<span class="eyebrow">${label}</span>${visible.map(([item, glyph]) => {
      const active = item === page;
      return `<a class="${className}${active ? " active" : ""}" href="#${item}"${active ? ' aria-current="page"' : ""}>${icon(glyph)}<span>${pageTitle(item)}</span></a>`;
    }).join("")}`;
  }).join("");
}

function shell(page, content) {
  const selected = page === "detail" || page === "edit" || page === "archive" ? "documents" : page;
  const tabs = [["home", "home", "Басты бет"], ["documents", "files", isStudent() ? "Өтініштерім" : "Құжаттар"], ["notices", "bell", "Хабарлар"], ["profile", "user", "Профиль"]];
  if (permissions.create()) tabs.splice(2, 0, ["create", "plus", isStudent() ? "Өтініш беру" : "Тіркеу"]);
  const count = unread();
  return `<div class="shell">
    <header class="topbar">
      ${button("menu", "Мәзірді ашу", "menu")}
      <a class="topbar-brand" href="#home" aria-label="UniDoc Space басты беті">${brand()}</a>
      <div class="topbar-name"><small>UniDoc Space</small><strong>${pageTitle(page)}</strong></div>
      <a class="icon-button" href="#search" aria-label="Құжатты іздеу">${icon("search")}</a>
      ${button("theme", "Тақырып ауыстыру", theme === "dark" ? "sun" : "moon")}
      <a class="icon-button" href="#notices" aria-label="Хабарландырулар${count ? `, ${count} оқылмаған` : ""}">${icon("bell")}${count ? `<span aria-hidden="true" class="count">${count}</span>` : ""}</a>
    </header>
    <main class="content" id="content" tabindex="-1">${content}</main>
    <nav class="bottom-tabs" aria-label="Жылдам навигация">${tabs.map(([item, glyph, label]) => {
      const active = item === selected;
      return `<a class="tab${active ? " active" : ""}" href="#${item}"${active ? ' aria-current="page"' : ""}>${icon(glyph)}<span>${label}</span></a>`;
    }).join("")}</nav>
    <dialog class="drawer" aria-label="Негізгі мәзір">
      <div class="drawer-header">${brand()}${button("close-menu", "Мәзірді жабу", "close")}</div>
      <nav class="drawer-links" aria-label="Негізгі мәзір">${navigationLinks(page, "drawer-link")}</nav>
    </dialog>
  </div>`;
}

function docRow(document) {
  const glyph = { "Кіріс": "in", "Шығыс": "out", "Ішкі": "files" }[document.direction] || "files";
  return `<li><a class="doc-row" href="#detail/${document.id}">
    ${tileIcon(glyph)}
    <span class="doc-summary"><span class="doc-number">${escapeHtml(document.number)}</span><strong>${escapeHtml(document.title)}</strong><small>${document.direction} · ${dateText(document.date)}</small>${badge(document.status)}</span>
    ${icon("chevron")}
  </a></li>`;
}

const documentList = (items, message = "Құжат табылмады.") =>
  items.length ? `<ul class="list">${items.map(docRow).join("")}</ul>` : empty("files", message, "Басқа іздеу шарттарын қолданып көріңіз.");

function renderCalendar(documents) {
  const today = new Date(demoDay + "T12:00:00");
  const date = new Date(today.getFullYear(), today.getMonth() + calendarOffset, 1);
  const isoMonth = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`;
  const start = (date.getDay() + 6) % 7;
  const total = new Date(date.getFullYear(), date.getMonth() + 1, 0).getDate();
  const month = `${monthNames[date.getMonth()]} ${date.getFullYear()} ж.`;
  const cells = Array.from({ length: start + total }, (_, index) => {
    const day = index - start + 1;
    if (day < 1) return "<span aria-hidden=\"true\"></span>";
    const dayIso = `${isoMonth}-${String(day).padStart(2, "0")}`;
    const due = documents.filter((entry) => entry.due === dayIso);
    const now = dayIso === demoDay ? ' class="today"' : "";
    return due.length
      ? `<a${now} href="#detail/${due[0].id}" aria-label="${day}. ${escapeHtml(due[0].title)}">${day}</a>`
      : `<span${now}>${day}</span>`;
  }).join("");
  return `<div class="calendar-controls">${button("calendar-prev", "Алдыңғы ай", "back")}<strong>${month}</strong>${button("calendar-next", "Келесі ай", "arrow")}</div>
    <div class="calendar-grid" aria-label="${month}">${["Дс", "Сс", "Ср", "Бс", "Жм", "Сб", "Жс"].map((day) => `<small>${day}</small>`).join("")}${cells}</div>`;
}

function renderHome() {
  const docs = activeDocuments();
  const active = docs.filter((entry) => entry.status === "inprogress");
  const completed = docs.filter((entry) => entry.status === "completed");
  const shortcuts = [["documents", "files", pageTitle("documents")]];
  if (permissions.create()) shortcuts.push(["create", "plus", pageTitle("create")]);
  if (canTasks()) shortcuts.push(["tasks", "check", pageTitle("tasks")]);
  if (canApprovals()) shortcuts.push(["approvals", "check", "Келісу"]);
  if (canReports()) shortcuts.push(["deadlines", "clock", "Мерзімдер"]);
  else shortcuts.push(["notices", "bell", "Хабарландырулар"]);
  const stats = [
    ["Қолжетімді құжаттар", docs.length, ""],
    ["Бүгін тіркелген", docs.filter((entry) => entry.date === demoDay).length, ""],
    ["Орындалу үстінде", active.length, ""],
    ["Мерзімі өткен", docs.filter((entry) => entry.due && entry.due < demoDay && !completed.includes(entry)).length, "danger"],
  ];
  return `<div class="stack">
    <section class="card welcome"><span class="date-label">1 желтоқсан 2026 ж.</span>
      <h1>Қош келдіңіз, ${user().name.split(" ")[0]}!</h1>
      <p class="muted">${isStudent() ? "Өтініштеріңіздің барысын бір жерден бақылаңыз." : "Бүгінгі құжат айналымы мен жұмыс барысы."}</p>
      ${permissions.create() ? link("create", pageTitle("create"), "plus", "button primary") : link("documents", pageTitle("documents"), "files", "button primary")}
    </section>
    <nav class="shortcuts" aria-label="Жылдам әрекеттер">${shortcuts.map(([page, glyph, label]) => `<a class="shortcut" href="#${page}">${tileIcon(glyph)}<span>${label}</span></a>`).join("")}</nav>
    <section class="stats" aria-label="Негізгі көрсеткіштер">${stats.map(([label, value, tone]) => `<article class="stat"><small>${label}</small><strong class="${tone}">${value}</strong></article>`).join("")}</section>
    <div class="dashboard-columns">
      ${panel("Құжат күнтізбесі", renderCalendar(docs))}
      ${panel(isStudent() ? "Соңғы өтініштер" : "Соңғы құжаттар", documentList(docs.slice(0, 3)), link("documents", "Барлығы", "", "text-link"))}
    </div>
    ${panel("Хабарландырулар", notificationList(inbox().slice(0, 2)), link("notices", "Барлығы", "", "text-link"))}
  </div>`;
}

function registryResults(archived = false) {
  const items = archived ? ownedDocuments().filter((document) => document.status === "archived") : activeDocuments();
  const query = filters.query.trim().toLocaleLowerCase("kk");
  return items.filter((item) => {
    const haystack = [item.number, item.title, item.type, item.description].join(" ").toLocaleLowerCase("kk");
    return haystack.includes(query) && (!filters.direction || filters.direction === item.direction) && (!filters.status || filters.status === item.status);
  });
}

function updateRegistry() {
  const results = registryResults(getRoute().page === "archive");
  document.querySelector("#registry-count").textContent = `${results.length} құжат`;
  document.querySelector("#registry-results").innerHTML = documentList(results);
}

function renderRegistry(page) {
  const title = pageTitle(page);
  const list = registryResults(page === "archive");
  const statuses = page === "archive" ? ["archived"] : Object.keys(stages).filter((status) => status !== "archived");
  return `<div class="stack">
    <div class="screen-title">${heading(title, isStudent() ? "Өтініштеріңіз және олардың мәртебелері." : "Құжаттарды тіркеу нөмірі, бағыты және мәртебесі бойынша табыңыз.")}</div>
    ${page !== "archive" && permissions.create() ? `<div>${link("create", pageTitle("create"), "plus", "button primary")}</div>` : ""}
    <section class="card filter-form" aria-label="Құжат сүзгілері">
      <div class="field"><label for="query">Құжатты іздеу</label><div class="searchbox">${icon("search")}<input id="query" type="search" value="${escapeHtml(filters.query)}" placeholder="Атауы немесе тіркеу нөмірі…"></div></div>
      ${!isStudent() ? `<div class="filters" aria-label="Құжат бағыты">${["", ...directions].map((direction) => `<button type="button" class="chip${filters.direction === direction ? " active" : ""}" data-act="direction" data-value="${direction}" aria-pressed="${filters.direction === direction}">${direction || "Бәрі"}</button>`).join("")}</div>` : ""}
      <div class="field"><label for="status-filter">Мәртебесі</label><select id="status-filter"><option value="">Барлық мәртебе</option>${statuses.map((status) => `<option value="${status}"${filters.status === status ? " selected" : ""}>${stages[status][0]}</option>`).join("")}</select></div>
    </section>
    <p id="registry-count" class="muted" aria-live="polite">${list.length} құжат</p>
    <div id="registry-results">${documentList(list)}</div>
  </div>`;
}

function inputField(name, label, value = "", options = {}) {
  const { type = "text", required = false, choices, placeholder = "", max = 200 } = options;
  const id = "field-" + name;
  let control;
  if (choices) {
    control = `<select id="${id}" name="${name}" ${required ? "required" : ""}>
      <option value="">Таңдаңыз</option>${choices.map((choice) => `<option${choice === value ? " selected" : ""}>${choice}</option>`).join("")}
    </select>`;
  } else if (type === "textarea") {
    control = `<textarea id="${id}" name="${name}" maxlength="${max}" placeholder="${placeholder}" ${required ? "required" : ""}>${escapeHtml(value)}</textarea>`;
  } else {
    control = `<input id="${id}" name="${name}" type="${type}" value="${escapeHtml(value)}" placeholder="${placeholder}" maxlength="${max}" ${required ? "required" : ""}>`;
  }
  return `<div class="field"><label for="${id}">${label}${required ? ' <span class="required" aria-hidden="true">*</span>' : ""}</label>${control}</div>`;
}

function renderCreate(document) {
  const edit = Boolean(document);
  const student = isStudent();
  const form = document || {};
  return `<div class="stack">
    ${heading(edit ? pageTitle("edit") : pageTitle("create"), student ? "Өтініш деректерін толтырыңыз. Құжат күйін кейін осы жерден бақылайсыз." : "Тізілімге құжаттың негізгі мәліметтерін енгізіңіз.")}
    <form class="stack" id="document-form" data-id="${edit ? form.id : ""}">
      ${panel("Негізгі ақпарат", `<div class="fields">
        ${inputField("title", "Құжат атауы", form.title, { required: true, placeholder: "Мысалы: Анықтама алу туралы өтініш" })}
        ${inputField("type", "Құжат түрі", form.type || (student ? "Өтініш" : ""), { choices: student ? ["Өтініш"] : types, required: true })}
        ${inputField("description", "Қысқаша мазмұны", form.description, { type: "textarea", max: 1500, placeholder: "Құжаттың мақсаты немесе қосымша түсіндірмесі" })}
      </div>`)}
      ${panel(student ? "Өтініш деректері" : "Бағыты және мерзімі", `<div class="fields two">
        ${student ? "" : inputField("direction", "Бағыты", form.direction || "Кіріс", { choices: directions, required: true }) + inputField("priority", "Маңыздылығы", form.priority || "Қалыпты", { choices: priorities })}
        ${inputField("date", "Құжат күні", form.date || demoDay, { type: "date" })}
        ${inputField("due", student ? "Қалаған жауап мерзімі" : "Орындау мерзімі", form.due, { type: "date" })}
        ${student ? "" : inputField("unit", "Жауапты бөлім", form.unit, { choices: departments })}
      </div>`)}
      ${panel("Жіберуші және алушы", `<div class="fields two">
        ${inputField("sender", student ? "Ұйым немесе жіберуші" : "Жіберуші", form.sender)}
        ${student ? "" : inputField("recipient", "Алушы", form.recipient)}
        ${inputField("external", "Сыртқы құжат нөмірі", form.external)}
        ${inputField("externalDate", "Сыртқы құжат күні", form.externalDate, { type: "date" })}
        ${inputField("method", "Қабылдау тәсілі", form.method, { placeholder: "Электрондық пошта, қағаз түрінде" })}
      </div>`)}
      <p class="login-status" role="alert" hidden></p>
      <div class="form-actions">${link(edit ? "detail/" + form.id : "documents", "Болдырмау", "back")}
        <button class="button primary" type="submit">${icon("check")}${edit ? "Өзгерістерді сақтау" : student ? "Өтініш жіберу" : "Құжат тіркеу"}</button>
      </div>
    </form>
  </div>`;
}

function addHistory(document, title) {
  document.history = [{ title, who: user().name, date: demoDay }, ...(document.history || [])];
}

function addNotice(document, title, detail) {
  data.notices.unshift({
    id: Math.max(0, ...data.notices.map((notice) => notice.id)) + 1,
    documentId: document.id, recipients: [...new Set([document.owner, document.assignee, "deanery", "admin"].filter(Boolean))],
    title, detail, date: demoDay, read: [],
  });
}

function saveDocument(event) {
  const form = event.target;
  const inputs = Object.fromEntries(new FormData(form));
  const title = inputs.title.trim();
  if (!title) {
    form.querySelector(".login-status").hidden = false;
    form.querySelector(".login-status").textContent = "Құжат атауын енгізіңіз.";
    form.elements.title.focus();
    return;
  }
  if (inputs.date && inputs.due && inputs.due < inputs.date) {
    form.querySelector(".login-status").hidden = false;
    form.querySelector(".login-status").textContent = "Орындау мерзімі құжат күнінен ерте болмауы тиіс.";
    form.elements.due.focus();
    return;
  }
  let document = data.documents.find((entry) => entry.id === Number(form.dataset.id));
  const edit = Boolean(document);
  const direction = isStudent() ? "Кіріс" : inputs.direction;
  if (!document) {
    const id = Math.max(100, ...data.documents.map((entry) => entry.id)) + 1;
    const prefix = { "Кіріс": "КІР", "Шығыс": "ШЫҒ", "Ішкі": "ІШК" }[direction];
    document = { id, number: `${prefix}-2026-${id + 100}`, owner: session, status: "registered" };
    data.documents.unshift(document);
  }
  Object.assign(document, {
    title, type: inputs.type, description: inputs.description.trim(), direction,
    priority: inputs.priority || "Қалыпты", date: inputs.date || demoDay, due: inputs.due,
    unit: inputs.unit || (isStudent() ? "Деканат" : ""), sender: inputs.sender.trim(),
    recipient: inputs.recipient?.trim() || "", external: inputs.external.trim(),
    externalDate: inputs.externalDate, method: inputs.method.trim(),
  });
  addHistory(document, edit ? "Құжат жаңартылды" : isStudent() ? "Өтініш жіберілді" : "Құжат тіркелді");
  if (!edit) addNotice(document, isStudent() ? "Өтініш қабылданды" : "Құжат тіркелді", document.title);
  saveData();
  go("detail/" + document.id);
  showToast(edit ? "Өзгерістер сақталды." : isStudent() ? "Өтініш жіберілді." : "Құжат тіркелді.");
}

const detailTabs = [["about", "Құжат туралы"], ["workflow", "Орындау және келісу"], ["files", "Файлдар"], ["comments", "Пікірлер"], ["history", "Құжат тарихы"]];

function fieldsList(items) {
  return `<dl class="detail-meta">${items.map(([label, value]) => `<div><dt>${label}</dt><dd>${escapeHtml(value || "—")}</dd></div>`).join("")}</dl>`;
}

function detailContent(document) {
  if (activeDetailTab === "workflow") {
    const related = data.approvals.filter((entry) => entry.documentId === document.id);
    return `<div class="stack">${panel("Орындаушылар", document.assignee
      ? fieldsList([["Жауапты қызметкер", profiles[document.assignee].name], ["Орындау мерзімі", dateText(document.due)]])
      : empty("user", "Орындаушы тағайындалмаған."))}
      ${!isStudent() ? panel("Келісу", related.length
        ? `<ul class="list">${related.map((entry) => `<li class="doc-row"><span class="doc-summary"><strong>${entry.title}</strong><small>${entry.result || "Шешім күтуде"}</small></span></li>`).join("")}</ul>`
        : empty("check", "Келісу жазбасы жоқ.")) : ""}</div>`;
  }
  if (activeDetailTab === "files") {
    return panel("Файлдар", `<div class="stack">${document.files?.length
      ? `<ul class="list">${document.files.map((file) => `<li class="doc-row">${tileIcon("files")}<span class="doc-summary"><strong>${escapeHtml(file)}</strong><small>Жергілікті оқу мысалы</small></span></li>`).join("")}</ul>`
      : empty("folder", "Файл тіркелмеген.")}
      <form id="attachment-form" class="stack" data-id="${document.id}">
        <div class="field"><label for="attachment">PDF, DOCX, XLSX, PNG немесе JPG · 20 MB дейін</label><input id="attachment" name="file" type="file" accept=".pdf,.docx,.xlsx,.png,.jpg,.jpeg" required></div>
        <p class="muted"><small>Демода файлдың атауы ғана сақталады.</small></p>
        <div><button class="button primary" type="submit">Файл қосу</button></div>
      </form>
    </div>`);
  }
  if (activeDetailTab === "comments") {
    return panel("Пікірлер", `<div class="stack">${document.comments?.length
      ? `<ul class="list">${document.comments.map((comment) => `<li class="doc-row"><span class="avatar">${escapeHtml(comment.who[0])}</span><span class="doc-summary"><strong>${escapeHtml(comment.who)}</strong><small>${dateText(comment.date)}</small><span>${escapeHtml(comment.text)}</span></span></li>`).join("")}</ul>`
      : empty("chat", "Пікірлер жоқ.")}
      <form id="comment-form" data-id="${document.id}" class="stack">
        ${inputField("comment", "Жаңа пікір", "", { type: "textarea", required: true, max: 1500, placeholder: "Пікіріңізді жазыңыз…" })}
        <div><button class="button primary" type="submit">Пікір қосу</button></div>
      </form>
    </div>`);
  }
  if (activeDetailTab === "history") {
    const items = document.history || [{ title: "Құжат тіркелді", who: profiles[document.owner].name, date: document.date }];
    return panel("Құжат тарихы", `<ul class="list">${items.map((item) => `<li class="history-item"><strong>${escapeHtml(item.title)}</strong><small>${escapeHtml(item.who)} · ${dateText(item.date)}</small></li>`).join("")}</ul>`);
  }
  return panel("Құжат туралы", `<div class="stack">${fieldsList([
    ["Құжат күні", dateText(document.date)], ["Жауапты бөлім", document.unit], ["Жіберуші", document.sender || profiles[document.owner].name],
    ["Алушы", document.recipient], ["Орындау мерзімі", dateText(document.due)], ["Тіркеген", profiles[document.owner].name],
    ["Сыртқы нөмір", document.external], ["Қабылдау тәсілі", document.method],
  ])}${document.description ? `<div class="detail-blurb"><h3>Қысқаша мазмұны</h3><p>${escapeHtml(document.description)}</p></div>` : ""}</div>`);
}

function renderDetail(document) {
  const transition = transitions[document.status];
  const priorityTone = document.priority === "Шұғыл" || document.priority === "Жоғары" ? "warning" : "neutral";
  const archive = document.status === "archived";
  return `<div class="stack">
    <div>${link(archive && canManage() ? "archive" : "documents", isStudent() ? "Өтініштерім" : archive && canManage() ? "Мұрағат" : "Құжаттар", "back")}</div>
    <section class="card detail-hero">
      <div class="badges"><span class="doc-number">${escapeHtml(document.number)}</span>${badge(document.status)}<span class="badge ${priorityTone}">${document.priority}</span></div>
      <h1>${escapeHtml(document.title)}</h1><p>${document.type} · ${document.direction} · Тіркелген ${dateText(document.date)}</p>
      ${canManage() ? `<div class="form-actions">
        ${!archive ? link("edit/" + document.id, "Өңдеу") : ""}
        ${transition ? `<button type="button" class="button primary" data-act="transition" data-id="${document.id}">${transition[1]}</button>` : ""}
        <button type="button" class="button" data-act="${archive ? "restore" : "archive"}" data-id="${document.id}">${archive ? "Мұрағаттан шығару" : "Архивтеу"}</button>
      </div>` : ""}
    </section>
    <div class="detail-nav" aria-label="Құжат бөлімдері">${detailTabs.map(([id, label]) => `<button type="button" class="chip${activeDetailTab === id ? " active" : ""}" aria-pressed="${activeDetailTab === id}" data-act="detail-tab" data-value="${id}">${label}</button>`).join("")}</div>
    ${detailContent(document)}
  </div>`;
}

function renderTasks() {
  const tasks = activeDocuments().filter((document) => document.assignee);
  return `<div class="stack">${heading(pageTitle("tasks"), "Орындаушыларға берілген тапсырмалар мен құжаттар.")}
    ${panel("Тапсырмалар тізімі", tasks.length ? documentList(tasks) : empty("check", "Ашық тапсырма жоқ."))}
    ${tasks.length ? `<div class="stack">${tasks.filter((document) => document.status !== "completed").map((document) => `<article class="card tight">
      <strong>${escapeHtml(document.title)}</strong><small>Орындау мерзімі · ${dateText(document.due)}</small>
      <div><button type="button" class="button primary" data-act="task-done" data-id="${document.id}">Тапсырманы аяқтау</button></div>
    </article>`).join("")}</div>` : ""}
  </div>`;
}

function renderApprovals() {
  return `<div class="stack">${heading("Келісу", "Келісуге жіберілген құжаттар мен қабылданған шешімдер.")}
    ${data.approvals.length ? data.approvals.map((entry) => `<article class="card stack">
      <div class="tight"><span class="badge ${entry.result ? "success" : "warning"}">${entry.result || "Шешім күтуде"}</span><h2>${escapeHtml(entry.title)}</h2><small>Келіп түскен күні · ${dateText(entry.received)}</small></div>
      <div class="form-actions">${link("detail/" + entry.documentId, "Құжатты ашу", "files")}
        ${!entry.result ? `<button type="button" class="button" data-act="approval" data-id="${entry.id}" data-value="Қайтарылды">Қайтару</button><button type="button" class="button primary" data-act="approval" data-id="${entry.id}" data-value="Келісілді">Келісу</button>` : ""}
      </div>
    </article>`).join("") : empty("check", "Келісуге жіберілген құжат жоқ.")}
  </div>`;
}

function renderDeadlines() {
  const records = activeDocuments().filter((entry) => entry.due && entry.status !== "completed").sort((first, second) => first.due.localeCompare(second.due));
  const past = records.filter((entry) => entry.due < demoDay);
  const upcoming = records.filter((entry) => entry.due >= demoDay);
  return `<div class="stack">${heading("Мерзімдер", "Уақытылы орындауды қажет ететін құжаттар.")}
    ${panel("Мерзімі өткен", past.length ? documentList(past) : empty("clock", "Мерзімі өткен құжат жоқ."))}
    ${panel("Алдағы мерзімдер", upcoming.length ? documentList(upcoming) : empty("calendar", "Алдағы мерзімдер жоқ."))}
  </div>`;
}

function notificationList(items) {
  return items.length ? `<ul class="list">${items.map((item) => `<li>
    <button class="doc-row notice-button" type="button" data-act="notice" data-id="${item.id}">
      <span class="read-dot${item.read.includes(session) ? "" : " unread"}" aria-label="${item.read.includes(session) ? "Оқылған" : "Оқылмаған"}"></span>
      <span class="doc-summary"><strong>${escapeHtml(item.title)}</strong><small>${escapeHtml(item.detail)}</small><small>${dateText(item.date)}</small></span>${icon("chevron")}
    </button>
  </li>`).join("")}</ul>` : empty("bell", "Жаңа хабарландыру жоқ.");
}

function renderNotices() {
  return `<div class="stack">${heading("Хабарландырулар", "Құжаттарыңыздағы соңғы өзгерістер.")}
    ${unread() ? `<div><button type="button" class="button" data-act="read-all">${icon("check")} Барлығын оқылған деп белгілеу</button></div>` : ""}
    ${panel("Жеке хабарлар", notificationList(inbox()))}
  </div>`;
}

function renderProfile() {
  const profile = user();
  return `<div class="stack">${heading("Профиль", "Тіркелгі деректерін және демо параметрлерін қараңыз.")}
    <section class="card stack"><div class="profile-head"><span class="avatar">${profile.name.split(" ").map((part) => part[0]).join("")}</span><div><h2>${profile.name}</h2><small>${profile.role}</small></div></div>
      ${fieldsList([["Электрондық пошта", profile.email], ["Бөлім", profile.unit]])}
    </section>
    ${panel("Параметрлер", `<div class="form-actions">
      <button type="button" class="button" data-act="theme">${icon(theme === "dark" ? "sun" : "moon")} ${theme === "dark" ? "Жарық тақырып" : "Қараңғы тақырып"}</button>
      <button type="button" class="button" data-act="logout">${icon("arrow")} Жүйеден шығу</button>
    </div>`)}
    ${panel("Оқу деректері", `<div class="tight"><p class="muted">Жаңа жазбалар осы браузерде сақталады.</p><div><button type="button" class="button danger" data-act="reset">Демо деректерін қалпына келтіру</button></div></div>`)}
  </div>`;
}

function renderReports() {
  const documents = activeDocuments();
  const rows = Object.entries(stages).filter(([status]) => status !== "archived").map(([status, [label]]) => {
    const count = documents.filter((document) => document.status === status).length;
    return `<div><label for="meter-${status}">${label} · ${count}</label><meter id="meter-${status}" min="0" max="${documents.length || 1}" value="${count}"></meter></div>`;
  }).join("");
  return `<div class="stack">${heading("Есептер мен талдау", "Прототиптегі қолжетімді құжаттар бойынша жиынтық.")}
    ${panel("Құжат мәртебелері", `<div class="report-bars">${rows}</div>`)}
    ${panel("Бағыттар", fieldsList(directions.map((direction) => [direction, String(documents.filter((entry) => entry.direction === direction).length)])))}
  </div>`;
}

function renderAdmin() {
  return `<div class="stack">${heading("Басқару панелі", "Прототипке арналған рөлдер мен бөлімдер.")}
    ${panel("Пайдаланушылар", `<ul class="list">${Object.values(profiles).map((profile) => `<li class="doc-row">${tileIcon("user")}<span class="doc-summary"><strong>${profile.name}</strong><small>${profile.role} · ${profile.unit}</small></span></li>`).join("")}</ul>`)}
    ${panel("Бөлімдер", `<ul class="list">${departments.map((department) => `<li class="doc-row">${tileIcon("folder")}<span>${department}</span></li>`).join("")}</ul>`)}
  </div>`;
}

function renderSiteMap() {
  return `<div class="stack">${heading("Сайт картасы", "Рөліңізге қолжетімді бөлімдер.")}
    <section class="card"><nav class="drawer-links" aria-label="Сайт картасы">${navigationLinks("sitemap", "drawer-link")}</nav></section>
  </div>`;
}

const pageRenderers = {
  home: renderHome, documents: renderRegistry, search: renderRegistry, archive: renderRegistry,
  tasks: renderTasks, approvals: renderApprovals, deadlines: renderDeadlines,
  notices: renderNotices, profile: renderProfile, reports: renderReports, admin: renderAdmin,
  sitemap: renderSiteMap, create: () => renderCreate(),
};

function render({ focus = false, scroll = false } = {}) {
  const { page, id } = getRoute();
  document.documentElement.dataset.theme = theme;
  document.body.dataset.view = user() && page !== "login" ? "shell" : "login";
  if (!user() || page === "login") {
    document.title = "Жүйеге кіру · UniDoc Space";
    root.innerHTML = renderLogin();
  } else {
    document.title = `${pageTitle(page)} · UniDoc Space`;
    let content = "";
    if (Object.hasOwn(permissions, page) && !permissions[page]()) {
      content = panel("Қолжетімділік шектелген", `<div class="stack">${empty("shield", "Бұл бөлімге рұқсатыңыз жоқ.")}<div>${link("home", "Басты бет", "back")}</div></div>`);
    } else if (page === "detail" || page === "edit") {
      const item = ownedDocuments().find((document) => document.id === id);
      if (lastDetailId !== id) activeDetailTab = "about";
      lastDetailId = id;
      content = !item
        ? panel("Құжат табылмады", `<div class="stack">${empty("files", "Бұл құжат қолжетімсіз.")}<div>${link("documents", pageTitle("documents"), "back")}</div></div>`)
        : page === "edit" ? renderCreate(item) : renderDetail(item);
    } else {
      content = Object.hasOwn(pageRenderers, page) ? pageRenderers[page](page) : panel("Бет табылмады", link("home", "Басты бет", "back"));
    }
    root.innerHTML = shell(page, content);
  }
  if (scroll) window.scrollTo(0, 0);
  if (focus) document.querySelector("#content")?.focus({ preventScroll: true });
}

function showFormError(form, error) {
  const status = form.querySelector(".login-status");
  status.textContent = error;
  status.hidden = false;
}

function submitLogin(form) {
  const values = new FormData(form);
  const email = String(values.get("email")).trim().toLowerCase();
  const role = Object.keys(profiles).find((key) => profiles[key].email === email);
  if (!role || values.get("password") !== demoPassword) {
    showFormError(form, "Демо рөлді таңдаңыз немесе деректерді тексеріңіз.");
    return;
  }
  session = role;
  writeStorage("sessionStorage", storageKey, role);
  writeStorage("localStorage", storageKey + "-role", values.has("remember") ? role : null);
  resetNavigation();
  go("home");
}

function resetNavigation() {
  filters = { query: "", direction: "", status: "" };
  calendarOffset = 0;
  activeDetailTab = "about";
  lastDetailId = null;
}

function storeDocumentChange(document, status, message) {
  document.status = status;
  addHistory(document, message);
  addNotice(document, message, document.title);
  saveData();
  render();
  showToast(message + ".");
}

function noticeRead(notice) {
  if (!notice.read.includes(session)) notice.read.push(session);
}

function updateTheme() {
  theme = theme === "dark" ? "light" : "dark";
  document.documentElement.dataset.theme = theme;
  document.querySelector('meta[name="theme-color"]').content = theme === "dark" ? "#111629" : "#F3F5FA";
  writeStorage("localStorage", storageKey + "-theme", theme);
  for (const toggle of root.querySelectorAll('[data-act="theme"]')) {
    toggle.innerHTML = icon(theme === "dark" ? "sun" : "moon") +
      (toggle.classList.contains("icon-button") ? "" : theme === "dark" ? " Жарық тақырып" : " Қараңғы тақырып");
  }
}

root.addEventListener("click", (event) => {
  const drawer = root.querySelector(".drawer");
  if (event.target === drawer || event.target.closest(".drawer-link") && drawer?.open) {
    drawer.close();
  }
  const button = event.target.closest("[data-act]");
  if (!button) return;
  const { act, value, id } = button.dataset;
  if (act === "theme") {
    updateTheme();
    return;
  }
  if (act === "toggle-password") {
    const input = root.querySelector("#password");
    const show = input.type === "password";
    input.type = show ? "text" : "password";
    button.textContent = show ? "Жасыру" : "Көрсету";
    button.setAttribute("aria-pressed", String(show));
    return;
  }
  if (!user()) return;
  if (act === "menu") drawer.showModal();
  if (act === "close-menu") drawer.close();
  if (act === "logout") {
    writeStorage("sessionStorage", storageKey, null);
    writeStorage("localStorage", storageKey + "-role", null);
    session = null;
    resetNavigation();
    go("login");
  }
  if (act === "reset" && window.confirm("Демо жазбаларын бастапқы күйге қайтарасыз ба?")) {
    data = structuredClone(defaults);
    saveData();
    showToast("Демо деректері қалпына келтірілді.");
    render();
  }
  if (act === "calendar-prev" || act === "calendar-next") {
    calendarOffset += act === "calendar-prev" ? -1 : 1;
    render();
    root.querySelector(`[data-act="${act}"]`)?.focus({ preventScroll: true });
  }
  if (act === "direction") {
    filters.direction = value;
    for (const chip of root.querySelectorAll('[data-act="direction"]')) {
      const active = chip.dataset.value === value;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", String(active));
    }
    updateRegistry();
  }
  if (act === "detail-tab") {
    activeDetailTab = value;
    render();
    root.querySelector(`[data-act="detail-tab"][data-value="${value}"]`)?.focus({ preventScroll: true });
  }
  if (act === "read-all") {
    inbox().forEach(noticeRead);
    saveData();
    render();
    showToast("Барлық хабарландыру оқылған деп белгіленді.");
  }
  if (act === "notice") {
    const notice = inbox().find((entry) => entry.id === Number(id));
    if (notice) {
      noticeRead(notice);
      saveData();
      go("detail/" + notice.documentId);
    }
  }
  if (act === "approval" && canApprovals()) {
    const approval = data.approvals.find((entry) => entry.id === Number(id));
    if (approval && !approval.result) {
      approval.result = value;
      const document = data.documents.find((entry) => entry.id === approval.documentId);
      if (document) {
        if (value === "Қайтарылды") document.status = "returned";
        addHistory(document, "Келісу · " + value);
        addNotice(document, "Келісу · " + value, document.title);
      }
      saveData();
      render();
      showToast(value + ".");
    }
  }
  const documentRecord = ownedDocuments().find((entry) => entry.id === Number(id));
  if (!documentRecord) return;
  if (act === "transition" && canManage()) {
    const transition = transitions[documentRecord.status];
    if (transition) storeDocumentChange(documentRecord, transition[0], transition[1]);
  }
  if (act === "task-done" && canTasks() && documentRecord.assignee) {
    storeDocumentChange(documentRecord, "completed", "Тапсырма аяқталды");
  }
  if (act === "archive" && canManage() && window.confirm("Бұл құжатты архивке жібересіз бе?")) {
    documentRecord.previousStatus = documentRecord.status;
    storeDocumentChange(documentRecord, "archived", "Құжат мұрағатқа жіберілді");
  }
  if (act === "restore" && canManage()) {
    storeDocumentChange(documentRecord, documentRecord.previousStatus || "completed", "Құжат мұрағаттан шығарылды");
  }
});

root.addEventListener("change", (event) => {
  const input = event.target;
  if (input.id === "demo-profile") {
    const profile = profiles[input.value];
    const form = input.closest("form");
    form.elements.email.value = profile?.email || "";
    form.elements.password.value = profile ? demoPassword : "";
    form.querySelector(".login-status").hidden = true;
  }
  if (input.id === "status-filter") {
    filters.status = input.value;
    updateRegistry();
  }
});

root.addEventListener("input", (event) => {
  if (event.target.id === "query") {
    filters.query = event.target.value;
    updateRegistry();
  }
});

root.addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.target;
  if (form.id === "login-form") {
    submitLogin(form);
    return;
  }
  if (!user()) return;
  if (form.id === "document-form" && (form.dataset.id ? canManage() : permissions.create())) {
    saveDocument(event);
    return;
  }
  const documentRecord = ownedDocuments().find((document) => document.id === Number(form.dataset.id));
  if (!documentRecord) return;
  if (form.id === "comment-form") {
    const text = form.elements.comment.value.trim();
    if (text) {
      documentRecord.comments = [{ text, who: user().name, date: demoDay }, ...(documentRecord.comments || [])];
      addHistory(documentRecord, "Пікір қосылды");
      saveData();
      render();
      showToast("Пікір қосылды.");
    }
  }
  if (form.id === "attachment-form") {
    const file = form.elements.file.files[0];
    if (!file) return;
    if (!/\.(pdf|docx|xlsx|png|jpe?g)$/i.test(file.name) || file.size > 20 * 1024 * 1024) {
      showToast("Файл түрін немесе өлшемін тексеріңіз.");
      return;
    }
    documentRecord.files = [file.name, ...(documentRecord.files || [])];
    addHistory(documentRecord, "Файл атауы қосылды");
    saveData();
    render();
    showToast("Файл атауы қосылды.");
  }
});

let previousPage = getRoute().page;
window.addEventListener("hashchange", () => {
  const { page } = getRoute();
  if (page === "archive" && previousPage !== "archive" || previousPage === "archive" && page === "documents") {
    filters = { query: "", direction: "", status: "" };
  }
  previousPage = page;
  render({ focus: true, scroll: true });
});
document.querySelector(".skip-link").addEventListener("click", (event) => {
  event.preventDefault();
  document.querySelector("#content")?.focus();
});
render();
