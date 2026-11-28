// =====================================================================
// Old Reading Room - shared helpers for every page
// (API calls, the page shell, icons, formatting)
// =====================================================================

/** Call the backend. Throws an Error carrying {status, field, fields} on failure. */
export async function api(path, { method = 'GET', body } = {}) {
  const res = await fetch('/api' + path, {
    method,
    credentials: 'same-origin',
    headers: body !== undefined ? { 'Content-Type': 'application/json' } : {},
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  if (res.status === 204) return null;
  let data = null;
  try { data = await res.json(); } catch { /* empty body */ }
  if (!res.ok) {
    const err = new Error((data && data.error) || 'Something went wrong. Please try again.');
    err.status = res.status;
    err.field = data && data.field;
    err.fields = (data && data.fields) || {};
    throw err;
  }
  return data;
}

/** Escape text before putting it into HTML. */
export function esc(value) {
  return String(value ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

// ---------- icons (inline stroke SVG, as in the design) ----------
const PATHS = {
  book: '<path d="M4 5c3-1.5 6-1.5 8 0 2-1.5 5-1.5 8 0v14c-3-1.5-6-1.5-8 0-2-1.5-5-1.5-8 0Z"/><path d="M12 5v14"/>',
  search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 21 21"/>',
  swap: '<path d="M4 8h13l-3-3"/><path d="M20 16H7l3 3"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4.5 4-6.5 8-6.5s7 2 8 6.5"/>',
  warn: '<path d="M12 3 22 20H2Z"/><path d="M12 10v4M12 17v.5"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  check: '<path d="M5 12l5 5 9-10"/>',
  lock: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  card: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M7 10h6M7 14h10"/>',
  bell: '<path d="M4 18h16"/><path d="M6 18a6 6 0 0 1 12 0"/><path d="M12 9V7M10 6h4"/>',
  coin: '<circle cx="12" cy="12" r="9"/><path d="M15 9.5c-.4-1-1.6-1.6-3-1.6-1.7 0-3 .8-3 1.9s1.3 1.6 3 1.9 3 .9 3 2-1.3 1.9-3 1.9c-1.4 0-2.6-.6-3-1.6M12 6.5v1.4M12 16.1v1.4"/>',
  bookmark: '<path d="M7 3h10v18l-5-4-5 4Z"/>',
};

export function icon(name, { size = 20, color = 'currentColor', width = 2 } = {}) {
  return `<svg class="icon" viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${PATHS[name]}</svg>`;
}

// ---------- formatting ----------
const MONTHS_SHORT = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const MONTHS_LONG = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

function parseDate(iso) {
  if (iso instanceof Date) return iso;
  const [y, m, d] = String(iso).slice(0, 10).split('-').map(Number);
  return new Date(y, m - 1, d);
}
/** "5 Dec 2026" */
export function fmtDate(iso) {
  if (!iso) return '';
  const d = parseDate(iso);
  return `${d.getDate()} ${MONTHS_SHORT[d.getMonth()]} ${d.getFullYear()}`;
}
/** "28 November 2026" */
export function fmtLongDate(iso) {
  const d = parseDate(iso);
  return `${d.getDate()} ${MONTHS_LONG[d.getMonth()]} ${d.getFullYear()}`;
}
/** "Saturday, 28 November 2026" */
export function todayLong() {
  const d = new Date();
  return `${DAYS[d.getDay()]}, ${fmtLongDate(d)}`;
}
export function todayIso() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}
export function plural(n, one, many) { return `${n} ${n === 1 ? one : many}`; }
export function money(n) { return `${Number(n || 0).toFixed(2)} AZN`; }
export function yearText(y) { return y < 0 ? `${-y} BC` : String(y); }

/** From days left (negative = overdue): "Overdue by 8 days", "Due today", "Due in 7 days". */
export function dueText(daysLeft) {
  if (daysLeft < 0) return `Overdue by ${plural(-daysLeft, 'day', 'days')}`;
  if (daysLeft === 0) return 'Due today';
  if (daysLeft === 1) return 'Due tomorrow';
  return `Due in ${daysLeft} days`;
}

/** "Leyla Aliyeva" -> "Leyla A." */
export function shortName(full) {
  const p = String(full || '').trim().split(/\s+/);
  return p.length > 1 ? `${p[0]} ${p[p.length - 1][0]}.` : (p[0] || '');
}

/** The eight leather colours from the design, one per book. */
export const COVERS = ['#6B3A1E', '#234457', '#43502D', '#5A4220', '#6A2B2B', '#2F4F4A', '#4A2F3F', '#3B3B2E'];
export const coverFor = (bookId) => COVERS[(bookId - 1) % COVERS.length];
export const TILTS = ['-.8deg', '.6deg', '-.3deg', '.9deg'];

// ---------- small UI pieces ----------
export function alertHtml(message) {
  return `<p class="alert" role="alert">${icon('warn', { size: 22 })}<span>${esc(message)}</span></p>`;
}
export function fieldErrorHtml(message) {
  return `<p class="field-error" role="alert">${icon('warn', { size: 22 })}<span>${esc(message)}</span></p>`;
}
/** Restart the "shake" animation on an element. */
export function shake(el) {
  if (!el) return;
  const next = el.classList.contains('shakeA') ? 'shakeB' : 'shakeA';
  el.classList.remove('shakeA', 'shakeB');
  void el.offsetWidth;
  el.classList.add(next);
}
export function setBusy(button, busy) {
  if (!button) return;
  button.disabled = busy;
  button.setAttribute('aria-busy', busy ? 'true' : 'false');
}

// ---------- the page shell ----------
function textures(seed) {
  return `
<svg class="texture texture-wrinkles" aria-hidden="true" xmlns="http://www.w3.org/2000/svg"><filter id="wrinkles" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency="0.005 0.012" numOctaves="5" seed="${seed}" result="noise"/><feDiffuseLighting in="noise" surfaceScale="6" diffuseConstant="1.15" lighting-color="#ffffff"><feDistantLight azimuth="235" elevation="55"/></feDiffuseLighting></filter><rect width="100%" height="100%" filter="url(#wrinkles)"/></svg>
<svg class="texture texture-grit" aria-hidden="true" xmlns="http://www.w3.org/2000/svg"><filter id="grit" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="${seed + 7}"/><feColorMatrix type="matrix" values="0 0 0 0 0.28  0 0 0 0 0.16  0 0 0 0 0.05  0 0 0 1.6 -0.62"/></filter><rect width="100%" height="100%" filter="url(#grit)"/></svg>`;
}

function brandHtml() {
  return `<a class="brand" href="index.html">${icon('book', { size: 48, color: '#5E1D0F', width: 1.6 })}
<div><div class="brand-kicker">Library desk</div><div class="brand-name">Old Reading Room</div></div></a>`;
}

/** Paper texture + header without navigation (sign-in / register pages). */
export function renderPublicShell() {
  const page = document.querySelector('.page');
  page.insertAdjacentHTML('afterbegin', textures(Number(page.dataset.seed || 41)));
  document.getElementById('shell').innerHTML = `<header class="site-header">${brandHtml()}</header>`;
}

/**
 * For signed-in pages: checks the session, draws the header with the ribbons
 * and the "Signed in as" line. Redirects to the sign-in page if needed.
 * Returns the member account (from the view v_member_account).
 */
export async function initPage(active) {
  const page = document.querySelector('.page');
  page.insertAdjacentHTML('afterbegin', textures(Number(page.dataset.seed || 14)));
  let me;
  try {
    me = await api('/auth/me');
  } catch (e) {
    if (e.status === 401) { location.href = 'login.html'; return new Promise(() => {}); }
    throw e;
  }
  const librarian = me.role === 'librarian';
  const tabs = [
    ['home', 'index.html', 'Home'],
    ['catalog', 'catalog.html', 'Catalog'],
    ['loans', 'loans.html', 'Loans'],
    ['account', 'account.html', 'My card'],
  ];
  if (librarian) tabs.push(['desk', 'desk.html', 'Desk']);
  const ribbons = tabs.map(([key, href, label]) =>
    `<a class="ribbon" href="${href}"${key === active ? ' aria-current="page"' : ''}>${label}</a>`).join('');

  document.getElementById('shell').innerHTML = `
<header class="site-header">${brandHtml()}<nav class="ribbons" aria-label="Main">${ribbons}</nav></header>
<div class="userbar">
  <span class="who">${icon('user', { size: 22, color: '#5B3418' })}Signed in as <strong>${esc(shortName(me.fullName))}</strong>${librarian ? ' <span class="role-tag">Librarian</span>' : ''}</span>
  <button type="button" class="linklike" id="signOut">Sign out</button>
</div>`;
  document.getElementById('signOut').addEventListener('click', async () => {
    try { await api('/auth/logout', { method: 'POST' }); } finally { location.href = 'login.html'; }
  });
  return me;
}

export function heroBookHtml(small = false) {
  return `<div class="hero-book drift${small ? ' small' : ''}" aria-hidden="true">
<div class="hb-cover"></div><div class="left"></div><div class="right"></div>
<div class="hero-page"></div><div class="hero-page p2"></div><div class="hero-page p3"></div></div>`;
}
