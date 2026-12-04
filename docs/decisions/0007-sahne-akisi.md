# 0007 — Sahne akışı: başlık, zindan, Game Over

- **Durum:** Kabul edildi. "Varsayılanlar" bölümündeki maddeler değiştirilebilir.
- **Tarih:** 2026-12-04
- **İlgili:** GDD §3.1, §5.5, §7.1; kararlar 0001, 0005, 0006; görev M1-T3

## Bağlam
M1-T3 şu akışı istiyordu: Başlık ("Başlamak için dokun"; ses kilidi burada açılır) → Zindan (yer tutucu) → Game Over → Başlık. Karar 0006, koşu durumunu (`RunState`) ekranlar arasında taşıyacak bir yer istiyordu. Karar 0005'e göre M1-T3'e kadar ana sahne girdi test ekranıydı. GDD, başlık ekranını ve ekranlar arası geçişleri ayrıntılı olarak tanımlamıyor.

## Karar

### Yapı
- Ana sahne `scenes/main/main.tscn`'dir. Ekranları kendi içinde teker teker gösterir: eskisini kaldırır, yenisini ekler. `SceneTree.change_scene_*` kullanılmaz, çünkü testlerde bu çağrı GUT'un kendi sahnesini değiştirir. Ekranlar Main'in alt düğümü olduğu için bütün akış testlerde baştan sona denenebilir.
- Geçiş kuralları saf mantık sınıfı `GameFlow`'dadır (`scripts/flow/game_flow.gd`): `TITLE → DUNGEON → GAME_OVER → TITLE`, geliştirme için ayrıca `TITLE ⇄ INPUT_TEST`. İstekler (`start_run`, `game_over`, `return_to_title`, `open_input_test`) `bool` döndürür. O anki ekrana uymayan bir istek `false` döner ve hiçbir şeyi değiştirmez.
- `RunState`, `GameFlow`'un içinde yaşar ve oturum boyunca hep aynı nesnedir. Yeni bir autoload eklenmedi. Başlıktan başlayan her koşu `reset()` ile başlar; Game Over da koşuyu sıfırlar (GDD §5.5, karar 0006). Zindan ekranı koşuyu Main'den alır (`run` alanı); kendi kopyasını tutmaz.
- Ekranlar yalnızca sinyal gönderir: `continued`, `input_test_requested`, `game_over_requested`, `back_requested`. Main isteği `GameFlow`'a sorar; kabul edilirse ekran kare sonunda değişir (`call_deferred`). Böylece bir ekran kendi sinyali sırasında silinmez. Arada gelen ikinci istek (ör. çift dokunuş) `GameFlow` tarafından reddedilir.

### Ekranlar
- Ortak taban sınıf `GameScreen`'dir (`scenes/ui/game_screen.gd`).
  - Düğmeler klavye odağı almaz (karar 0005), en az 40×40 px'tir ve pedin alanına (x ≥ 433, y ≥ 325) girmez. `add_button` bunu `assert` ile denetler.
  - "Dokun ya da Onay ile devam et" (`continue_after`): İstem kısa bir beklemeden sonra yanıp sönerek belirir. O andan sonra ped ve düğmeler dışında bir yere dokunmak (parmak kalkınca) ya da Onay eylemi (Z, Enter, pedde Z) `continued` sinyalini bir kez gönderir. İstemden önce gelen girdi sayılmaz. Geri ve Menü gibi öteki eylemler bir şey yapmaz.
  - Dokunuş, ekrana Godot'un ilk parmak için ürettiği fare kopyasıyla ulaşır. Ped ve düğmeler kendi dokunuşlarını tutar, ekrana geçirmez.
- **Başlık:** "DELTABYSS", "Başlamak için dokun" ve "Klavyede: Z ya da Enter". Sol altta derleme etiketi (karar 0001) ve "Resmî değildir · Toby Fox ile bağlantısı yoktur" satırı yer alır. Sağ üstte "Girdi testi" düğmesi bulunur.
- **Zindan (yer tutucu):** Koşu bilgisi ("Kat 1 · LV 1 · HP 100/100 · Altın 0") ve iki test düğmesi: "Bir kat in (test)" (son DEMO katı olan 11. katta kapanır) ve "Game Over (test)".
- **Game Over:** "GAME OVER", "Seviye, altın ve eşyalar korunmaz; oyun 1. kattan yeniden başlar." ve "Başlığa dönmek için dokun".
- **Girdi testi** (karar 0005): Sol altta "Başlığa dön" düğmesi eklendi.

### Ses kilidi
- Tarayıcılar, özellikle telefonda, sayfaya ilk dokunuştan önce ses çalmaz. Ses bağlamı (AudioContext) askıda (`suspended`) başlar.
- Godot 4.7.2'nin web derlemesi bu kilidi kendisi açar. `platform/web/display_server_web.cpp` içinde tuş, fare düğmesi ve dokunma (başlangıç ve bitiş; kaydırma değil) geri çağrıları `OS_Web::resume_audio()` çağırır. Bu çağrı, ses bağlamı askıdaysa onu başlatır (`audio_driver_web.cpp`, `AudioDriverWeb::resume`). Ses bağlamı motor açılırken kurulur.
- GDScript'ten ses bağlamının durumunu soran bir yol yok. Oyun bu yüzden ayrıca bir şey yapmaz: Başlıktaki dokunuş, oyuncunun sayfaya ilk dokunuşudur ve kilidi açar. Başlık geçilmeden hiçbir ses çalınmaz; sesler M11-T1'de gelir.
- Ölçüm: Headless Chrome sesi hiç kilitlemiyor; `--autoplay-policy` ayarı da bunu değiştirmiyor. `tools/web_screenshot.py --audio`, telefondaki kuralı sayfanın içinde taklit eder ve ses bağlamının durumunu girdiden önce ve sonra yazar. Sonuç: Girdi yokken ses askıda kaldı. Başlığa dokunmak, Z tuşu ve pedde Z sesi açtı (`suspended → running`).

### Varsayılanlar (GDD'de yok; değiştirilebilir)
1. Başlığı geçmek için ped dışında herhangi bir yere dokunmak ya da Onay yeterlidir. Pedin oklarına dokunmak bir şey yapmaz.
2. İstem başlıkta 0,5 sn, Game Over'da 1 sn sonra belirir. Böylece önceki ekran için yapılan hızlı bir dokunuş (ör. çift dokunuş ya da savaşta Z) bir sonraki ekranı atlatmaz.
3. Game Over doğrudan yeni koşu başlatmaz, başlığa döner (ROADMAP M1-T3). Yeni koşu başlıktan başlar ve 1. kattadır (GDD §5.5).
4. Geçişler anlıktır; kararma efekti yok. İstenirse cila aşamasında (M11) eklenir.
5. "Girdi testi" düğmesi geliştirme boyunca başlıkta kalır, DEMO yayınından önce gizlenir. Zindandaki test düğmeleri, gerçekleri gelince kalkar: kat inme M4-T3'te, Game Over M7-T3'te.

## Sonuçlar
- Yeni bir ekran (ör. M11-T5'teki "Lisanslar") için `GameFlow.Screen`'e bir değer ve bir geçiş yöntemi, Main'in `SCENES` tablosuna da bir satır eklenir. `test_game_flow.gd`'deki geçiş tablosu (`MOVES`) aynı şekilde genişletilir.
- M3 ve M4, zindan ekranının içini doldurur; `run` alanını ve `game_over_requested` sinyalini korur. M7-T3 bu sinyali `run.is_dead()` olunca gönderir.
- M1-T4, bu ekranlardaki metinleri İngilizceye çevirip `text/texts.csv` dosyasına taşıdı (karar 0008). Yukarıdaki Türkçe metinlerin oyundaki karşılıkları o dosyadadır.
- Ses çalan kod (M11-T1) yalnızca başlık geçildikten sonra çalışmalıdır. Kilit açılmadan çalınan ses telefonda duyulmaz.
- Testler istem beklemelerini kısaltmak için `Engine.time_scale = 4` kullanır (`test_screen_flow.gd`) ve bitince 1'e döndürür.
