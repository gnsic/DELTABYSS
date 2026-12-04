# 0010 — Labirent haritası (hata ayıklama ekranı)

- **Durum:** Kabul edildi. "Varsayılanlar" bölümündeki maddeler değiştirilebilir.
- **Tarih:** 2026-12-04
- **İlgili:** GDD §4.2, §8.1, §9.10; kararlar 0007, 0008, 0009; görev M2-T2

## Bağlam
M2-T2, M2-T1'in ürettiği labirenti 2D olarak çizen bir hata ayıklama ekranı istiyordu. "Yeni tohum" düğmesine her basışta yeni bir labirent çıkmalı, delik ve sandıklar işaretli olmalıydı. GDD'de böyle bir ekran yok. Şu noktalar açıktı: ekranın nereden açılacağı, hangi katların gösterileceği, tohumun nasıl seçileceği ve ekranda başka neler olacağı.

## Karar

### Nereden açılır
- Başlıktaki "Maze map" düğmesiyle açılır; düğme "Input test"in altındadır. Girdi testi gibi bir hata ayıklama ekranıdır. `GameFlow` içindeki geçişler: `TITLE → MAZE_MAP` (`open_maze_map`) ve `MAZE_MAP → TITLE` (`return_to_title`). Ekran koşuya dokunmaz.
- "Back to title" düğmesi ya da Geri (X) başlığa döner.

### Ne gösterir
- Solda labirent yukarıdan görünür: duvarlar, başlangıç (yeşil daire), delik (siyah içli kırmızı halka) ve sandıklar (sarı kare). Şekiller yer tutucudur.
- Sağda kat ve boyut ("Floor 1 · 10×10"), tohum, deliğe kaç adım olduğu, çıkmaz sokak ve sandık sayısı, bir de işaretlerin açıklaması yer alır.
- "Path" düğmesi, başlangıçtan deliğe giden tek yolu mavi bir çizgiyle gösterir ya da gizler. Bunun için `Maze` sınıfına `path_between(from, to)` okuma yöntemi eklendi. Bu yöntem üretimi değiştirmez.
- "Change floor", GDD §9.10'daki her banttan bir standart katı sırayla gösterir: 1, 12, 23, 34, 46, 56 ve sonra yine 1. Beşinci bant 45'ten başlar, ama 45 bir dükkân katıdır (GDD §8.1); bu yüzden o bantta 46 gösterilir. Kat değişince tohum aynı kalır. DEMO'da yalnızca ilk bant (10×10) kullanılır.

### Tohum
- Ekrandaki labirent `Maze.generate(kat, rng)` ile üretilir; `rng` o tohumla yeni kurulan bir `RandomNumberGenerator`'dır. Bu, testlerdeki `_generate(kat, tohum)` ile aynıdır. Ekranda görülen kat ve tohum bir testte birebir yeniden üretilebilir.
- "New seed" ya da Onay (Z), 0–999 999 arasından yeni bir tohum seçer. Seçim, o an gösterilen tohum dışındaki 999 999 tohum arasından eşit olasılıkla yapılır. Bu yüzden yeni tohum hiçbir zaman bir öncekiyle aynı olmaz (`MazeMapLogic.seed_after`).
- Tohumu seçen RNG ekran açılırken rastgele tohumlanır; her açılışta başka labirentler görülür. Testler, ekranın `seeds` alanına sabit tohumlu bir RNG verir.

### Yerleşim (640×480)
- Harita alanı `Rect2(10, 10, 410, 408)`'dir. Bu alan sağdaki panelin (x ≥ 428), alttaki "Back to title" satırının (y ≥ 424) ve kontrol pedinin (x ≥ 433, y ≥ 325) dışında kalır.
- Kareler kare biçimlidir ve tam piksel boyutundadır; harita alana ortalanır. Kare boyu 10×10'da 40 px, 10×11 ve 11×11'de 36 px, 11×12'de 33 px'dir.
- Duvarlar 4 px kalınlığında dikdörtgenlerdir ve her kapalı kenar bir kez çizilir. Duvarın iki ucu yarım kalınlık kadar uzar, böylece köşelerde boşluk kalmaz.
- Harita yalnızca bir şey değişince yeniden çizilir; `_process` kullanılmaz.

### Kod
- Kurallar ve yerleşim `MazeMapLogic` sınıfındadır (`scripts/maze/maze_map_logic.gd`) ve sahnesiz test edilir. Bu sınıf şunları bilir: hangi kat ve tohumun gösterildiği, duvar dikdörtgenleri, hangi işaretin hangi karede olduğu (`marks()`) ve yolun noktaları. Ekran (`scenes/debug/maze_map.gd`) yalnızca çizer ve girdiyi iletir.
- "Back to title" metni artık iki ekranda geçtiği için anahtarı `COMMON_BACK_TO_TITLE` oldu (karar 0008).

### Varsayılanlar (GDD'de yok; değiştirilebilir)
1. Tohumlar 0–999 999 arasındadır; telefondan okunup aktarılabilecek kadar kısadır.
2. Yol başta gizlidir. Açılınca yeni tohumda ve başka katta da açık kalır.
3. Kat düğmesi her banttan bir kat gösterir (6 kat). DEMO'nun 10×10 labirenti ilk sıradadır.
4. Z yeni tohum seçer, X geri döner. Ok tuşları ve Menü (C) bu ekranda bir şey yapmaz.
5. Renkler ve şekiller yer tutucudur.
6. "Maze map" düğmesi, "Input test" gibi geliştirme boyunca başlıkta kalır ve DEMO yayınından önce gizlenir (karar 0007, varsayılan 5).

### Gözlem
Delik, koridorlar boyunca başlangıca en uzak karededir (karar 0009). Yine de haritada başlangıca yakın görünebilir: Arada bir duvar vardır ve yol labirenti dolaşır. Denenen bir labirentte delik başlangıcın iki kare üstündeydi, yol ise 56 adımdı. Bu, GDD §9.10'daki kuralın beklenen bir sonucudur.

## Sonuçlar
- **M3 (3D görünüm):** Aynı kat ve tohum 3D'de de aynı labirenti vermelidir. Harita, 3D görünümü karşılaştırıp denetlemek için kullanılabilir.
- **M4-T3:** Bir koşunun katlarını nasıl tohumlayacağı o görevde belirlenir (karar 0009: koşu tek bir RNG tutabilir). Bu durumda haritadaki "kat + tohum", koşudaki katın labirentiyle aynı olmayabilir. Gerekirse zindan ekranına "bu katın haritası" düğmesi eklenir; harita da koşunun labirentini gösterir.
- `Maze.path_between` M4'te de kullanılabilir, örneğin deliğe yürüyen bir test botu için.
- `Balance.MAZE_BANDS`'e bir bant eklenirse kat listesi kendiliğinden genişler. Harita alanı 12×12'lik bir labirentte bile 33 px'lik kareler verir.
- Yeni bir hata ayıklama ekranı da aynı yolu izler: `GameFlow.Screen`'e bir değer, başlığa bir düğme, `Main.SCENES`'e bir satır (karar 0007).
