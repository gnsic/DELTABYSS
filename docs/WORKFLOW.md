# Telefondan çalışma rehberi

Bu rehber, DELTABYSS'i yalnızca Android telefonundan Claude Code ile geliştirmek içindir.

**Bağlantılar**
- Oyunun ana sürümü: https://gnsic.github.io/DELTABYSS/
- PR önizlemesi: https://gnsic.github.io/DELTABYSS/pr-preview/pr-N/ (bağlantı, PR'daki bot yorumunda verilir)

## A. Tek seferlik kurulum

Bu adımları sırayla yap. "Masaüstü modu" dediğim yerlerde Chrome'da github.com'u açıp ⋮ menüsünden **Masaüstü sitesi** seçeneğini işaretle.

1. **Kurulum PR'ını birleştir.** GitHub uygulamasında DELTABYSS → Pull requests → "[M0] Altyapı..." → **Merge** (Squash and merge). Birleştirince üç iş akışı kendiliğinden başlar: CI, Web ve Mirror Godot.
2. **GitHub Pages'i aç** (masaüstü modu). Web iş akışı bitince (2–4 dk) `gh-pages` dalı oluşur. Ardından Settings → Pages → Source: **Deploy from a branch**, Branch: **gh-pages**, klasör **/(root)** → Save. Bir iki dakika sonra ana bağlantıda başlangıç ekranını görürsün.
3. **Claude Code ortamını kontrol et.** Chrome'da claude.ai/code aç → ortam (environment) seçicisi. Ağ erişimi **Limited** (varsayılan) olsun ve "package managers" seçeneği açık kalsın. Ortama secret ya da şifre yazma.
4. **(Önerilir) `main` dalını koru** (masaüstü modu). Settings → Rules → Rulesets → New branch ruleset. Hedef: `main`. Kurallar: "Require a pull request before merging", "Require status checks to pass" (kontrol adı: `test`), "Block force pushes".
5. **İlk Claude Code oturumu: ortam doğrulama.** Aşağıdaki 1 numaralı şablonu gönder.

## B. Her görev için döngü

1. Claude uygulaması → **Code** → DELTABYSS deposu → yeni oturum.
2. İzin modunu **Plan** yap ve 2 numaralı şablonu gönder. Claude planı yazınca oku; gerekirse düzelt, sonra "Onaylıyorum, uygula" yaz. Uygulama aşaması için izin modunu **Auto** ya da **Accept edits** yapabilirsin.
3. Claude testleri yazar, `tools/ci_check.sh` ile doğrular ve PR açar.
4. GitHub uygulamasında PR'ı aç. CI ✅ olunca bot, önizleme bağlantısını yorum olarak ekler.
5. Bağlantıyı aç ve PR'daki "Nasıl test edilir" adımlarını telefonda dene. Ekranın altındaki derleme etiketi PR'ın son commit'iyle aynı olmalı. Eski sürümü görürsen sayfayı yenile ya da bağlantıyı gizli sekmede aç.
6. Sorun varsa **aynı oturuma** 3 numaralı şablonla yaz. Claude düzeltip aynı PR'a push eder; önizleme kendiliğinden güncellenir.
7. Her şey yolundaysa GitHub'da **Squash and merge** yap. Sonraki görev için **yeni oturum** aç; eski oturum kapanabilir.

**Kurallar**
- Aynı anda en fazla 2 oturum çalıştır ve bunlar farklı alanlarda olsun (ör. labirent ile savaş).
- Bir PR birleşmeden aynı dosyalara dokunan yeni bir görev başlatma.
- Kullanım limitin azaldıysa yeni görev başlatma; açık PR'ı bitir.

## C. Hazır prompt şablonları

Köşeli parantezli yerleri doldur.

**1) Ortam doğrulama (bir kez)**
```
Görev: Bulut ortamını doğrula, oyun kodu yazma.
1) Oturum başındaki Godot kurulum mesajını ve `tools/godot.sh --headless --version` çıktısını göster.
2) `tools/ci_check.sh` çalıştır ve sonucu özetle.
3) `gh api "repos/{owner}/{repo}/actions/runs?per_page=3"` ile CI'ı okuyabildiğini göster.
4) `python3 tools/web_screenshot.py` çalışıyor mu dene (gerekirse önce `tools/export_web.sh`). Çalışmıyorsa nedenini yaz.
Sonuçları docs/decisions/0004-ortam-dogrulama.md olarak yaz ve PR aç. Başarısız bir adım varsa çözüm öner.
```

**2) Standart görev (Plan modunda gönder)**
```
ROADMAP görevi: [M2-T1]
CLAUDE.md'deki iş akışını uygula. Önce plan ver: değişecek dosyalar, testler, riskler. Onayımı bekle.
Ek isteklerim: [yoksa sil]
```

**3) Telefondaki test sonucu**
```
Önizlemede test ettim ([telefon modeli], Chrome). Sorunlar:
1) [Ne yaptım] → [ne oldu] → [ne bekliyordum]. [Her zaman / bazen]
2) ...
Mümkünse önce sorunu yakalayan bir test yaz, sonra düzelt. Aynı PR'a push et.
```

**4) CI kırmızı**
```
PR'daki CI başarısız. Logları gh api ile oku ve düzelt. Testi kapatarak ya da beklenen değeri değiştirerek geçirme; GDD ile çelişki varsa bana sor.
```

**5) Karar verme**
```
docs/decisions/0003-gdd-yorumlari.md içindeki [K4] için kararım: [...]. Dosyayı güncelle ve PR aç.
```

**6) Sanat/ses dosyası ekleme**
```
assets_inbox/[klasör] içine [dosyalar] yükledim. Bunlar [ne için]. Uygun yere taşı, piksel sanatı içe aktarma ayarlarını yap, docs/ASSETS.md'yi güncelle ve yalnızca [hangi yer tutucu]'yu değiştir.
```

**7) Çakışma**
```
Bu PR main ile çakışıyor. main'e rebase et, çakışmaları çöz, ci_check'i çalıştır ve push et.
```

**8) ROADMAP senkronu (birkaç PR'da bir, tek başına)**
```
Birleşmiş PR'lara bakarak docs/ROADMAP.md'deki tamamlanan görevleri işaretle. Kalan görevleri gerekirse böl. Yalnızca docs/ değişsin, PR aç.
```

## D. Telefondan dosya yükleme

Chrome masaüstü modunda DELTABYSS → `assets_inbox` klasörü → **Add file → Upload files**. Alttaki seçenekte "Create a new branch" seçip PR oluştur. Sonra 6 numaralı şablonu kullan.

Ekran görüntüsünü de aynı yoldan `docs/bugs/` klasörüne yükleyebilirsin. Oturumda dosya yolunu yazman yeterli.

## E. Sorun giderme

| Belirti | Ne yapmalı |
|---|---|
| Oturumda "Godot kurulamadı" uyarısı | GitHub → Actions → **Mirror Godot** → Run workflow; bitince oturuma "tekrar dene" yaz. |
| Önizleme bağlantısı 404 | Web iş akışı bitmemiş olabilir (Actions sekmesine bak) ya da Pages kurulmamıştır (A-2). |
| Telefonda eski sürüm görünüyor | Sayfayı yenile, bağlantıyı gizli sekmede aç ya da 10 dakika bekle. |
| Ses yok | Tarayıcılar sesi ilk dokunuştan sonra açar; başlık ekranında bir kez dokun. |
| PR "conflict" diyor | 7 numaralı şablon. |
