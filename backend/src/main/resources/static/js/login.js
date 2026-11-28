import { api, renderPublicShell, heroBookHtml, fieldErrorHtml, alertHtml, shake, setBusy } from './app.js';

renderPublicShell();
document.getElementById('heroBook').innerHTML = heroBookHtml(true);

const $ = (id) => document.getElementById(id);
const email = $('email');
const pw = $('pw');

function showErrors({ e = '', p = '', form = '' }) {
  email.classList.toggle('invalid', !!e);
  pw.classList.toggle('invalid', !!p);
  email.setAttribute('aria-invalid', String(!!e));
  pw.setAttribute('aria-invalid', String(!!p));
  $('emailErr').innerHTML = e ? fieldErrorHtml(e) : '';
  $('pwErr').innerHTML = p ? fieldErrorHtml(p) : '';
  $('formErr').innerHTML = form ? alertHtml(form) : '';
}

$('form').addEventListener('submit', async (ev) => {
  ev.preventDefault();
  const em = email.value.trim();
  let e = '';
  let p = '';
  if (!em) e = 'Please type your email address.';
  else if (em.indexOf('@') < 1 || em.indexOf('.') === -1) e = 'That does not look like an email address. Example: name@mail.com';
  if (!pw.value) p = 'Please type your password.';
  if (e || p) { showErrors({ e, p }); shake($('shakeBox')); return; }

  setBusy($('submit'), true);
  try {
    await api('/auth/login', { method: 'POST', body: { email: em, password: pw.value } });
    showErrors({});
    $('doneEmail').textContent = em.toLowerCase();
    $('formState').hidden = true;
    $('doneState').hidden = false;
    $('enter').focus();
  } catch (err) {
    if (err.status === 401) showErrors({ p: err.message });
    else showErrors({ form: err.message });
    shake($('shakeBox'));
  } finally {
    setBusy($('submit'), false);
  }
});
