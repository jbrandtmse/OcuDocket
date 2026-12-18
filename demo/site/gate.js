// The gate page's script: it sends the password in a request header (never in the address or the body) and, when the proxy
// sets the gate cookie, loads the same address again, which the proxy now passes.
(function () {
  'use strict';
  var form = document.getElementById('gate-form');
  var field = document.getElementById('gate-password');
  var notice = document.getElementById('gate-notice');
  var wrong = notice.getAttribute('data-wrong');
  var busy = false;

  form.addEventListener('submit', function (event) {
    event.preventDefault();
    if (busy) {
      return;
    }
    busy = true;
    notice.textContent = '';
    fetch('/_demo/gate', {
      method: 'POST',
      headers: { 'X-OcuDocket-Gate': field.value },
      credentials: 'same-origin',
      cache: 'no-store'
    }).then(function (response) {
      busy = false;
      if (response.status === 204) {
        location.reload();
        return;
      }
      notice.textContent = wrong;
      field.value = '';
      field.focus();
    }, function () {
      busy = false;
      notice.textContent = wrong;
      field.value = '';
      field.focus();
    });
  });
}());
