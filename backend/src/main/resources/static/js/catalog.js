import {
  api, esc, icon, initPage, fmtDate, money, plural, yearText, dueText,
  coverFor, TILTS, alertHtml, shake,
} from './app.js';

const me = await initPage('catalog');
const librarian = me.role === 'librarian';
const params = new URLSearchParams(location.search);

const state = {
  q: params.get('q') || '',
  categoryId: null,
  books: [],
  total: 0,
  selected: Number(params.get('book')) || null,
  detail: null,
  stamp: null,      // 'lent' | 'back' | 'renewed' | 'hold'
  message: null,    // { kind: 'ok' | 'warn', text }
  error: null,
  lendTo: '',
  busy: false,
};

const $ = (id) => document.getElementById(id);
const searchInput = $('search');
searchInput.value = state.q;

const [categories, stats, members] = await Promise.all([
  api('/categories'),
  api('/stats'),
  librarian ? api('/members') : Promise.resolve([]),
]);
state.total = stats.titles;

// ------------------------------------------------------------------ chips
function renderChips() {
  const all = [{ categoryId: null, name: 'All' }, ...categories];
  $('chips').innerHTML = all.map((c) => `
<button class="chip" type="button" data-cat="${c.categoryId ?? ''}" aria-pressed="${state.categoryId === c.categoryId}">${esc(c.name)}</button>`).join('');
}
$('chips').addEventListener('click', (e) => {
  const b = e.target.closest('button[data-cat]');
  if (!b) return;
  state.categoryId = b.dataset.cat === '' ? null : Number(b.dataset.cat);
  renderChips();
  loadBooks(true);
});

// ------------------------------------------------------------------ book grid
function statusLine(b) {
  if (b.borrowedByMe) return `${icon('clock', { color: '#7B2A17', width: 2.2 })}<span class="status-out">Borrowed by you</span>`;
  if (b.myHoldStatus === 'ready') return `${icon('check', { color: '#4A5520', width: 2.4 })}<span class="status-in">Waiting for you</span>`;
  if (b.availableCopies > 0) return `${icon('check', { color: '#4A5520', width: 2.4 })}<span class="status-in">On the shelf</span>`;
  if (b.myHoldStatus === 'pending') return `${icon('bookmark', { color: '#7B2A17', width: 2.2 })}<span class="status-out">You are in the queue</span>`;
  if (b.totalCopies === 0) return `${icon('lock', { color: '#7B2A17', width: 2.2 })}<span class="status-out">Not lendable</span>`;
  if (b.onLoanCopies === 0) return `${icon('bookmark', { color: '#7B2A17', width: 2.2 })}<span class="status-out">Set aside for a hold</span>`;
  return `${icon('clock', { color: '#7B2A17', width: 2.2 })}<span class="status-out">Out on loan</span>`;
}

function renderGrid(deal) {
  $('count').textContent = `Showing ${state.books.length} of ${state.total} books`;
  $('noneFound').hidden = state.books.length > 0;
  $('grid').innerHTML = state.books.map((b, i) => `
<button class="book-btn lift${deal ? ' deal' : ''}" type="button" data-book="${b.bookId}" aria-pressed="${state.selected === b.bookId}"
  style="--r:${TILTS[i % 4]};animation-delay:${i * 70}ms">
  <span class="cover" style="background:${coverFor(b.bookId)}">
    <span class="cover-frame">
      <span class="cover-title">${esc(b.title)}</span>
      <span class="cover-author">${esc(b.authors)}</span>
    </span>
  </span>
  <span class="book-status">${statusLine(b)}</span>
</button>`).join('');
}

$('grid').addEventListener('click', (e) => {
  const b = e.target.closest('button[data-book]');
  if (!b) return;
  selectBook(Number(b.dataset.book));
});

let searchTimer;
searchInput.addEventListener('input', () => {
  clearTimeout(searchTimer);
  searchTimer = setTimeout(() => { state.q = searchInput.value; loadBooks(true); }, 250);
});

async function loadBooks(deal) {
  const qs = new URLSearchParams();
  if (state.q.trim()) qs.set('q', state.q.trim());
  if (state.categoryId != null) qs.set('categoryId', state.categoryId);
  state.books = await api('/books' + (qs.toString() ? '?' + qs : ''));
  renderGrid(deal);
}

// ------------------------------------------------------------------ book page
function selectBook(id) {
  state.selected = id;
  state.stamp = null;
  state.message = null;
  state.error = null;
  document.querySelectorAll('#grid button[data-book]').forEach((el) =>
    el.setAttribute('aria-pressed', String(Number(el.dataset.book) === id)));
  history.replaceState(null, '', `?book=${id}`);
  loadDetail(true).then(() => {
    // on narrow screens the book page sits under the grid: bring it into view
    if (window.innerWidth < 900) $('aside').scrollIntoView({ behavior: 'smooth', block: 'start' });
  });
}

async function loadDetail(flip) {
  try {
    state.detail = await api(`/books/${state.selected}`);
  } catch (e) {
    state.detail = null;
    $('aside').innerHTML = alertHtml(e.message);
    return;
  }
  renderAside(flip);
}

let flipCount = 0;
function renderAside(flip) {
  const d = state.detail;
  const b = d.book;
  const flipClass = flip ? (++flipCount % 2 ? 'flipA' : 'flipB') : '';
  const stamp = {
    lent: '<div class="stamp red corner">Lent out</div>',
    back: '<div class="stamp corner">Returned</div>',
    renewed: '<div class="stamp brown corner">Renewed</div>',
    hold: '<div class="stamp brown corner">On hold</div>',
  }[state.stamp] || '';

  const copiesText = b.totalCopies === 0
    ? 'None in circulation'
    : `${b.availableCopies} of ${plural(b.totalCopies, 'copy', 'copies')} on the shelf`;

  $('aside').innerHTML = `
<div class="sheet dogear book-page ${flipClass}" id="sheet">
  ${stamp}
  <div class="kicker">Book page</div>
  <h2>${esc(b.title)}</h2>
  <p class="by">by ${esc(b.authors)}</p>
  ${b.summary ? `<p class="summary">${esc(b.summary)}</p>` : ''}
  <dl class="facts">
    <dt>Published</dt><dd>${esc(yearText(b.publicationYear))}</dd>
    <dt>Section</dt><dd>${esc(b.category)}</dd>
    <dt>Shelf</dt><dd>${esc(b.shelfCode || '-')}</dd>
    <dt>Copies</dt><dd>${esc(copiesText)}</dd>
    ${b.publisher ? `<dt>Publisher</dt><dd>${esc(b.publisher)}</dd>` : ''}
    <dt>ISBN</dt><dd>${esc(b.isbn)}</dd>
  </dl>
  ${statusBlock(d)}
  ${state.message ? `<p class="${state.message.kind === 'warn' ? 'note-warn' : 'note-ok'}" style="margin:16px 0 0">${esc(state.message.text)}</p>` : ''}
  ${state.error ? alertHtml(state.error) : ''}
</div>`;

  const select = $('lendTo');
  if (select) select.addEventListener('change', () => { state.lendTo = select.value; });
}

function borrowerListHtml(d) {
  if (!d.borrowers.length) return '';
  return `<ul class="borrower-list" aria-label="Who has this book">${d.borrowers.map((br) => `
  <li><span>${icon('user', { size: 20, color: '#5B3418' })} <strong>${br.mine ? 'You' : esc(br.name)}</strong> &middot; ${esc(dueText(daysUntil(br.dueOn)))}</span>
  ${br.canReturn ? `<button class="btn-outline small" type="button" data-action="return" data-loan="${br.loanId}">Mark as returned</button>` : ''}</li>`).join('')}</ul>`;
}

function daysUntil(iso) {
  const [y, m, dd] = iso.split('-').map(Number);
  const due = new Date(y, m - 1, dd);
  const now = new Date(); now.setHours(0, 0, 0, 0);
  return Math.round((due - now) / 86400000);
}

function statusBlock(d) {
  const b = d.book;

  // 1. I have this book
  if (d.myLoan) {
    const l = d.myLoan;
    const dueLine = l.overdue ? `Overdue since ${fmtDate(l.dueOn)}.` : `Due ${fmtDate(l.dueOn)}.`;
    const canRenew = !l.overdue && l.renewals < 2;
    return `
<p class="note-warn">Out on loan. ${esc(dueLine)}</p>
<p class="borrower">${icon('user', { size: 24, color: '#5B3418' })}<span>Borrowed by <strong>you</strong></span></p>
<div class="btn-row">
  <button class="btn" type="button" data-action="return" data-loan="${l.loanId}">Mark as returned</button>
  ${canRenew ? `<button class="btn-outline full" type="button" data-action="renew" data-loan="${l.loanId}">Renew for ${me.loanPeriodDays} more days</button>` : ''}
</div>
${librarian ? borrowerListHtml({ borrowers: d.borrowers.filter((x) => !x.mine) }) : ''}`;
  }

  // 2. A copy is waiting for me
  if (d.myHold && d.myHold.status === 'ready') {
    return `
<p class="note-ok">A copy is set aside for you until ${esc(fmtDate(d.myHold.readyUntil))}.</p>
<div class="btn-row">
  <button class="btn" type="button" data-action="lend">Borrow this book</button>
  <button class="btn-outline full" type="button" data-action="cancel-hold" data-res="${d.myHold.reservationId}">Cancel my hold</button>
</div>`;
  }

  // 3. On the shelf
  if (b.availableCopies > 0) {
    const shelfText = b.availableCopies === 1
      ? 'On the shelf and ready to lend.'
      : `${b.availableCopies} copies on the shelf and ready to lend.`;
    if (librarian) {
      const options = members.filter((m) => m.role === 'member').map((m) =>
        `<option value="${m.memberId}"${String(m.memberId) === state.lendTo ? ' selected' : ''}>${esc(m.fullName)} (${esc(m.membershipType)}${m.canBorrow ? '' : ', blocked'})</option>`).join('');
      return `
<p class="note-ok">${esc(shelfText)}</p>
<div class="field">
  <label class="label" for="lendTo">Lend to</label>
  <select class="input" id="lendTo"><option value="">Choose a member…</option>${options}</select>
</div>
<button class="btn" type="button" data-action="lend">Lend this book</button>
${borrowerListHtml(d)}`;
    }
    return `
<p class="note-ok">${esc(shelfText)}</p>
<button class="btn" type="button" data-action="lend">Borrow this book</button>`;
  }

  // 4. Nothing on the shelf
  if (b.totalCopies === 0) {
    return '<p class="note-warn">This title has no copies in circulation at the moment.</p>';
  }
  let dueNote = '';
  if (b.nextDueOn) {
    dueNote = daysUntil(b.nextDueOn) < 0
      ? ` It was due back ${esc(fmtDate(b.nextDueOn))} and is overdue.`
      : ` Next copy due back ${esc(fmtDate(b.nextDueOn))}.`;
  }
  let html = b.onLoanCopies > 0
    ? `<p class="note-warn">Out on loan.${dueNote}</p>`
    : '<p class="note-warn">Every copy is set aside for members who placed a hold.</p>';

  if (!librarian && d.borrowers.length === 1) {
    const br = d.borrowers[0];
    html += `
<p class="borrower">${icon('user', { size: 24, color: '#5B3418' })}<span>Borrowed by <strong>${esc(br.name)}</strong></span></p>
<p class="note-lock" style="margin-bottom:16px">${icon('lock', { size: 24, color: '#5B3418' })}<span>Only ${esc(br.name)} can return this book.</span></p>`;
  } else {
    html += borrowerListHtml(d);
  }

  if (d.myHold) {
    html += `
<p class="note-ok">You are number ${d.myHold.position} in the queue. The next copy that comes back will be set aside for you.</p>
<button class="btn-outline full" type="button" data-action="cancel-hold" data-res="${d.myHold.reservationId}">Cancel my hold</button>`;
  } else if (d.canPlaceHold) {
    const waiting = b.pendingHolds === 0 ? 'Nobody is waiting yet.' : `${plural(b.pendingHolds, 'person is', 'people are')} waiting.`;
    html += `
<p style="margin:0 0 12px;font-size:17px">${esc(waiting)} Place a hold and we will keep the next copy for you.</p>
<button class="btn" type="button" data-action="hold">Place a hold</button>`;
  }
  return html;
}

// ------------------------------------------------------------------ actions
$('aside').addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-action]');
  if (!btn || state.busy) return;
  const action = btn.dataset.action;
  state.busy = true;
  btn.disabled = true;
  state.error = null;
  try {
    if (action === 'lend') {
      const body = { bookId: state.selected };
      if (librarian) {
        if (!state.lendTo) throw new Error('Please choose who is borrowing the book.');
        body.memberId = Number(state.lendTo);
      }
      const r = await api('/loans', { method: 'POST', body });
      state.stamp = 'lent';
      state.message = { kind: 'ok', text: librarian && body.memberId !== me.memberId
        ? `Lent to ${r.memberName}. Due back ${fmtDate(r.dueOn)}.`
        : `It is yours until ${fmtDate(r.dueOn)}. Enjoy the book!` };
    } else if (action === 'return') {
      const r = await api(`/loans/${btn.dataset.loan}/return`, { method: 'POST' });
      state.stamp = 'back';
      let text = Number(r.fine) > 0
        ? `Returned ${plural(r.daysLate, 'day', 'days')} late. A fine of ${money(r.fine)} has been added.`
        : 'Back on the shelf. Thank you!';
      if (r.heldForNextMember) text += ' The copy is now set aside for the next member waiting.';
      state.message = { kind: Number(r.fine) > 0 ? 'warn' : 'ok', text };
    } else if (action === 'renew') {
      const r = await api(`/loans/${btn.dataset.loan}/renew`, { method: 'POST' });
      state.stamp = 'renewed';
      state.message = { kind: 'ok', text: `Renewed. It is now due ${fmtDate(r.dueOn)}.` };
    } else if (action === 'hold') {
      const r = await api('/reservations', { method: 'POST', body: { bookId: state.selected } });
      state.stamp = 'hold';
      state.message = { kind: 'ok', text: `Hold placed. You are number ${r.position} in the queue.` };
    } else if (action === 'cancel-hold') {
      await api(`/reservations/${btn.dataset.res}/cancel`, { method: 'POST' });
      state.stamp = null;
      state.message = { kind: 'ok', text: 'Your hold is cancelled.' };
    }
    await Promise.all([loadDetail(false), loadBooks(false)]);
  } catch (err) {
    state.error = err.message;
    state.stamp = null;
    state.message = null;
    renderAside(false);
    shake($('sheet'));
  } finally {
    state.busy = false;
  }
});

// ------------------------------------------------------------------ start
renderChips();
await loadBooks(true);
if (state.selected) loadDetail(true);
