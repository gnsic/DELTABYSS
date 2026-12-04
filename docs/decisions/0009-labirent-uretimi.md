# 0009 — Labirent üretimi

- **Durum:** Kabul edildi. Algoritma kullanıcı kararıdır ("Uzun koridorlar"). "Varsayılanlar" bölümündeki maddeler değiştirilebilir.
- **Tarih:** 2026-12-04
- **İlgili:** GDD §4.2, §4.4, §8.1, §9.10, §9.11; görev M2-T1

## Bağlam
GDD §9.10 labirent için yalnızca kuralları veriyor: Labirent tek çözümlüdür ("mükemmel"), başlangıç bir köşededir, iniş deliği başlangıca en uzak karededir ve sandıklar çıkmaz sokaklardadır. Boyutlar ve sandık sayıları tablodadır (`Balance.maze_rules`). Şu noktalar açık bırakılmış:
- labirentin nasıl oyulacağı (algoritma),
- hangi köşenin seçileceği,
- eşit uzaklıkta birden çok kare varsa deliğin nereye konacağı,
- sandıklara yetecek kadar çıkmaz sokak yoksa ne yapılacağı.

## Karar

### Izgara
- Labirent genişlik × yükseklik karedir ve her kareye yürünebilir. Duvarlar karelerin arasında durur; dış kenar her zaman kapalıdır. Kare sayısı GDD'deki "Kare sayısı (genişlik × yükseklik)" ile aynıdır.
- Bir kare `Vector2i(x, y)` ile gösterilir. x doğuya, y güneye doğru artar; (0, 0) kuzeybatı köşesidir. Tablodaki ilk sayı genişliktir, ikincisi yükseklik: 10×11, 10 sütun ve 11 satır demektir.
- Yönler `Maze.Dir` içindedir: `NORTH, EAST, SOUTH, WEST`. Sıra saat yönündedir; sağa dönmek bir sonraki yöne, sola dönmek bir önceki yöne geçmektir.
- Kod `Maze` sınıfındadır (`scripts/maze/maze.gd`) ve saf mantıktır. Testler `tests/unit/test_maze.gd` dosyasındadır.

### Üretim: `Maze.generate(kat, rng)`
- **Algoritma (kullanıcı kararı: "Uzun koridorlar"):** Rastgele derinlik öncelikli arama ("recursive backtracker") kullanılır. Bulunulan kareden, henüz gidilmemiş rastgele bir komşuya geçit açılır ve oradan devam edilir. Gidecek yer kalmayınca bir kare geri dönülür. Sonuçta uzun, kıvrımlı koridorlar ve az sayıda çıkmaz sokak oluşur. Öteki seçenek "çok dallı" labirentti: kısa koridorlar ve çok sayıda çıkmaz sokak.
- **Başlangıç:** Dört köşeden biri, rastgele seçilir.
- **Delik:** Başlangıçtan koridorlar boyunca en çok adım uzaklıktaki karededir (genişlik öncelikli arama, BFS). Birden çok kare eşit uzaklıktaysa satır sırasındaki ilk kare seçilir. En uzak kare her zaman bir çıkmaz sokaktır.
- **Sandık sayısı:** `Balance.maze_rules` aralığından eşit olasılıkla seçilir. 1–11. katlarda 2 ya da 3 sandık olur; sonraki bantlarda sırasıyla 2, 3, 3, 4 ve 4 (GDD §9.10).
- **Sandık yeri:** Tek tarafı açık karelerden (çıkmaz sokak) rastgele seçilir. Başlangıç ve delik karesine sandık konmaz; bir karede en fazla bir sandık olur.
- **Çıkmaz sokak yetmezse** labirent aynı RNG ile baştan üretilir, en fazla 100 kez. Ölçümde buna hiç gerek kalmadı (aşağıya bakın).
- **Yalnızca standart katlar:** Dükkân ve boss katları rastgele labirent değildir (GDD §4.2). Bu katlar için `generate` çağrılırsa `assert` ile durur.

### Rastgelelik
- Bütün rastgelelik, çağıranın verdiği `RandomNumberGenerator`'dan gelir. Bu yüzden aynı kat ve aynı tohum her cihazda aynı labirenti verir.
- Godot'un `Array.shuffle()`, `Array.pick_random()` ve `randi()` fonksiyonları oyunun ortak (küresel) rastgele durumunu kullanır. Bunlar kullanılmaz. Sandıklar `rng.randi_range` ile seçilir (Fisher–Yates). Testler, iki üretim arasında küresel durumu değiştirerek bunu denetler.

### Ölçümler (her bantta 1000 labirent)
| Katlar | Kare | Çıkmaz sokak (ort.; en az–en çok) | Deliğe en kısa yol, adım (ort.; en az–en çok) | Savaş/kat, duvar takibiyle | GDD §9.10 |
|---|---|---|---|---|---|
| 1–11 | 100 | 11,8 (7–20) | 67,7 (45–89) | 3,07 | 3,1 |
| 12–22 | 110 | 12,8 (7–19) | 73,6 (52–97) | 3,16 | 3,2 |
| 23–33 | 110 | 12,8 (7–19) | 73,6 (52–97) | 2,94 | 3,0 |
| 34–44 | 121 | 13,9 (6–20) | 80,1 (55–107) | 3,06 | 3,1 |
| 45–55 | 132 | 15,1 (9–23) | 86,4 (59–111) | 3,17 | 3,2 |
| 56–66 | 132 | 15,1 (9–23) | 86,4 (59–111) | 2,98 | 3,0 |

- **Baştan üretme:** 6000 labirentin hiçbirinde gerekmedi. 10×10 labirentte en az 7 çıkmaz sokak vardı, yani 3 sandık, delik ve başlangıç için her zaman yer kaldı.
- **Savaş/kat:** Ölçüm, GDD §9.11'deki gibi duvarı takip eden bir oyuncuyla yapıldı: her labirent bir kez sol, bir kez sağ elle gezildi. Adım sayacı GDD §4.4'e göre çalıştı. Sonuçlar GDD'deki "Savaş/kat" değerleriyle örtüşüyor.
- **Neden örtüşüyor:** Duvar takibiyle deliğe ulaşmak ortalama tam olarak "kare sayısı − 1" adım sürdü (99, 109, 120, 131). Delik bir çıkmaz sokakta olduğu sürece bu, her mükemmel labirentte böyledir. Sol ve sağ elle yapılan iki gezinti birlikte, deliğe giden yoldaki her geçitten iki kez geçer (her elle bir kez). Öteki her geçitten de iki kez geçer (ellerden biri gidip döner). Bu yüzden algoritma seçimi kat başına ~3 savaş hedefini bozmaz.
- **Uzun koridorların farkı:** Savaş sayısı daha düzenli olur. Ölçülen 1000 labirentte (10×10) deliğe giden en kısa yol bile 45 adımdı. Sayaç en çok 34 olduğu için bu katların hiçbiri savaşsız geçilemezdi.

### Varsayılanlar (GDD'de yok; değiştirilebilir)
1. Başlangıç köşesi dört köşeden rastgele seçilir.
2. Eşit uzaklıkta birden çok delik adayı varsa satır sırasındaki ilki seçilir.
3. Sandık sayısı aralıktan eşit olasılıkla seçilir.
4. Sandıklar çıkmaz sokaklara rastgele dağılır. Birbirine ya da deliğe yakınlıkları gözetilmez.

## Sonuçlar
- **M2-T2 (hata ayıklama haritası):** Labirenti `Maze.generate(kat, rng)` ile üretir; `width()`, `height()`, `is_open()`, `start()`, `hole()` ve `chests()` ile çizer.
- **M3 (3D görünüm):** Duvarlar `is_open` ile kurulur. 3D'de (x, y) karesi (x, 0, y) noktasına düşer. Kuzey −Z yönüdür, yani Godot kamerasının varsayılan bakış yönü.
- **M3-T2 (hareket):** `Maze.neighbor`, `is_open`, `Maze.opposite` ve `Dir` sırası kullanılır: Sağa dönüş +1, sola dönüş +3'tür (mod 4). Oyuncu katın başında, başlangıç karesinin açık tarafına bakmalıdır; köşede duvara bakarak başlamamalıdır.
- **M4:** Sandık ve delik yerleri `chests()` ve `hole()` ile okunur. Labirent üretildikten sonra değişmez; açılan sandıklar M4-T2'de ayrıca tutulur.
- **M4-T3 ve kayıt (K9):** Koşu tek bir RNG tutabilir ve her katın labirentini ondan sırayla üretebilir. Kayıt gelirse tohum saklanarak labirent yeniden kurulabilir. Algoritma değişirse aynı tohum başka bir labirent verir; kayıtlı koşular olduğunda bu göz önünde tutulmalıdır.
- **M9-T1 (dükkân katı):** Sabit düzen de `Maze` sınıfıyla kurulabilir: `Maze.new(genişlik, yükseklik)` ve `open_passage`. Başlangıç ve deliği ayarlayan bir yöntem o görevde eklenir.
- **Algoritma değişirse** yalnızca `Maze._carve` değişir. Testler kurallara baktığı için aynı kalır.
- **Hız:** Hata ayıklama derlemesinde bir labirent ~0,7 ms'de üretilir. Sık çağrılan yöntemlerdeki `assert`'ler sabit metin kullanır. Godot, `assert`'in metnini koşul doğru olsa da her çağrıda oluşturur. Ölçüm: `%` ile biçimlenen bir metin çağrı başına 1,48 µs, sabit metin 0,27 µs sürdü. İlk sürümde bir labirent bu ve benzeri nedenlerle ~5 ms sürüyordu.
