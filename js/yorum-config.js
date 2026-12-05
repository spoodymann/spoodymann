/* ============================================================
   YORUM AYARLARI
   Kurulum: https://comments.app -> Telegram ile giris -> Connect website
   Site ID'yi asagidaki telegramSiteId alanina yaz. Baska bir sey gerekmez.

   Alternatif: Disqus kullanmak istersen provider'i "disqus" yap ve
   disqusShortname alanini doldur.

   provider: "telegram" | "disqus" | "kapali"
   ============================================================ */
window.SPOODY_YORUM = {
  provider: "telegram",
  telegramSiteId: "",              // ornek: "1234567"
  disqusShortname: "",             // ornek: "spoodyman"
  eposta: "spoodymann@gmail.com"   // yapilandirma yoksa yedek iletisim
};
