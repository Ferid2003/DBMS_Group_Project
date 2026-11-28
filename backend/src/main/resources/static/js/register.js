import { api, esc, renderPublicShell, fieldErrorHtml, alertHtml, shake, setBusy, fmtLongDate, money } from './app.js';

renderPublicShell();
const $ = (id) => document.getElementById(id);

const FIELDS = [
  { id: 'fullName', label: 'Full name', type: 'text', auto: 'name' },
  { id: 'email', label: 'Email address', type: 'text', auto: 'email', mode: 'email' },
  { id: 'phone', label: 'Phone (optional)', type: 'tel', auto: 'tel' },
  { id: 'password', label: 'Password (at least 6 characters)', type: 'password', auto: 'new-password' },
  { id: 'confirmPassword', label: 'Type the password again', type: 'password', auto: 'new-password' },
];

$('fields').innerHTML = FIELDS.map((f) => `
<div class="field">
  <label for="${f.id}" class="label">${esc(f.label)}</label>
  <input id="${f.id}" class="input" type="${f.type}" autocomplete="${f.auto}"${f.mode ? ` inputmode="${f.mode}"` : ''}>
  <div id="${f.id}Err"></div>
</div>`).join('');

// Card types come from the membership_types table
const types = await api('/membership-types');
$('types').insertAdjacentHTML('beforeend', types.map((t, i) => `
<label class="radio-chip">
  <input type="radio" name="type" value="${t.membershipTypeId}"${i === 0 ? ' checked' : ''}>
  <span>${esc(t.name)}<small>${t.maxActiveLoans} books · ${t.loanPeriodDays} days · ${money(t.dailyFine)}/day late</small></span>
</label>`).join(''));

function showErrors(errs, formMessage = '') {
  for (const f of FIELDS) {
    const input = $(f.id);
    const msg = errs[f.id];
    input.classList.toggle('invalid', !!msg);
    input.setAttribute('aria-invalid', String(!!msg));
    $(`${f.id}Err`).innerHTML = msg ? fieldErrorHtml(msg) : '';
  }
  $('typeErr').innerHTML = errs.membershipTypeId ? fieldErrorHtml(errs.membershipTypeId) : '';
  $('formErr').innerHTML = formMessage ? alertHtml(formMessage) : '';
}

function validate(v) {
  const errs = {};
  if (!v.fullName) errs.fullName = 'Please type your full name.';
  if (!v.email) errs.email = 'Please type your email address.';
  else if (v.email.indexOf('@') < 1 || v.email.indexOf('.') === -1) errs.email = 'That does not look like an email address. Example: name@mail.com';
  if (v.phone && !/^\+?[0-9 ()-]{7,20}$/.test(v.phone)) errs.phone = 'Use digits only, for example +994 50 123 45 67.';
  if (!v.password) errs.password = 'Please choose a password.';
  else if (v.password.length < 6) errs.password = 'Please use at least 6 characters.';
  if (!v.confirmPassword) errs.confirmPassword = 'Please type the password again.';
  else if (v.confirmPassword !== v.password) errs.confirmPassword = 'The two passwords are not the same.';
  if (!v.membershipTypeId) errs.membershipTypeId = 'Please choose a card type.';
  return errs;
}

$('form').addEventListener('submit', async (ev) => {
  ev.preventDefault();
  const checked = document.querySelector('input[name="type"]:checked');
  const v = {
    fullName: $('fullName').value.trim(),
    email: $('email').value.trim(),
    phone: $('phone').value.trim(),
    password: $('password').value,
    confirmPassword: $('confirmPassword').value,
    membershipTypeId: checked ? Number(checked.value) : null,
  };
  const errs = validate(v);
  if (Object.keys(errs).length) { showErrors(errs); shake($('shakeBox')); return; }

  setBusy($('submit'), true);
  try {
    const account = await api('/auth/register', { method: 'POST', body: v });
    showErrors({});
    $('formState').hidden = true;
    $('doneState').hidden = false;
    $('newCard').innerHTML = `
<div class="library-card dogear card-in" style="max-width:420px">
  <div class="kicker">Library card · ${esc(account.membershipType)}</div>
  <div class="name">${esc(account.fullName)}</div>
  <div class="line">${esc(account.email)}</div>
  <div class="line" style="margin-top:6px">Member since ${esc(fmtLongDate(account.joinedOn))}</div>
  <div class="stamp">Welcome</div>
</div>`;
    $('enter').focus();
  } catch (err) {
    const fieldErrs = { ...(err.fields || {}) };
    if (err.field) fieldErrs[err.field] = err.message;
    showErrors(fieldErrs, Object.keys(fieldErrs).length ? '' : err.message);
    shake($('shakeBox'));
  } finally {
    setBusy($('submit'), false);
  }
});
