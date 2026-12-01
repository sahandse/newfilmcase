(function () {
  'use strict';

  function showOfflineBanner(offline) {
    var existing = document.getElementById('fc-offline-banner');
    if (!offline) {
      if (existing) existing.remove();
      return;
    }
    if (existing) return;
    var bar = document.createElement('div');
    bar.id = 'fc-offline-banner';
    bar.setAttribute('role', 'status');
    bar.style.cssText =
      'position:fixed;bottom:16px;left:16px;right:16px;z-index:9999;' +
      'background:#1f2937;color:#fff;padding:12px 16px;border-radius:12px;' +
      'border:1px solid #f59e0b;text-align:center;font-family:inherit;font-size:14px;';
    bar.textContent = 'اتصال به اینترنت برقرار نیست. برخی بخش‌ها ممکن است در دسترس نباشند.';
    document.body.appendChild(bar);
  }

  window.addEventListener('offline', function () {
    showOfflineBanner(true);
  });
  window.addEventListener('online', function () {
    showOfflineBanner(false);
  });
  if (typeof navigator !== 'undefined' && navigator.onLine === false) {
    window.addEventListener('DOMContentLoaded', function () {
      showOfflineBanner(true);
    });
  }

  window.FilmcaseWebDownload = {
    copyLink: function (url) {
      if (!url) return Promise.resolve(false);
      if (navigator.clipboard && navigator.clipboard.writeText) {
        return navigator.clipboard.writeText(url).then(function () {
          return true;
        }).catch(function () {
          return false;
        });
      }
      return Promise.resolve(false);
    },
    openAdm: function (url) {
      if (!url) return;
      var intent = 'intent:' + encodeURIComponent(url) + '#Intent;action=android.intent.action.VIEW;package=com.dv.adm;end';
      window.location.href = intent;
    },
    openTondro: function (url) {
      if (!url) return;
      var intent = 'intent:' + encodeURIComponent(url) + '#Intent;action=android.intent.action.VIEW;package=ir.tondro.app;S.browser_fallback_url=' + encodeURIComponent('http://cafebazaar.ir/app/?id=ir.tondro.app') + ';end';
      window.location.href = intent;
    }
  };
})();
