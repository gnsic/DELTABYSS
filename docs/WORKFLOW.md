# Telefondan çalışma rehberi

Bu rehber, DELTABYSS'i yalnızca Android telefonundan Claude Code ile geliştirmek içindir.

**Bağlantılar**
- Oyunun ana sürümü (`main`): https://gnsic.github.io/DELTABYSS/
- PR önizlemesi: https://gnsic.github.io/DELTABYSS/pr-preview/pr-N/ (bağlantıyı PR'daki bot yorumu verir; PR kapanınca silinir)

## A. Tek seferlik kurulum

"Masaüstü modu" dediğim yerlerde Chrome'da github.com'u açıp ⋮ menüsünden **Masaüstü sitesi** seçeneğini işaretle.

1. ✅ **Kurulum PR'ını birleştir** (PR #1, yapıldı).
2. ✅ **GitHub Pages'i aç** (yapıldı; ana bağlantı çalışıyor). Gerekirse ayar şurada: Settings → Pages → Source: **Deploy from a branch**, Branch: **gh-pages**, klasör **/(root)**.
3. ✅ **Godot aynası** (kendiliğinden yapıldı). Bu deponun "Releases" bölümündeki `godot-4.7.2-stable`, oyunun bir sürümü değildir; Claude Code'un Godot'u indirebilmesi için tutulan kopyadır. Silme.
4. **Claude Code ortamını kontrol et.** Chrome'da claude.ai/code aç → ortam (environment) seçicisi. Ağ erişimi **Limited** (varsayılan) olsun ve "package managers" seçeneği açık kalsın. Ortama secret ya da şifre yazma.
5. **(Önerilir) `main` dalını koru** (masaüstü modu). Settings → Rules → Rulesets → New branch ruleset. Hedef: `main`. Kurallar: "Require a pull request before merging", "Require status checks to pass" (kontrol adı: `test`), "Block force pushes".
6. **İlk Claude Code oturumu: ortam doğrulama.** Aşağıdaki 1 numaralı şablonu gönder.

## B. Her görev için döngü

1. Claude uygulaması → **Code** → DELTABYSS deposu → yeni oturum.
2. İzin modunu **Plan** yap ve 2 numaralı şablonu gönder. Claude planı yazınca oku; gerekirse düzelt, sonra "Onaylıyorum, uygula" yaz. Uygulama aşaması için izin modunu **Auto** ya da **Accept edits** yapabilirsin.
3. Claude testleri yazar, `tools/ci_check.sh` ile doğrular ve PR açar.
4. GitHub uygulamasında PR'ı aç. Birkaç dakika içinde iki şey olur: **CI** kontrolü ✅ ya da ❌ gösterir, **Web** iş akışı bitince de bot, önizleme bağlantısını yorum olarak ekler.
5. Bağlantıyı aç ve PR'daki "Nasıl test edilir" adımlarını telefonda dene. Ekranın altındaki derleme etiketi PR'ın son commit'iyle aynı olmalı. Eski sürümü görürsen sayfayı yenile ya da bağlantıyı gizli sekmede aç.
6. Sorun varsa **aynı oturuma** 3 numaralı şablonla yaz. Claude düzeltip aynı PR'a push eder; önizleme kendiliğinden güncellenir.
7. Her şey yolundaysa GitHub'da **Squash and merge** yap. Sonraki görev için **yeni oturum** aç; eski oturum kapanabilir.

**Kurallar**
- Aynı anda en fazla 2 oturum çalıştır ve bunlar farklı alanlarda olsun (ör. labirent ile savaş).
- Bir PR birleşmeden aynı dosyalara dokunan yeni bir görev başlatma.
- Kullanım limitin azaldıysa yeni görev başlatma; açık PR'ı bitir.
- Oyunun tasarım belgesinin geçerli kopyası repodaki `docs/GDD.md` dosyasıdır. Tasarımı değiştirmek istersen 9 numaralı şablonu kullan.

## C. Hazır prompt şablonları

Köşeli parantezli yerleri doldur.

**1) Ortam doğrulama (bir kez)**
```
Görev: Bulut ortamını doğrula, oyun kodu yazma.
1) Oturum başındaki Godot kurulum mesajını ve `tools/godot.sh --headless --version` çıktısını göster.
2) `tools/ci_check.sh` çalıştır ve sonucu özetle.
3) `gh api "repos/{owner}/{repo}/actions/runs?per_page=3"` ile CI'ı okuyabildiğini göster.
4) `tools/export_web.sh` ve `python3 tools/web_screenshot.py` çalışıyor mu dene. Çalışmıyorsa nedenini yaz.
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
İstersen oturuma "Bu PR'ı izle, CI hatalarını düzelt" de yazabilirsin. Claude o zaman CI sonuçlarını kendisi takip eder (Auto-fix; Claude GitHub uygulamasının depoya kurulu olmasını gerektirir).

**5) Karar verme**
```
docs/decisions/0003-gdd-yorumlari.md içindeki [K4] için kararım: [...]. Dosyayı güncelle ve PR aç.
```

**6) Sanat/ses dosyası ekleme** (önce D bölümündeki gibi dosyaları yükle)
```
PR #[N]'de ([dal adı] dalında) assets_inbox/[klasör] içine [dosyalar] yükledim. Bunlar [ne için].
O dalda çalış: dosyaları uygun yere taşı, piksel sanatı içe aktarma ayarlarını yap, docs/ASSETS.md'yi güncelle ve yalnızca [hangi yer tutucu]'yu değiştir. Aynı PR'a push et.
```

**7) Çakışma**
```
Bu PR main ile çakışıyor. main'e rebase et, çakışmaları çöz, ci_check'i çalıştır ve push et.
```

**8) ROADMAP senkronu (birkaç PR'da bir, tek başına)**
```
Birleşmiş PR'lara bakarak docs/ROADMAP.md'deki tamamlanan görevleri işaretle. Kalan görevleri gerekirse böl. Yalnızca docs/ değişsin, PR aç.
```

**9) Tasarım (GDD) değişikliği**
```
GDD değişikliği: §[bölüm] şöyle olsun: [...].
docs/GDD.md'yi güncelle; bu değişiklikten etkilenen Balance değerlerini, testleri ve docs/decisions/ kayıtlarını da güncelle. Etkilenen ROADMAP görevlerini PR açıklamasında listele.
```

## D. Telefondan dosya yükleme

**Sanat ve ses dosyaları:** Chrome masaüstü modunda DELTABYSS → `assets_inbox` klasörü → **Add file → Upload files**. Dosyaları seç; alttaki seçenekte **"Create a new branch for this commit and start a pull request"** işaretli olsun ve **Propose changes** de. Açılan PR'ın numarasını ve dal adını not al, ardından 6 numaralı şablonu kullan. Dosyalar `main`'e değil o dala gider; Claude da o dalda çalışır.

**Hata ekran görüntüsü:**
- Önce görüntüyü doğrudan oturuma eklemeyi dene (ataç simgesi). Bu yol bulut oturumlarında resmî olarak belgelenmemiş; çalışırsa en kolayı bu.
- Çalışmazsa: masaüstü modunda depoda üstteki dal seçicisinden test ettiğin PR'ın dalını seç → `docs/bugs` klasörü → **Add file → Upload files** → **"Commit directly to the [dal] branch"**. Sonra oturuma dosya yolunu yaz, örneğin "docs/bugs/savas-kutusu.png dosyasını PR dalına yükledim".

## E. Sorun giderme

| Belirti | Ne yapmalı |
|---|---|
| Oturumda "Godot kurulamadı" uyarısı | Oturuma "tools/setup_godot.sh çalıştır, hatayı göster" yaz. Claude, ayna eksikse Actions → **Mirror Godot** → Run workflow adımını isteyecektir. |
| Önizleme bağlantısı 404 | Web iş akışı daha bitmemiş olabilir (Actions sekmesine bak); bitince 1–2 dakika daha bekle. |
| Telefonda eski sürüm görünüyor | Sayfayı yenile, bağlantıyı gizli sekmede aç ya da 10 dakika bekle. |
| Ses yok | Tarayıcılar sesi ilk dokunuştan sonra açar; başlık ekranında bir kez dokun. |
| PR "conflict" diyor | 7 numaralı şablon. |
| CI kırmızı ama sebebini anlamadın | 4 numaralı şablon. |
