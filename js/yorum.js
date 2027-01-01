/* Yorum yukleyici — yalnizca okuyucu dugmeye basinca calisir.
   Telegram (comments.app) veya Disqus destekler. */
(function () {
  var cfg = window.SPOODY_YORUM || {};
  var alan = document.getElementById('spoody-yorum-alan');
  if (!alan) { return; }

  var yuklendi = false;

  function bosMesaj() {
    var p = document.createElement('p');
    p.className = 'spoody-yorum__bos';
    var baslik = alan.getAttribute('data-baslik') || 'Rapor';
    var eposta = cfg.eposta || '';
    var href = 'mailto:' + eposta + '?subject=' + encodeURIComponent('Yorum: ' + baslik);
    p.innerHTML = 'Yorumlar yakında burada açılacak. Şimdilik görüşünü ' +
      '<a href="' + href + '">e-posta ile</a> gönderebilirsin.';
    alan.appendChild(p);
  }

  function telegram() {
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://comments.app/js/widget.js?3';
    s.setAttribute('data-comments-app-website', cfg.telegramSiteId);
    s.setAttribute('data-limit', '20');
    s.setAttribute('data-color', '1F4E9C');
    s.setAttribute('data-darkmode', '0');
    s.setAttribute('data-dislikes', '0');
    alan.appendChild(s);
  }

  function disqus() {
    var d = document.createElement('div');
    d.id = 'disqus_thread';
    alan.appendChild(d);
    window.disqus_config = function () {
      this.page.url = alan.getAttribute('data-sayfa') || window.location.href;
      this.page.identifier = alan.getAttribute('data-sayfa') || window.location.pathname;
      this.page.title = alan.getAttribute('data-baslik') || document.title;
    };
    var ds = document.createElement('script');
    ds.src = 'https://' + cfg.disqusShortname + '.disqus.com/embed.js';
    ds.setAttribute('data-timestamp', String(Date.now()));
    ds.async = true;
    (document.head || document.body).appendChild(ds);
  }

  function yukle() {
    if (yuklendi) { return; }
    yuklendi = true;

    if (cfg.provider === 'telegram' && cfg.telegramSiteId) {
      telegram();
      return;
    }
    if (cfg.provider === 'disqus' && cfg.disqusShortname) {
      disqus();
      return;
    }
    bosMesaj();
  }

  // Yorumlar baska bir siteden (Telegram) gelir: yalniz okuyucu isteyince yuklenir.
  var dugme = document.createElement('button');
  dugme.type = 'button';
  dugme.textContent = 'Yorumları göster';
  dugme.style.cssText = 'min-height:44px;padding:6px 18px;border:1px solid #1f4e9c;border-radius:6px;background:#fff;color:#1f4e9c;font:700 15px/1.2 Arial,sans-serif;cursor:pointer';
  dugme.addEventListener('click', function () { dugme.remove(); yukle(); });
  alan.appendChild(dugme);
})();
