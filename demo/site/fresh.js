// The script of the "starting fresh" pages (short and long form). Every 3 seconds it asks for this page's own address again; when the
// answer is no longer this page, it loads the address again, hash included. It keeps nothing in the tab and goes nowhere else.
(function () {
  'use strict';
  var main = document.querySelector('main[data-form]');
  var form = main ? main.getAttribute('data-form') : '';
  if (!form) {
    return;
  }

  function wait() {
    setTimeout(poll, 3000);
  }

  function poll() {
    fetch(location.href, { cache: 'no-store', credentials: 'same-origin' }).then(function (response) {
      if (response.headers.get('X-OcuDocket-Proxy') === form) {
        wait();
        return;
      }
      location.reload();
    }, wait);
  }

  wait();
}());
