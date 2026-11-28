import { api, esc, icon, initPage, fmtDate, fmtLongDate, dueText, plural, money, alertHtml } from './app.js';

let me = await initPage('account');
const $ = (id) => document.getElementById(id);
const notes = {};       // key -> { kind, text }
const stamps = {};      // fineId -> true (just paid)
let flash = null;       // message after returning a book (the row disappears)
let firstTop = true;    // the card slides in only on the first paint
let busy = false;

function noteHtml(key) {
  const n = notes[key];
  if (!n) return '';
  return n.kind === 'error'
    ? `<div style="flex-basis:100%">${alertHtml(n.text)}</div>`
    : `<p class="note-ok" style="flex-basis:100%;margin:0">${esc(n.text)}</p>`;
}

// ------------------------------------------------------------------ card + status
function renderTop() {
  const expired = me.membershipExpiresOn < new Date().toISOString().slice(0, 10);
  const stamp = me.status === 'suspended' ? '<div class="stamp red">Suspended</div>'
    : expired ? '<div class="stamp red">Expired</div>' : '<div class="stamp">Active</div>';
  const left = Math.max(0, me.maxActiveLoans - me.activeLoans);
  const status = me.canBorrow
    ? `<p class="note-ok">You can borrow ${plural(left, 'more book', 'more books')}.</p>`
    : `<p class="note-warn">Borrowing is paused: ${esc(me.blockReason)}</p>`;

  $('top').innerHTML = `
<div class="library-card dogear${firstTop ? ' card-in' : ''}">
  <div class="kicker">Library card · ${esc(me.membershipType)}</div>
  <div class="name">${esc(me.fullName)}</div>
  <div class="line">${esc(me.email)}</div>
  ${me.phone ? `<div class="line">${esc(me.phone)}</div>` : ''}
  <div class="line" style="margin-top:6px">Member since ${esc(fmtLongDate(me.joinedOn))}</div>
  <div class="line">Valid until ${esc(fmtLongDate(me.membershipExpiresOn))}</div>
  ${stamp}
</div>
<div class="paper account-status">
  <div class="kicker">Borrowing</div>
  <p class="big">You have ${me.activeLoans} of ${me.maxActiveLoans} books.</p>
  ${status}
  <p>${esc(me.membershipType)} card: up to ${me.maxActiveLoans} books for ${me.loanPeriodDays} days. A late book costs ${money(me.dailyFine)} a day.</p>
  <p>Unpaid fines: <span class="money">${money(me.unpaidFines)}</span></p>
  ${flash ? `<p class="${flash.kind === 'warn' ? 'note-warn' : 'note-ok'}" style="margin:12px 0 0">${esc(flash.text)}</p>` : ''}
</div>`;
}

// ------------------------------------------------------------------ lists
async function renderLoans() {
  const rows = await api('/loans?filter=mine');
  $('myLoans').innerHTML = rows.length === 0
    ? '<li class="plain-row"><span>No books at the moment. <a href="catalog.html">Find one in the catalog</a>.</span></li>'
    : rows.map((r) => {
      const canRenew = !r.overdue && r.renewals < 2;
      return `
<li class="plain-row">
  <div style="min-width:0;flex:1 1 260px">
    <div class="t">${esc(r.title)}</div>
    <div class="s">Borrowed ${esc(fmtDate(r.loanedOn))} · due ${esc(fmtDate(r.dueOn))}${r.renewals ? ` · renewed ${plural(r.renewals, 'time', 'times')}` : ''}</div>
  </div>
  ${r.overdue ? `<span class="badge-late">${icon('warn')}${esc(dueText(r.daysLeft))}</span>` : `<span class="badge-ok">${icon('clock')}${esc(dueText(r.daysLeft))}</span>`}
  <div class="actions" style="display:flex;gap:10px;flex-wrap:wrap">
    ${canRenew ? `<button class="btn-outline small" type="button" data-action="renew" data-id="${r.loanId}">Renew</button>` : ''}
    <button class="btn-outline small" type="button" data-action="return" data-id="${r.loanId}">Mark as returned</button>
  </div>
  ${noteHtml('loan' + r.loanId)}
</li>`;
    }).join('');
}

const HOLD_TEXT = {
  pending: (h) => `Number ${h.position} in the queue`,
  ready: (h) => `Ready to collect until ${fmtDate(h.readyUntil)}`,
  fulfilled: () => 'Collected',
  cancelled: () => 'Cancelled',
  expired: () => 'Expired (not collected in time)',
};

async function renderHolds() {
  const rows = await api('/reservations/mine');
  $('myHolds').innerHTML = rows.length === 0
    ? '<li class="plain-row"><span>No holds. When every copy of a book is out, you can place a hold on its book page.</span></li>'
    : rows.map((h) => {
      const active = h.status === 'pending' || h.status === 'ready';
      return `
<li class="plain-row">
  <div style="min-width:0;flex:1 1 260px">
    <div class="t"><a href="catalog.html?book=${h.bookId}" style="color:inherit">${esc(h.title)}</a></div>
    <div class="s">Placed ${esc(fmtDate(h.reservedAt))}</div>
  </div>
  <span class="${h.status === 'ready' ? 'badge-late' : 'badge-ok'}">${icon(h.status === 'ready' ? 'check' : 'bookmark')}${esc(HOLD_TEXT[h.status](h))}</span>
  ${active ? `<button class="btn-outline small" type="button" data-action="cancel" data-id="${h.reservationId}">Cancel</button>` : ''}
  ${noteHtml('hold' + h.reservationId)}
</li>`;
    }).join('');
}

async function renderFines() {
  const rows = await api('/fines/mine');
  $('myFines').innerHTML = rows.length === 0
    ? '<li class="plain-row"><span>No fines. Thank you for bringing books back on time!</span></li>'
    : rows.map((f) => `
<li class="plain-row">
  <div style="min-width:0;flex:1 1 260px">
    <div class="t">${esc(f.title)}</div>
    <div class="s">${f.reason === 'overdue' ? `Returned ${plural(f.daysLate, 'day', 'days')} late` : f.reason === 'damage' ? 'Damaged book' : 'Lost book'} · issued ${esc(fmtDate(f.issuedOn))}</div>
  </div>
  <span class="money">${money(f.amount)}</span>
  ${f.paidOn
    ? (stamps[f.fineId] ? '<div class="stamp tilt8" style="font-size:20px;padding:2px 12px">Paid</div>' : `<span class="badge-ok">${icon('check')}Paid ${esc(fmtDate(f.paidOn))}</span>`)
    : `<button class="btn inline" type="button" data-action="pay" data-id="${f.fineId}">Pay now</button>`}
  ${noteHtml('fine' + f.fineId)}
</li>`).join('');
}

async function renderHistory() {
  const rows = await api('/loans/history');
  $('myHistory').innerHTML = rows.length === 0
    ? '<li class="plain-row"><span>Nothing returned yet.</span></li>'
    : rows.map((h) => `
<li class="plain-row">
  <div style="min-width:0">
    <div class="t" style="font-size:22px">${esc(h.title)}</div>
    <div class="s">${esc(fmtDate(h.loanedOn))} – returned ${esc(fmtDate(h.returnedOn))}</div>
  </div>
  ${h.late ? `<span class="badge-late">${icon('warn')}Late</span>` : `<span class="badge-ok">${icon('check')}On time</span>`}
</li>`).join('');
}

async function refreshAll() {
  me = await api('/auth/me');
  renderTop();
  firstTop = false;
  await Promise.all([renderLoans(), renderHolds(), renderFines(), renderHistory()]);
}

// ------------------------------------------------------------------ actions
document.addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-action]');
  if (!btn || busy) return;
  const id = Number(btn.dataset.id);
  const action = btn.dataset.action;
  const key = { renew: 'loan', return: 'loan', cancel: 'hold', pay: 'fine' }[action] + id;
  busy = true;
  btn.disabled = true;
  flash = null;
  Object.keys(notes).forEach((k) => delete notes[k]);
  try {
    if (action === 'return') {
      const r = await api(`/loans/${id}/return`, { method: 'POST' });
      flash = Number(r.fine) > 0
        ? { kind: 'warn', text: `“${r.title}” is back, ${plural(r.daysLate, 'day', 'days')} late: a fine of ${money(r.fine)} was added below.` }
        : { kind: 'ok', text: `“${r.title}” is back on the shelf. Thank you!` };
    } else if (action === 'renew') {
      const r = await api(`/loans/${id}/renew`, { method: 'POST' });
      notes[key] = { kind: 'ok', text: `Renewed. It is now due ${fmtDate(r.dueOn)}.` };
    } else if (action === 'cancel') {
      await api(`/reservations/${id}/cancel`, { method: 'POST' });
    } else if (action === 'pay') {
      await api(`/fines/${id}/pay`, { method: 'POST' });
      stamps[id] = true;
    }
  } catch (err) {
    notes[key] = { kind: 'error', text: err.message };
  } finally {
    busy = false;
    await refreshAll();
  }
});

refreshAll();
