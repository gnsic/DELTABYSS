# DELTABYSS — Yol Haritası (DEMO: 11 kat)

Hedef: GDD §10'daki 11 katlık DEMO. Her görev **bir Claude Code oturumu = bir PR** olacak büyüklüktedir. Kabaca 300–400 satırdan az değişiklik içerir ve sonunda test edilebilir bir çıktı verir.

- Görev kimliği PR başlığında geçer: `[M2-T1] ...`
- Bu dosyayı yalnızca "ROADMAP senkronu" oturumu günceller. Görev PR'ları dosyaya dokunmaz.
- 📱 satırı, görev bitince telefonda neyi denemen gerektiğini söyler.
- ⏸ işareti, görevin başlamadan önce senden bir karar beklediği anlamına gelir (bkz. `docs/decisions/0003-gdd-yorumlari.md`).

## M0 — Altyapı ✅

- [x] **M0-T1** Godot 4.7.2 iskeleti (640×480, Compatibility), GUT 9.7.1, `tools/ci_check.sh`, SessionStart hook'u, CI, web derlemesi, PR önizlemeleri, Godot aynası, belgeler.
- [x] **M0-T2** Denge modülü `Balance` (GDD §9). GDD tablolarındaki bütün değerler birebir tutuyor (23 test, 297 doğrulama).
- 📱 Ana bağlantıda "DELTABYSS / Altyapı testi" ekranı ve alt satırda derleme etiketi görünür.

## M1 — Temel kabuk ve kontroller

- [ ] **M1-T1** Girdi eylemleri ve ekran kontrol pedi (GDD §3). Eylemler: `move_forward/back`, `turn_left/right`, `confirm` (Z, Enter), `cancel` (X, Shift), `menu` (C, Ctrl). Ek tuşlar: karar K15. Sağ alt köşede ok + Z/X/C pedi; dokunma, fare ve klavye aynı eylemleri tetikler, basılı tutma çalışır (savaşta gerekecek). Bir test ekranı her eylemi ekranda gösterir.
  - 📱 Pedin her düğmesine dokununca ekranda eylem adı yanar; iki düğmeye aynı anda basılabilir.
- [ ] **M1-T2** ⏸ Koşu durumu (`RunState`, saf mantık): kat, LV, HP, maks. HP, ATK/DEF (ekipman dahil), altın, EXP, envanter. Seviye atlama GDD §9.2'ye göre yapılır; EXP'nin nasıl harcandığı karar K1'e bağlı. Game Over'da her şey sıfırlanır. Kapsamlı GUT testleri.
- [ ] **M1-T3** Sahne akışı iskeleti: Başlık ("Başlamak için dokun"; ses kilidi burada açılır) → Zindan (yer tutucu) → Game Over → Başlık. Başlıkta derleme etiketi ve "resmî değildir" satırı kalır.
  - 📱 Dokun ile başla, test düğmesiyle Game Over ekranına git, sonra başa dön.
- [ ] **M1-T4** ⏸ Metin altyapısı: tüm arayüz metinleri tek yerden (CSV çeviri dosyası) gelir. Dil kararına göre İngilizce ve/veya Türkçe.

## M2 — Labirent mantığı

- [ ] **M2-T1** Mükemmel labirent üretici (GDD §4.2, §9.10): tohum alır; boyutlar `Balance.maze_rules`'tan gelir; başlangıç bir köşededir; iniş deliği başlangıca en uzak karede (BFS); sandıklar çıkmaz sokaklarda. Testler: bağlılık, döngü yok (kenar sayısı = kare sayısı − 1), deliğin en uzak karede olması, sandık sayısı, aynı tohumla aynı labirent.
- [ ] **M2-T2** Hata ayıklama haritası: labirenti 2D olarak çizen bir ekran ("yeni tohum" düğmesiyle).
  - 📱 Düğmeye her basışta yeni bir labirent; delik ve sandıklar işaretli.

## M3 — Birinci şahıs keşif görünümü

- [ ] **M3-T1** 3D ızgara görünümü: duvar, zemin ve tavan; kodla üretilen piksel dokular (nearest filtre); "zifirî karanlık" atmosferi (sis veya sınırlı ışık). 640×480 piksel görünümü.
- [ ] **M3-T2** Hareket (GDD §4.1): ↑ bir kare ileri, ↓ bir kare geri, ←/→ yerinde 90° dönüş, kısa tween. Duvara yürüyememe. Adım yalnızca kare değişince sayılır. Mantık testli.
  - 📱 Pedle labirentte gez; duvara çarpınca ilerlemediğini gör.
- [ ] **M3-T3** Sandık ve delik görselleri (yer tutucu), görsel stil grupları (GDD §8.2: her 10 katta bir palet; DEMO'da 1. ve 2. grup).

## M4 — Kat döngüsü

- [ ] **M4-T1** Adım sayacı ve karşılaşma (GDD §4.4): her katın başında ve her savaştan sonra aralıktan rastgele değer, adım başına −1, sıfırda savaş. Dükkân ve boss katlarında karşılaşma yok. Testli. Savaş şimdilik yer tutucu ("Savaş! → Kazan").
- [ ] **M4-T2** ⏸ Sandık açma ve ganimet (GDD §4.3, §9.7, §9.8). Etkileşim biçimi açık karara bağlı.
- [ ] **M4-T3** ⏸ Delikten inme ve kat geçişi. Kat türüne göre yönlendirme (standart / dükkân / boss); DEMO 11. katta biter. Üst köşede kat göstergesi.
  - 📱 1. kattan 4. kata in; 5. katta "dükkân katı (yer tutucu)" yazısını gör.

## M5 — Savaş: oyuncu turu

- [ ] **M5-T1** Savaş durum makinesi ve ekran düzeni (GDD §5.1, §5.2): canavar alanı, HP çubukları, yalnızca **"Attack" ve "Items"** düğmeleri (tıklama, dokunma, ok + Z ile seçim).
- [ ] **M5-T2** Saldırı barı (GDD §5.3, §9.3): 400 px bar, rastgele mavi bölge, ileri-geri giden çubuk, Z ile durdurma, sol uca dönerse ıska. Hasar `Balance.hit_multiplier` ve `damage_dealt` ile hesaplanır. Hasar sayısı ekranda görünür.
  - 📱 Bölgenin içinde durdurunca tam hasar, uzakta durdurunca daha az, hiç durdurmayınca "MISS".
- [ ] **M5-T3** Items menüsü (GDD §5.2): yalnızca yiyecekler, kullanmak turu harcar, X turu harcamadan kapatır.

## M6 — Savaş: düşman turu

- [ ] **M6-T1** Savaş kutusu ve kalp (GDD §5.4): pedle veya oklarla dört yönde hareket (iki tuşla çapraz), yaklaşık 8 sn'lik tur, isabet sonrası 1 sn dokunulmazlık (yanıp sönme), `Balance.damage_taken`.
- [ ] **M6-T2** Mermi deseni kütüphanesi: veriyle tanımlanan 4–6 desen (yağmur, yandan tarama, nişanlı atış, halka...) ve yoğunluk parametresi. İsteğe bağlı: rastgele kaçan bir botla "tur başına isabet" ölçen bir test (hedef ~1 isabet, GDD §9.4).
  - 📱 Her desen için bir test düğmesi; 8 sn boyunca kaç.
- [ ] **M6-T3** ⏸ Canavar tanımları (Resource): ad, desenler, yer tutucu görünüm. Kademe seçimi %30/%50/%20, değerler `Balance`'tan. DEMO için 4–5 canavar.

## M7 — Savaş sonu ve gelişim

- [ ] **M7-T1** Bağışla/Öldür seçimi (GDD §6) ve ödüller (§9.6). EXP ile seviye atlama ve bildirimi.
- [ ] **M7-T2** Bağışlama: 3 aşamalı, Z ile ilerleyen sıra (GDD §6.1). Öldürme: tek çizim, Z ile biter (§6.2). Canavar başına içerik **yer tutucu**: aşama adı ve basit şekil animasyonu. Gerçek çizimler M12'de, kullanıcının dosyalarıyla gelir.
- [ ] **M7-T3** Game Over (GDD §5.5): HP 0 olunca Game Over ekranı, ardından 1. kattan yeni koşu (yeni labirentler, her şey sıfır).
  - 📱 Tam bir savaş: saldır, kaç, kazan, bağışla/öldür, ödül ekranı.

## M8 — Envanter ve ekipman

- [ ] **M8-T1** Eşya verisi (GDD §7.7): kılıç ve zırh adları (en fazla 15 karakter), yiyecekler, Türkçe karşılıklar.
- [ ] **M8-T2** Menü (C, yalnızca savaş dışında): ekipman kuşan/değiştir, yiyecek ye. Envanter sınırsız; liste kaydırılabilir.
  - 📱 Sandıktan çıkan kılıcı kuşan, ATK'nin arttığını gör.

## M9 — Dükkân katları

- [ ] **M9-T1** Sabit dükkân düzeni (GDD §8.3): 9 karelik koridor, ortada 3×3 alan, solda Tem Shop. Dükkâna dönük durunca "Shop" düğmesi çıkar. Koridorun sonunda delik.
- [ ] **M9-T2** Tem Shop arayüzü (GDD §8.4, §9.9): bir kılıç, bir zırh, üç boy yiyecek; fiyatlar `Balance`'tan; altın yetmezse uyarı.
  - 📱 5. katta altınla yiyecek al.

## M10 — Hikâye, boss ve DEMO sonu

- [ ] **M10-T1** Giriş sahnesi (GDD §2.1): metin ve yer tutucu görsellerle, Z ile ilerler.
- [ ] **M10-T2** 11. kat sahnesi ve Susie savaşı (GDD §8.5, §9.5): HP 175, M 12, Güçlü bar çarpanları, %10 daha yoğun desenler, can yenilenmez, bağışla/öldür yok.
- [ ] **M10-T3** Ara sahne ve DEMO teşekkür mesajı (GDD §10). Ardından başlık ekranı.
  - 📱 DEMO'yu baştan sona oyna.

## M11 — Cila

- [ ] **M11-T1** Ses altyapısı: efekt ve müzik yuvaları, yer tutucu bip sesleri, ses seviyesi.
- [ ] **M11-T2** Telefonda performans ve dokunmatik ince ayar (kullanıcı geri bildirimiyle).
- [ ] **M11-T3** ⏸ İsteğe bağlı: koşunun kat başında otomatik kaydı (sekme kapanınca kaybolmasın).
- [ ] **M11-T4** İsteğe bağlı: CI'da Android debug APK'sı, GitHub Releases'a yüklenir.
- [ ] **M11-T5** "Lisanslar ve emeği geçenler" ekranı (DEMO yayınından önce **zorunlu**): Godot'un MIT lisansı ve üçüncü taraf bildirimleri (`Engine.get_license_text()`, `Engine.get_copyright_info()`), "resmî değildir" metni, `docs/ASSETS.md` listesindeki kaynaklar. Başlık ekranından açılır.
  - 📱 Başlıkta "Lisanslar"a dokun; metin kaydırılarak okunabilsin.

## M12 — Sanat ve ses entegrasyonu (dosyaların geldikçe)

- [ ] **M12-Tn** `assets_inbox/` klasörüne yüklenen her paket için ayrı bir görev açılır: yerleştirme, içe aktarma ayarları, `docs/ASSETS.md`, yer tutucuyu değiştirme.

## Bekleyen kararlar

`docs/decisions/0003-gdd-yorumlari.md` dosyasında "Kullanıcı onayı bekliyor" olarak işaretli maddeler. Onaylamak ya da değiştirmek için bir oturuma yazman yeterli, örneğin: "0003'teki K4 kararını şöyle değiştir: ...".
