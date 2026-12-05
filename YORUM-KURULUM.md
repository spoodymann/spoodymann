# Yorum Sistemi — Kurulum

Her rapor sayfasının en altında **Yorumlar** bölümü var. Yorumlar sayfa başına ayrıdır
ve yalnızca bölüm ekrana yaklaşınca yüklenir (sayfa hızını etkilemez).

**Durum: Telegram yorumları aktif.** Site ID: `5rJJB7Jx` · Site: Spoodyman ·
Domain: `spoodymann.github.io`. Yönetici: Feridun Toprak (website owner).

Aşağıdaki adımlar yalnızca yeniden kurulum veya başka bir sağlayıcıya geçiş içindir.

---

## Telegram (önerilen)

Türkiye'de yaygın, ücretsiz, reklamsız. Okuyucu Telegram hesabıyla yorum yazar;
sen de Telegram üzerinden cevap verirsin. Yorumlar sitede görünür.

### 1. Site oluştur
1. https://comments.app adresine git.
2. **Telegram ile giriş yap** (Telegram uygulamasından gelen onayı kabul et).
3. **Connect website** → şu bilgileri gir:
   - Site adı: `Spoodyman`
   - Domain: `spoodymann.github.io`
4. Karşına çıkan **Site ID**'yi kopyala.

> **Mevcut kurulum:** Site ID `5rJJB7Jx` olarak `js/yorum-config.js` dosyasına yazıldı.
> Yeniden kurulum gerekmiyor.

### 2. Siteye yaz
`js/yorum-config.js` dosyasını aç:

```js
window.SPOODY_YORUM = {
  provider: "telegram",
  telegramSiteId: "BURAYA_SITE_ID",
  ...
};
```

`BURAYA_SITE_ID` yerine kopyaladığın ID'yi yaz. Commit + push. Hepsi bu.

### 3. Cevap verme
- comments.app panelinden veya Telegram'daki **DiscussBot** sohbetinden yorumları görürsün.
- Bir yoruma **cevap** yazdığında siteye de düşer.
- Yeni yorumlar varsayılan olarak **onay bekler**. Panelden "auto-approve" açabilirsin.
- Kötüye kullanımda kullanıcıyı banlayabilir, yorumu silebilirsin.

---

## Disqus (alternatif)

Disqus hesabın varsa:

1. https://disqus.com/admin/create/ → site oluştur, **shortname** al.
2. `js/yorum-config.js` içinde:
   ```js
   provider: "disqus",
   disqusShortname: "spoodyman",
   ```
3. Commit + push.

Not: Disqus reklam gösterir ve okuyucudan Google/Facebook/Disqus hesabı ister.

---

## Yapılandırma yoksa ne olur?

Yorum bölümü yine görünür; "Yorumlar yakında burada açılacak" mesajı ve
`spoodymann@gmail.com` adresine e-posta bağlantısı çıkar. Site ID eklenince
otomatik olarak gerçek yoruma döner.

---

## Teknik notlar

| Dosya | Görev |
|---|---|
| `js/yorum-config.js` | Sağlayıcı + Site ID ayarı |
| `js/yorum.js` | Bölüm görününce widget'ı yükler (IntersectionObserver) |
| `css/yorum.css` | Yorum bölümü stilleri |
| `scripts/rapor-seo.ps1` | Her rapora yorum bölümünü ekler (günlük otomatik) |

- Widget yalnızca yorum bölümü görünüme girince yüklenir; LCP/INP etkilenmez.
- Yorumlar JS ile geldiği için arama motoru indeksine girmez (normaldir).
- Sayfa kimliği: her raporun canonical URL'si.
- Yorum bölümü 1.340 raporun tamamına eklendi; yeni raporlara günlük akışta otomatik eklenir.
