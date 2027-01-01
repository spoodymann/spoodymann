/* Ziyaretci sayaci (googletagmanager, G-N0CWBQ8K4X) yalniz izin verilince yuklenir.
   Secim bu tarayicida 12 ay saklanir; gizlilik.html sayfasindaki dugmeyle degistirilir. */
(function () {
  var ID = 'G-N0CWBQ8K4X', AD = 'spoody-izin', SURE = 365 * 864e5;
  var gizlilik = new URL('../gizlilik.html', document.currentScript.src).href;
  var kutu = null, yuklendi = false;

  function oku() {
    try {
      var k = JSON.parse(localStorage.getItem(AD));
      return k && Date.now() - k.t < SURE ? k.c : null;
    } catch (e) { return null; }
  }
  function basla() {
    window['ga-disable-' + ID] = false;
    if (yuklendi) { return; }
    yuklendi = true;
    window.dataLayer = window.dataLayer || [];
    window.gtag = function () { window.dataLayer.push(arguments); };
    window.gtag('js', new Date());
    window.gtag('config', ID, { allow_google_signals: false, allow_ad_personalization_signals: false, cookie_expires: 31536000 });
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://www.googletagmanager.com/gtag/js?id=' + ID;
    document.head.appendChild(s);
  }
  function durdur() {
    window['ga-disable-' + ID] = true;
    document.cookie.split(';').forEach(function (c) {
      var a = c.split('=')[0].trim();
      if (!/^_ga/.test(a)) { return; }
      ['', ';domain=' + location.hostname, ';domain=.' + location.hostname].forEach(function (d) {
        document.cookie = a + '=;expires=Thu, 01 Jan 1970 00:00:00 GMT;path=/' + d;
      });
    });
  }
  function sec(c) {
    try { localStorage.setItem(AD, JSON.stringify({ c: c, t: Date.now() })); } catch (e) { /* saklanamazsa yeniden sorulur */ }
    if (kutu) { kutu.remove(); kutu = null; }
    if (c === 'evet') { basla(); } else { durdur(); }
    durum();
  }
  function durum() {
    var d = document.getElementById('izin-durum'), c = oku();
    if (d) { d.textContent = c === 'evet' ? 'Şu anki seçimin: sayaca izin verdin.' : c ? 'Şu anki seçimin: sayacı reddettin.' : 'Henüz seçim yapmadın, sayaç çalışmıyor.'; }
  }
  function sor() {
    if (kutu) { return; }
    kutu = document.createElement('div');
    kutu.id = 'izin-kutu';
    kutu.setAttribute('role', 'region');
    kutu.setAttribute('aria-label', 'Ziyaretçi sayacı izni');
    kutu.innerHTML = '<style>#izin-kutu{position:fixed;z-index:99;left:0;right:0;bottom:0;display:flex;flex-wrap:wrap;align-items:center;justify-content:center;gap:10px 24px;box-sizing:border-box;padding:12px 16px;background:#0c1440;color:#fff;font:15px/1.4 Arial,sans-serif;text-align:left}' +
      '#izin-kutu p{margin:0;max-width:62ch;color:#fff;font:inherit}#izin-kutu a{color:#ffe14a;font:inherit;text-decoration:underline}' +
      '#izin-kutu div{display:flex;gap:10px}#izin-kutu button{min-width:116px;min-height:44px;margin:0;padding:6px 16px;border:0;border-radius:6px;background:#fff;color:#0c1440;font:700 15px/1.2 Arial,sans-serif;cursor:pointer}' +
      '#izin-kutu button:focus-visible{outline:3px solid #ffe14a;outline-offset:2px}@media(max-width:600px){#izin-kutu div{width:100%}#izin-kutu button{flex:1}}@media print{#izin-kutu{display:none}}</style>' +
      '<p>Siteye kaç kişinin geldiğini Google Analytics ile saymak istiyoruz. Reddedersen sayaç çalışmaz, site aynı şekilde açılır. <a href="' + gizlilik + '">Gizlilik</a></p>' +
      '<div><button type="button" data-c="hayir">Reddet</button><button type="button" data-c="evet">Kabul et</button></div>';
    kutu.addEventListener('click', function (e) {
      var c = e.target.getAttribute('data-c');
      if (c) { e.stopPropagation(); sec(c); }
    });
    document.body.appendChild(kutu);
  }

  var c = oku();
  if (c === 'evet') { basla(); } else if (!c) { sor(); }
  durum();
  var d = document.getElementById('izin-degistir');
  if (d) { d.addEventListener('click', sor); }
})();
