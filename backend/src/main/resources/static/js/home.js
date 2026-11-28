import { api, esc, icon, initPage, heroBookHtml, todayLong, dueText, plural } from './app.js';

const me = await initPage('home');
const librarian = me.role === 'librarian';

document.getElementById('today').textContent = todayLong();
document.getElementById('heroBook').innerHTML = heroBookHtml();

// ---- the cards (third card depends on the role) ----
const third = librarian
  ? { href: 'desk.html', icon: 'bell', title: 'Librarian desk', text: 'Overdue books, unpaid fines and member cards.', go: 'Open the desk' }
  : { href: 'account.html', icon: 'card', title: 'My library card', text: 'Your books, holds and fines in one place.', go: 'Open my card' };
const cards = [
  { href: 'catalog.html', icon: 'search', title: 'Find a book', text: 'Search the shelves by title or author.', go: 'Open the catalog', r: '-.7deg', bg: '#F1E3C0', radius: '4px 9px 6px 10px' },
  { href: 'loans.html', icon: 'swap', title: 'Lend or return', text: 'See who has which book, and mark books as returned.', go: 'Open the loan ledger', r: '.8deg', bg: '#EFDFB8', radius: '7px 4px 10px 5px' },
  { ...third, r: '-.4deg', bg: '#F1E3C0', radius: '5px 8px 4px 9px' },
];
document.getElementById('tasks').innerHTML = cards.map((c, i) => `
<a class="task-card lift deal dogear" href="${c.href}" style="--r:${c.r};animation-delay:${i * 0.12}s;background:${c.bg};border-radius:${c.radius}">
  ${icon(c.icon, { size: 52, color: '#5E1D0F', width: 1.6 })}
  <h2>${esc(c.title)}</h2>
  <p>${esc(c.text)}</p>
  <span class="go">${esc(c.go)} &rarr;</span>
</a>`).join('');

// ---- today at a glance (counts come from the database views) ----
const [stats, loans] = await Promise.all([api('/stats'), api('/loans')]);
const glance = [
  { n: stats.titles, label: 'Books in the library', note: 'Every title on our shelves' },
  { n: stats.on_loan, label: 'Out on loan', note: 'Currently with members' },
  { n: stats.overdue, label: 'Overdue', note: 'Needs a gentle reminder', alert: true },
];
document.getElementById('glanceCards').innerHTML = glance.map((g, i) => `
<div class="glance-card deal${g.alert ? ' alert-color' : ''}" style="animation-delay:${i * 110}ms">
  <div class="n">${esc(g.n)}</div>
  <div class="l">${esc(g.label)}</div>
  <div class="d">${esc(g.note)}</div>
</div>`).join('');

// ---- books on loan: the most urgent five ----
const urgent = [...loans].sort((a, b) => a.daysLeft - b.daysLeft).slice(0, 5);
const list = document.getElementById('loanList');
if (urgent.length === 0) {
  list.innerHTML = '<li class="plain-row"><span>Every book is home again.</span></li>';
} else {
  list.innerHTML = urgent.map((l, i) => `
<li class="plain-row deal" style="animation-delay:${i * 110}ms">
  <div style="min-width:0">
    <div class="t">${esc(l.title)}</div>
    <div class="s">Borrowed by ${l.mine ? 'you' : esc(l.memberName)}</div>
  </div>
  ${l.overdue
    ? `<span class="badge-late">${icon('warn')}${esc(dueText(l.daysLeft))}</span>`
    : `<span class="badge-ok">${icon('clock')}${esc(dueText(l.daysLeft))}</span>`}
</li>`).join('');
  if (loans.length > urgent.length) {
    list.insertAdjacentHTML('beforeend',
      `<li class="plain-row"><span class="s">…and ${plural(loans.length - urgent.length, 'more book', 'more books')} in the ledger.</span></li>`);
  }
}
