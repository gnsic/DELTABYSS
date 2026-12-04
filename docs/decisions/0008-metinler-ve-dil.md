# 0008 — Oyun metinleri ve dil

- **Durum:** Kabul edildi. Dil kararı (K6) kullanıcı kararıdır.
- **Tarih:** 2026-12-04
- **İlgili:** GDD §3.2, §7.7; kararlar K6 (0003), 0007; görev M1-T4

## Bağlam
M1-T4, arayüzdeki bütün metinlerin tek bir CSV çeviri dosyasından gelmesini istiyordu. Dil seçimi K6 kararına bırakılmıştı. M1-T3'e kadar metinler dört ekranın kodunda Türkçe olarak yazılıydı: başlık, zindan, Game Over ve girdi testi.

## Karar

### Dil (K6, kullanıcı kararı)
- Oyun yalnızca **İngilizcedir**. "Attack", "Items", "Shop" düğmeleri, GDD §7.7'deki İngilizce eşya adları ve "GAME OVER" da İngilizcedir. GDD §7.7'deki Türkçe karşılıklar kullanılmaz.
- Belgeler, PR'lar ve kullanıcıyla yazışma Türkçe kalır (CLAUDE.md §1).
- Dil seçme düğmesi yoktur. Telefon Türkçe olsa da oyun İngilizce açılır. Yüklü tek çeviri İngilizce olduğu için Godot her dilde ona düşer (`fallback = en`). Bu durumda Godot yazıları da İngilizce kurallarıyla biçimlendirir; örneğin Türkçe bir cihazda büyük harfe çevirmede "i", "İ" olmaz. Bu yüzden oyunun dili kodda ayrıca sabitlenmez. Bunu `test_screen_flow.gd` denetler. Test bir gün kırılırsa (ör. bir Godot yükseltmesinden sonra), `main.gd`'nin `_ready()` işlevinde `TranslationServer.set_locale("en")` çağrılarak dil sabitlenir.

### Metin dosyası
- Bütün metinler `text/texts.csv` dosyasındadır. İlk satır `keys,en`'dir. Sonraki her satırda bir anahtar ve tırnak içinde İngilizce metin vardır.
- Anahtarlar büyük harflidir, sözcükler alt çizgiyle ayrılır ve ekranın adıyla başlar: `TITLE_PROMPT`, `DUNGEON_RUN_INFO`. Birden çok ekranda geçen metinler `COMMON_` ile başlar. Satırlar ekranlara göre gruplanır; gruplar arasında boş satır bırakılır.
- Godot dosyayı `text/texts.en.translation` olarak içe aktarır. `project.godot` bu dosyayı `internationalization/locale/translations` altında listeler. İçe aktarma ayarları Godot'un varsayılanlarıdır (`text/texts.csv.import`); metindeki `\n` satır sonu olur.
- `text/texts.en.translation` **commit edilir.** Ölçüm: Bu dosya yokken temiz bir checkout'taki ilk içe aktarma "Cannot open file 'res://text/texts.en.translation'" hatasını yazar, çünkü Godot çeviriyi içe aktarmadan önce yüklemeye çalışır. Bu da `ci_check`'in içe aktarma adımını kırar. Dosya varsa hata çıkmaz. Aynı CSV her seferinde birebir aynı dosyayı üretir. `ci_check`'in depo düzeni adımı, commit edilmemiş `.translation` dosyalarını da bulur.

### Kodda kullanım
- Ekranda görünen her yazı kodda anahtarla alınır: `tr("TITLE_PROMPT")`. Değişen kısımlar metinde adlı yer tutucudur ve `format()` ile doldurulur: `tr("DUNGEON_RUN_INFO").format({"floor": 1, ...})`. Adlı yer tutucu sayesinde metindeki sıra koddaki sıraya bağlı kalmaz.
- Çevrilmeyen iki şey var:
  - Pedin üzerindeki Z/X/C harfleri. Bunlar tuş adıdır (GDD §3.2) ve ped bunları kendisi çizer.
  - Girdi testi ekranındaki eylem adları (`move_forward` vb.). Bunlar kod adıdır; etiketleri `auto_translate_mode = DISABLED` ile işaretlenir.

### Testler (`tests/unit/test_texts.gd`)
- Dosya oyunun tek çevirisidir. Her satırda bir anahtar ve bir metin vardır; anahtarlar tekildir.
- Oyunun gösterdiği her metin dosyadakiyle aynıdır, yani içe aktarma günceldir.
- Koddaki (`scenes/`, `scripts/`) her anahtar dosyada vardır ve dosyadaki her anahtar kodda kullanılır. Anahtar, tırnak içindeki büyük harfli bir sözcük olarak aranır (`"TITLE_PROMPT"`). Bu yüzden anahtar olmayan dizgiler bu biçimde yazılmaz.
- Kodda yazı kalmamıştır. Test, her metni `[[ ]]` içine alan geçici bir dil kurar ve `Main.SCENES`'teki her ekranı tek başına açar. Her etiket ve düğme ya boştur, ya çevrilmemesi işaretlidir, ya da `[[` ile başlayıp `]]` ile biter. Hiçbir metinde doldurulmamış `{değer}` kalmaz. Yeni bir ekran `Main.SCENES`'e eklenince bu denetim onu da kapsar; bunun için ekran tek başına açılabilmelidir.
- `test_screen_flow.gd` bütün ekran akışını Türkçe bir telefondaymış gibi çalıştırır ve İngilizce metin bekler. Büyük harfe çevirmede "i"nin "I" olduğunu da denetler. Bu denetimin boşuna olmadığı denendi: Teste geçici olarak bir Türkçe çeviri eklenince "İ" çıktı ve test kırıldı.

## Sonuçlar
- Yeni bir metin için `text/texts.csv`'de ekranın grubuna bir satır eklenir, kodda `tr()` kullanılır ve `tools/ci_check.sh` çalıştırılır. İçe aktarma yeni `.translation` dosyasını üretir; bu dosya da commit edilir.
- `text/texts.csv` bundan sonra birçok görevin dokunduğu ortak bir dosyadır. Gruplar paralel PR'larda çakışmayı azaltır. Çakışma olursa CLAUDE.md §6 uygulanır.
- Godot her `.csv` dosyasını çeviri olarak içe aktarır. Bu yüzden veri tabloları (ör. canavar ya da eşya listeleri) `.csv` olarak yazılmaz; `.json` ya da `.tres` kullanılır.
- M8-T1'de eşya adları yalnızca İngilizce olur (GDD §7.7'deki İngilizce adlar, en fazla 15 karakter). ROADMAP'teki "Türkçe karşılıklar" ifadesi ROADMAP senkronunda kaldırılmalı.
- İleride Türkçe eklenirse: CSV'ye bir `tr` sütunu eklenir ve üretilen `texts.tr.translation` `project.godot`'a yazılır. Başlığa bir dil seçimi gelir ve seçim `user://` altında saklanır. O zaman GDD §7.7'deki Türkçe adlar kullanılabilir.
- Web önizlemesinin derleme etiketi de İngilizcedir: "PR #N preview" (`.github/workflows/web.yml`).
