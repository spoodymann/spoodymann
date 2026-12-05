/* Baglanti kopyalama — rapor paylasim cubugu */
(function () {
  function kopyala(metin, geriBildirim) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(metin).then(geriBildirim, function () { eskiYontem(metin, geriBildirim); });
      return;
    }
    eskiYontem(metin, geriBildirim);
  }

  function eskiYontem(metin, geriBildirim) {
    var ta = document.createElement('textarea');
    ta.value = metin;
    ta.setAttribute('readonly', '');
    ta.style.position = 'fixed';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    try { document.execCommand('copy'); geriBildirim(); } catch (e) { /* sessiz */ }
    document.body.removeChild(ta);
  }

  document.addEventListener('click', function (e) {
    var btn = e.target.closest ? e.target.closest('.spoody-paylas__kopyala') : null;
    if (!btn) { return; }
    var url = btn.getAttribute('data-url') || window.location.href;
    var eski = btn.textContent;
    kopyala(url, function () {
      btn.textContent = 'Kopyalandı';
      setTimeout(function () { btn.textContent = eski; }, 1500);
    });
  });
})();
