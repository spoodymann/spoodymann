/* Istatistik raporlari: mobil tablo sutun paylari ve kart gorunumu (yalnizca gorsel siniflandirma). */
(function () {
  function thMetni(th) {
    var c = th.cloneNode(true);
    Array.prototype.forEach.call(c.querySelectorAll('br'), function (br) { br.replaceWith(' '); });
    return c.textContent.replace(/\s+/g, ' ').trim();
  }
  Array.prototype.forEach.call(document.querySelectorAll('.table-wrap'), function (wrap) {
    var t = wrap.querySelector('table');
    if (!t) return;
    if (!t.classList.contains('signal-table')) {
      var ths = Array.prototype.map.call(t.querySelectorAll('thead th'), thMetni);
      var cls = '';
      if (ths.length === 4) {
        if (ths[0].charAt(0) === '#') cls = 't-ja';
        else if (ths[1] === 'Galop') cls = 't-galop';
        else if (ths[1].indexOf('Ara') === 0) cls = 't-ara';
        else cls = 't-eslesme';
      } else if (ths.length === 6) {
        cls = ths.indexOf('Geçiş') !== -1 ? 't-mesafe' : 't-pist';
      }
      if (cls) t.classList.add(cls);
    }
    if (t.classList.contains('signal-table') || t.classList.contains('t-mesafe')) {
      var basliklar = wrap.querySelectorAll('thead th');
      Array.prototype.forEach.call(wrap.querySelectorAll('tbody tr'), function (tr) {
        Array.prototype.forEach.call(tr.cells, function (td, i) {
          if (basliklar[i]) td.setAttribute('data-label', thMetni(basliklar[i]));
        });
      });
    }
  });
  if (document.body.classList.contains('mobil-sigdirma')) {
    Array.prototype.forEach.call(document.querySelectorAll('table.style'), function (t) {
      var ths = Array.prototype.map.call(t.querySelectorAll('thead th'), thMetni);
      if (!ths.length) return;
      Array.prototype.forEach.call(t.querySelectorAll('tbody tr'), function (tr) {
        Array.prototype.forEach.call(tr.cells, function (td, i) {
          if (ths[i]) td.setAttribute('data-label', ths[i]);
        });
      });
    });
  }
})();
