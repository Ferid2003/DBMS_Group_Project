import { api, esc, icon, initPage, fmtDate, todayIso, dueText, plural, money, alertHtml } from './app.js';

const me = await initPage('loans');
const librarian = me.role === 'librarian';
const $ = (id) => document.getElementById(id);

const state = {
  filter: new URLSearchParams(location.search).get('filter') || 'all',
  rows: [],
  returned: {},   // loanId -> return result (row stays, shown as "Returned")
  notes: {},      // loanId -> { kind, text }
  busy: false,
};

$('rule').textContent = librarian
  ? 'As a librarian you can return any book, and you see every borrower’s contact details.'
  : 'You can only return the books you borrowed yourself.';
if (!librarian) {
  $('footText').innerHTML = 'Want to borrow a book? Open the catalog, touch the book, and press <strong>Borrow this book</strong>.';
}

async function loadSummary() {
  const all = state.filter === 'all' ? state.rows : await api('/loans');
  const out = all.filter((r) => !state.returned[r.loanId]);
  const late = out.filter((r) => r.overdue).length;
  let text = `${out.length} ${out.length === 1 ? 'book is' : 'books are'} out on loan`;
  text += late ? `, and ${late} ${late === 1 ? 'is' : 'are'} overdue.` : '.';
  if (out.length === 0) text = 'No books are out on loan right now.';
  $('summary').textContent = text;
}

async function load() {
  state.rows = await api(`/loans?filter=${encodeURIComponent(state.filter)}`);
  state.returned = {};
  state.notes = {};
  render(true);
  loadSummary();
}

function rowHtml(r, i, animate) {
  const done = state.returned[r.loanId];
  const note = state.notes[r.loanId];
  const who = r.mine ? 'you' : r.memberName;
  const contact = librarian && !r.mine && (r.memberEmail || r.memberPhone)
    ? `<div class="contact">${esc([r.memberEmail, r.memberPhone].filter(Boolean).join(' · '))}</div>` : '';

  let status;
  if (done) {
    status = `<div class="back">Back on the shelf, ${esc(fmtDate(todayIso()))}.</div>`
      + (Number(done.fine) > 0 ? `<div class="fine-note">Returned ${plural(done.daysLate, 'day', 'days')} late: a fine of ${money(done.fine)} was added.</div>` : '');
  } else {
    const fineSoFar = librarian && r.overdue ? ` · fine so far ${money(r.estimatedFine)}` : '';
    status = `<div class="due${r.overdue ? ' late' : ''}">${icon('clock')}${esc(dueText(r.daysLeft))}${esc(fineSoFar)}</div>`;
  }

  let actions = '';
  if (done) {
    actions = '<div class="stamp tilt8">Returned</div>';
  } else if (r.canReturn) {
    const canRenew = r.mine && !r.overdue && r.renewals < 2;
    actions = `<div class="actions">
      ${canRenew ? `<button class="btn-outline small" type="button" data-action="renew" data-loan="${r.loanId}">Renew</button>` : ''}
      <button class="btn inline" type="button" data-action="return" data-loan="${r.loanId}" aria-label="Mark ${esc(r.title)} as returned">Mark as returned</button>
    </div>`;
  } else {
    actions = `<div class="lock">${icon('lock', { size: 26, color: '#5B3418' })}<span>Only ${esc(r.memberName)} can return this book.</span></div>`;
  }

  const noteHtml = note
    ? (note.kind === 'error' ? `<div class="row-msg">${alertHtml(note.text)}</div>`
      : `<p class="row-msg note-ok" style="margin:0">${esc(note.text)}</p>`)
    : '';

  return `
<li class="ledger-row${animate ? ' slide-in' : ''}" style="animation-delay:${i * 120}ms">
  <div class="main${done ? ' settle' : ''}">
    <div class="t">${esc(r.title)}</div>
    <div class="who">Borrowed by <strong>${esc(who)}</strong></div>
    ${contact}
    ${status}
  </div>
  ${actions}
  ${noteHtml}
</li>`;
}

function render(animate) {
  const rows = $('rows');
  if (state.rows.length === 0) {
    const empty = { all: 'No books are out on loan right now.', overdue: 'Nothing is overdue. Lovely.', mine: 'You have no books at the moment.' }[state.filter];
    rows.innerHTML = `<li class="ledger-row"><div class="main"><div class="who">${esc(empty)}</div></div></li>`;
    $('allBack').hidden = true;
    return;
  }
  rows.innerHTML = state.rows.map((r, i) => rowHtml(r, i, animate)).join('');
  $('allBack').hidden = !state.rows.every((r) => state.returned[r.loanId]);
}

$('filters').addEventListener('click', (e) => {
  const b = e.target.closest('button[data-filter]');
  if (!b) return;
  state.filter = b.dataset.filter;
  document.querySelectorAll('#filters .chip').forEach((c) => c.setAttribute('aria-pressed', String(c === b)));
  history.replaceState(null, '', state.filter === 'all' ? 'loans.html' : `?filter=${state.filter}`);
  load();
});

$('rows').addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-action]');
  if (!btn || state.busy) return;
  const loanId = Number(btn.dataset.loan);
  state.busy = true;
  btn.disabled = true;
  try {
    if (btn.dataset.action === 'return') {
      state.returned[loanId] = await api(`/loans/${loanId}/return`, { method: 'POST' });
      delete state.notes[loanId];
      if (state.returned[loanId].heldForNextMember) {
        state.notes[loanId] = { kind: 'ok', text: 'It is now set aside for the next member in the hold queue.' };
      }
    } else {
      const r = await api(`/loans/${loanId}/renew`, { method: 'POST' });
      const row = state.rows.find((x) => x.loanId === loanId);
      row.dueOn = r.dueOn;
      row.renewals = r.renewals;
      const [y, m, d] = r.dueOn.split('-').map(Number);
      const today = new Date(); today.setHours(0, 0, 0, 0);
      row.daysLeft = Math.round((new Date(y, m - 1, d) - today) / 86400000);
      state.notes[loanId] = { kind: 'ok', text: `Renewed. It is now due ${fmtDate(r.dueOn)}.` };
    }
  } catch (err) {
    state.notes[loanId] = { kind: 'error', text: err.message };
  } finally {
    state.busy = false;
    render(false);
    loadSummary();
  }
});

document.querySelectorAll('#filters .chip').forEach((c) => c.setAttribute('aria-pressed', String(c.dataset.filter === state.filter)));
load();
