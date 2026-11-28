import { api, esc, icon, initPage, fmtDate, todayIso, dueText, plural, money, alertHtml } from './app.js';

const me = await initPage('desk');
const $ = (id) => document.getElementById(id);

if (me.role !== 'librarian') {
  $('summary').textContent = '';
  $('notLibrarian').hidden = false;
} else {
  $('deskContent').hidden = false;
  const state = { overdue: [], fines: [], members: [], returned: {}, paid: {}, notes: {}, busy: false };

  const noteHtml = (key) => {
    const n = state.notes[key];
    if (!n) return '';
    return n.kind === 'error' ? `<div style="flex-basis:100%">${alertHtml(n.text)}</div>`
      : `<p class="note-ok" style="flex-basis:100%;margin:0">${esc(n.text)}</p>`;
  };

  function renderSummary() {
    const late = state.overdue.filter((r) => !state.returned[r.loanId]).length;
    const unpaid = state.fines.filter((f) => !state.paid[f.fineId]);
    const owed = unpaid.reduce((s, f) => s + Number(f.amount), 0);
    const members = state.members.filter((m) => m.role === 'member');
    const blocked = members.filter((m) => !m.canBorrow).length;
    $('summary').textContent = `${plural(late, 'book is', 'books are')} overdue · ${plural(unpaid.length, 'unpaid fine', 'unpaid fines')} (${money(owed)}) · ${plural(members.length, 'member', 'members')}, ${blocked} of them blocked from borrowing.`;
  }

  function renderOverdue(animate) {
    $('overdue').innerHTML = state.overdue.length === 0
      ? '<li class="ledger-row"><div class="main"><div class="who">Nothing is overdue. Lovely.</div></div></li>'
      : state.overdue.map((r, i) => {
        const done = state.returned[r.loanId];
        return `
<li class="ledger-row${animate ? ' slide-in' : ''}" style="animation-delay:${i * 100}ms">
  <div class="main${done ? ' settle' : ''}">
    <div class="t">${esc(r.title)}</div>
    <div class="who">Borrowed by <strong>${esc(r.memberName)}</strong></div>
    <div class="contact">${esc([r.memberEmail, r.memberPhone].filter(Boolean).join(' · '))}</div>
    ${done
      ? `<div class="back">Back on the shelf, ${esc(fmtDate(todayIso()))}.</div>${Number(done.fine) > 0 ? `<div class="fine-note">Fine of ${money(done.fine)} added for ${plural(done.daysLate, 'day', 'days')}.</div>` : ''}`
      : `<div class="due late">${icon('clock')}${esc(dueText(r.daysLeft))} · fine so far ${money(r.estimatedFine)}</div>`}
  </div>
  ${done ? '<div class="stamp tilt8">Returned</div>'
    : `<button class="btn inline" type="button" data-action="return" data-id="${r.loanId}" aria-label="Mark ${esc(r.title)} as returned">Mark as returned</button>`}
  ${noteHtml('loan' + r.loanId)}
</li>`;
      }).join('');
  }

  function renderFines() {
    $('fines').innerHTML = state.fines.length === 0
      ? '<li class="plain-row"><span>No unpaid fines.</span></li>'
      : state.fines.map((f) => `
<li class="plain-row">
  <div style="min-width:0;flex:1 1 280px">
    <div class="t" style="font-size:24px">${esc(f.memberName)}</div>
    <div class="s">${esc(f.title)} · ${f.reason === 'overdue' ? `${plural(f.daysLate, 'day', 'days')} late` : f.reason === 'damage' ? 'damaged book' : 'lost book'} · issued ${esc(fmtDate(f.issuedOn))}</div>
  </div>
  <span class="money">${money(f.amount)}</span>
  ${state.paid[f.fineId] ? '<div class="stamp tilt8" style="font-size:20px;padding:2px 12px">Paid</div>'
    : `<button class="btn-outline small" type="button" data-action="pay" data-id="${f.fineId}">Mark as paid</button>`}
  ${noteHtml('fine' + f.fineId)}
</li>`).join('');
  }

  function renderMembers() {
    $('members').innerHTML = state.members.filter((m) => m.role === 'member').map((m) => `
<tr>
  <td class="name">${esc(m.fullName)}<div style="font-weight:400;font-size:14px;color:#5B3418">${esc(m.email)}</div></td>
  <td>${esc(m.membershipType)}</td>
  <td>${m.activeLoans} of ${m.maxActiveLoans}</td>
  <td>${m.overdueLoans ? `<strong style="color:#7B2A17">${m.overdueLoans}</strong>` : '0'}</td>
  <td class="money" style="font-size:16px">${money(m.unpaidFines)}</td>
  <td>${m.canBorrow ? `<span class="ok">${icon('check', { size: 18 })} Yes</span>` : `<span class="reason">${esc(m.blockReason)}</span>`}</td>
  <td>${m.status === 'active'
    ? `<button class="btn-outline" type="button" data-action="suspend" data-id="${m.memberId}" aria-label="Suspend ${esc(m.fullName)}">Suspend</button>`
    : `<button class="btn-outline" type="button" data-action="reinstate" data-id="${m.memberId}" aria-label="Reinstate ${esc(m.fullName)}">Reinstate</button>`}
    ${state.notes['member' + m.memberId] ? alertHtml(state.notes['member' + m.memberId].text) : ''}</td>
</tr>`).join('');
  }

  async function loadAll(animate) {
    [state.overdue, state.fines, state.members] = await Promise.all([
      api('/loans?filter=overdue'), api('/fines/unpaid'), api('/members'),
    ]);
    state.returned = {};
    state.paid = {};
    renderOverdue(animate);
    renderFines();
    renderMembers();
    renderSummary();
  }

  document.addEventListener('click', async (e) => {
    const btn = e.target.closest('button[data-action]');
    if (!btn || state.busy) return;
    const id = Number(btn.dataset.id);
    const action = btn.dataset.action;
    const key = { return: 'loan', pay: 'fine', suspend: 'member', reinstate: 'member' }[action] + id;
    state.busy = true;
    btn.disabled = true;
    state.notes = {};
    try {
      if (action === 'return') {
        state.returned[id] = await api(`/loans/${id}/return`, { method: 'POST' });
        if (state.returned[id].heldForNextMember) {
          state.notes[key] = { kind: 'ok', text: 'The copy is now set aside for the next member in the hold queue.' };
        }
        const [fines, members] = await Promise.all([api('/fines/unpaid'), api('/members')]);
        const paid = state.paid;
        state.fines = fines;
        state.paid = paid;
        state.members = members;
      } else if (action === 'pay') {
        await api(`/fines/${id}/pay`, { method: 'POST' });
        state.paid[id] = true;
        state.members = await api('/members');
      } else {
        const updated = await api(`/members/${id}/status`, { method: 'POST', body: { status: action === 'suspend' ? 'suspended' : 'active' } });
        state.members = state.members.map((m) => (m.memberId === id ? updated : m));
      }
    } catch (err) {
      state.notes[key] = { kind: 'error', text: err.message };
    } finally {
      state.busy = false;
      renderOverdue(false);
      renderFines();
      renderMembers();
      renderSummary();
    }
  });

  loadAll(true);
}
