# DELTABYSS

**Oyun Tasarım Belgesi (GDD)**

> Bu dosya kullanıcının GDD'sinin Markdown biçimidir; içerik değiştirilmemiştir. Oyunun tek doğruluk kaynağıdır.

## İÇİNDEKİLER

1. Genel Bakış
2. Hikâye
3. Kontroller
4. Keşif
5. Savaş Sistemi
6. Savaş Sonrası: Bağışlama ve Öldürme
7. Karakter Gelişimi ve Eşyalar
8. Zindan Yapısı
9. Denge Değerleri
10. DEMO Sürümü
11. Teknik Ayarlar
12. Terimler
13. Açık Kalan Noktalar

## 1. GENEL BAKIŞ

### 1.1 Temel Bilgiler

- **Tür:** Izgara tabanlı, birinci şahıs zindan keşif oyunu (Grid-Based First-Person Dungeon Crawler)
- **Evren:** DELTARUNE
- **Platform:** Masaüstü ve mobil
- **Kapsam:** 66 kat (DEMO sürümü: 11 kat)

Etiketler:
- **Oynanış:** Action RPG, Turn-Based Combat, Bullet Hell, Roguelike, Arcade, Point & Click
- **Tema:** Fantasy, Adventure
- **Görsel:** 2.5D, Pixel Graphics

### 1.2 Özet

DELTABYSS, DELTARUNE evreninde geçen, ızgara tabanlı ve birinci şahıs bakış açısına sahip bir zindan keşif oyunudur. Oyuncu, Kris'i yöneterek her seferinde rastgele oluşturulan labirent katlarında ilerler, sandıklardan eşya toplar, UNDERTALE tarzı savaşlara girer ve kaçırılan Susie'nin peşinden zindanın derinliklerine iner.

### 1.3 Temel Oynanış Döngüsü

1. Labirentte ilerle, sandıkları aç.
2. Kata özel adım sayısına ulaşınca bir canavarla karşılaş.
3. Savaşta saldır (gerekirse yiyecek kullan), ardından düşman mermilerinden kaç.
4. Canavarı bağışla (daha çok altın) ya da öldür (daha çok EXP).
5. Seviye atla; Tem Shop'tan eşya satın al.
6. İniş deliğini bul ve bir alt kata in.

## 2. HİKÂYE

### 2.1 Giriş Sahnesi

Kris ile Susie kilisenin ötesinde vakit geçirirken sığınağın kapısı aniden aralanır. İçeriden çıkan siyah, dikenli bir kuyruk Susie'yi yakalayıp karanlığa sürükler. Kris olan biteni kavramaya çalışırken arkasındaki tanıdık bir gölge onu da içeri iter... Kris, gözlerini labirenti andıran, zifirî karanlık bir zindanda açar.

### 2.2 Anlatı Yapısı

Susie her boss savaşında kurtarılır, ardından yeniden kaçırılır. Bu döngünün amacı, Kris'i zindanın daha da derinlerine çekip tuzağa düşürmektir. Hikâye, son kata kadar karşılaşılan 6 boss savaşı üzerinden ilerler (bkz. 8.5).

## 3. KONTROLLER

### 3.1 Kontrol Arayüzü

Oyun ekranının sağ alt köşesinde, hem masaüstü hem de mobil cihazlarda kullanılan küçük bir kontrol arayüzü bulunur.
- Masaüstü: Kontrol arayüzü klavyeyle ya da fareyle (düğmelere tıklayarak) kullanılabilir.
- Mobil: Kontrol yalnızca dokunmatik olarak, kontrol arayüzü üzerinden yapılır.

### 3.2 Düğmeler

- Yön düğmeleri (ok tuşları): Keşifte ↑ bir kare ileri, ↓ bir kare geri götürür; ← ve → yerinde 90° döndürür. Savaş kutusunda kalbi (ruhu) dört yöne hareket ettirir.
- Onay (Z): Seçim yapar, saldırı çubuğunu durdurur, bağışlama animasyonunda bir sonraki aşamaya geçer.
- Geri (X): Açık menüyü kapatır ya da seçimden vazgeçer.
- Menü (C): Savaş dışında envanteri açar (ekipman kuşanma, yiyecek yeme).

Ekranda beliren "Attack", "Items" ve "Shop" gibi düğmeler doğrudan tıklanarak ya da dokunularak seçilebileceği gibi yön düğmeleri ve Onay ile de seçilebilir.

## 4. KEŞİF

### 4.1 Hareket

Zindan ızgara (grid) tabanlıdır. Oyuncu, birinci şahıs bakış açısıyla kare kare ilerler. Bir kareden diğerine her geçiş bir adım sayılır; yerinde dönmek adım sayılmaz.

### 4.2 Labirentler

- Standart katlardaki labirentler her seferinde rastgele oluşturulur (üretim kuralları için bkz. 9.10).
- Her katta tek bir iniş deliği bulunur; delik, oyuncuyu bir alt kata indirir.
- Dükkân katları sabit bir düzene sahiptir, boss katları ise özel sahnelerdir; bu katlar rastgele oluşturulmaz (bkz. Bölüm 8).

### 4.3 Sandıklar

Labirentteki sandıklardan kılıç, zırh ve can yenileyen yiyecekler elde edilir (bkz. 9.7 ve 9.8).

### 4.4 Rastgele Karşılaşmalar

UNDERTALE'dekine benzer bir adım sayacı kullanılır:
- Her katın başında ve her savaştan sonra sayaç, o kata özel aralıktan rastgele bir değer alır (bkz. 9.10).
- Sayaç her adımda bir azalır; sıfıra ulaştığında savaş başlar.
- Labirent boyutları ve adım aralıkları, ortalama bir oyuncunun her katta yaklaşık 3 canavarla karşılaşacağı şekilde ayarlanmıştır (bkz. 9.10).
- Dükkân ve boss katlarında rastgele karşılaşma yoktur.

Karşılaşılan canavarın gücü, bulunulan kata ve canavarın kademesine (Zayıf, Normal, Güçlü) göre belirlenir (bkz. 9.4).

### 4.5 Zorluk Artışı

Her yeni kat, daha zorlu canavarlar ve daha güçlü ekipmanlar demektir.

## 5. SAVAŞ SİSTEMİ

### 5.1 Tur Yapısı

Savaş sıra tabanlıdır ve ilk hamle her zaman oyuncunundur:

```text
  Oyuncu (saldırı / eşya) -> Düşman (kaçınma) -> Oyuncu -> ...
```

Bu döngü, taraflardan birinin canı (HP) sıfırlanana kadar devam eder.

### 5.2 Oyuncu Turu

Oyuncunun sırası geldiğinde ekranda iki seçenek belirir: "Attack" ve "Items". Oyuncu bir seçim yapana kadar savaş duraklatılmış hâlde bekler.
- Attack: Saldırı aşamasını başlatır (bkz. 5.3).
- Items: Yiyecek listesini açar. Savaşta yalnızca yiyecekler kullanılabilir; yiyecek kullanmak oyuncunun turunu harcar ve sıra düşmana geçer. Liste, Geri ile tur harcanmadan kapatılabilir.

### 5.3 Saldırı Barı

- Ekranda yatay bir bar ve barın üzerinde rastgele konumlanmış mavi bir hedef bölgesi belirir.
- İnce, dikey bir çubuk barın sol ucundan başlayarak sağa ilerler; sağ uca ulaşınca geri döner.
- Oyuncu çubuğu Onay ile durdurur.
- Çubuk mavi bölgenin içinde durdurulursa her zaman tam hasar verilir.
- Bölgenin dışında durdurulursa, çubuk bölgeye ne kadar yakınsa verilen hasar tam hasara o kadar yakın olur.
- Çubuk durdurulmadan sol uca geri dönerse saldırı ıskalanmış sayılır (0 hasar).
- Canavarın zorluğu arttıkça mavi bölge küçülür ve çubuk hızlanır.

Sayısal değerler için bkz. 9.3.

### 5.4 Düşman Turu: Kaçınma

Saldırının ardından sıra canavara geçer. Oyuncu, UNDERTALE tarzı kare bir savaş alanının (savaş kutusu) içinde, o canavara özgü mermilerden kaçmaya çalışır.
- Düşman turu yaklaşık 8 saniye sürer.
- İsabet eden her mermi, Kris'in canını belirli bir miktar azaltır (bkz. 9.1 ve 9.4).
- Bir mermi isabet ettikten sonra Kris 1 saniye boyunca dokunulmaz olur.

### 5.5 Savaşın Sonu

- Kris'in canı sıfırlanırsa oyun sona erer (Game Over). Oyun 1. kattan, yeni labirentlerle yeniden başlar; seviye, altın ve eşyaların hiçbiri korunmaz.
- Canavarın canı sıfırlanırsa oyuncu, canavarı bağışlamak ile öldürmek arasında seçim yapar (bkz. Bölüm 6).
- Boss savaşlarının nasıl sona erdiği için bkz. 6.3.

## 6. SAVAŞ SONRASI: BAĞIŞLAMA VE ÖLDÜRME

Canavarın canı sıfırlandığında oyuncuya iki seçenek sunulur (ödül miktarları için bkz. 9.6):
- Bağışla: Çok miktarda altın, daha az EXP kazandırır. Ardından canavara özel, 3 aşamalı bir animasyon oynatılır.
- Öldür: Çok miktarda EXP, az miktarda altın kazandırır. Ardından ekranda doğrudan canavara özel bir çizim belirir.

### 6.1 Bağışlama Animasyonu

Aşamalar arasındaki geçiş oyuncunun kontrolündedir ve varsayılan onay tuşu (Z) ile yapılır. Oyuncu Z'ye basmadığı sürece mevcut aşama devam eder.

1. Aşama — Kısa, yavaş tempolu bir animasyon döngüsü. Bağışlamanın hemen ardından otomatik olarak başlar.
2. Aşama — Kısa, hızlı tempolu bir animasyon döngüsü. Birinci aşamadayken Z'ye basılınca başlar.
3. Aşama — Animasyon yok, yalnızca sabit bir çizim. İkinci aşamadayken Z'ye basılınca başlar.

Üçüncü aşamadayken Z'ye basıldığında savaş sona erer.

### 6.2 Öldürme

Öldürmede aşamalı bir animasyon yoktur; ekranda doğrudan canavara özel bir çizim belirir. Oyuncu Z'ye bastığında savaş sona erer.

### 6.3 Boss Savaşlarında Seçim

Bağışla/öldür seçimi yalnızca belirli boss savaşlarında bulunur. Susie savaşında seçim yoktur; Susie'nin canı sıfırlandığında savaş bir ara sahneyle sona erer.

## 7. KARAKTER GELİŞİMİ VE EŞYALAR

### 7.1 Başlangıç Değerleri (Kris)

- **LV:** 1
- **HP  (Can):** 100
- **ATK (Saldırı):** 0
- **DEF (Savunma):** 0
- **Altın:** 0

### 7.2 Ekipman

- Kris aynı anda bir kılıç ve bir zırh kuşanabilir.
- Kılıç saldırı (ATK), zırh savunma (DEF) değerini artırır.
- Yeni bulunan ya da satın alınan ekipman envantere eklenir. Kuşanma ve değiştirme yalnızca savaş dışında, Menü'den yapılır.
- Tüm kılıç ve zırhların listesi için bkz. 7.7.

### 7.3 Yiyecekler

Yiyecekler can (HP) yeniler. Savaş dışında Menü'den, savaş sırasında ise "Items" seçeneğinden kullanılabilir. Yiyeceklerin listesi için bkz. 7.7.

### 7.4 Envanter

Envanter sınırı yoktur.

### 7.5 Tecrübe Puanı (EXP) ve Seviye

Savaşlardan EXP kazanılır; canavarı öldürmek, bağışlamaya kıyasla daha fazla EXP kazandırır. Yeterli EXP toplandığında Kris seviye atlar ve istatistikleri artar (bkz. 9.2). Bu artışlar koşu boyunca kalıcıdır; Game Over'da sıfırlanır.

### 7.6 Altın

Altın, ağırlıklı olarak canavarları bağışlayarak kazanılır ve Tem Shop'ta harcanır.

### 7.7 Eşya Listesi

Eşya adları, oyundaki "Attack", "Items" ve "Shop" düğmeleriyle uyumlu olsun diye İngilizcedir; oyun Türkçe olacaksa aşağıdaki Türkçe karşılıklar kullanılabilir. İngilizce adlar en fazla 15 karakterdir, böylece 640×480 çözünürlükteki menülere sığar.

Kılıç ve zırhlar:
| T | Kılıç | ATK | Zırh | DEF | Sandık | Dükkân |
|---|---|---|---|---|---|---|
| 1 | Cardboard Sword | 6 | Cardboard Armor | 4 | 1–4 | — |
| 2 | Rusty Blade | 12 | Patched Coat | 8 | 6–9 | — |
| 3 | Iron Sword | 18 | Leather Armor | 12 | 11–14 | — |
| 4 | Steel Longsword | 24 | Chain Mail | 16 | 16–19 | 5 |
| 5 | Ember Saber | 30 | Ember Mail | 20 | 21–24 | 10 |
| 6 | Echo Blade | 36 | Echo Shell | 24 | 26–29 | 15 |
| 7 | Thorn Cutter | 42 | Thorn Guard | 28 | 31–34 | 20 |
| 8 | Shade Rapier | 48 | Shade Cloak | 32 | 36–39 | 25 |
| 9 | Crescent Edge | 54 | Moonsilk Robe | 36 | 41–44 | 30 |
| 10 | Prism Sword | 60 | Prism Plate | 40 | 46–49 | 35 |
| 11 | Deepsteel Blade | 66 | Deepsteel Plate | 44 | 51–54 | 40 |
| 12 | Starfall | 72 | Starweave Cloak | 48 | 56–59 | 45 |
| 13 | Void Cleaver | 78 | Void Aegis | 52 | 61–64 | 50 |
| 15 | Delta Edge | 90 | Delta Guard | 60 | — | 60 |
| 16 | Abyssbane | 96 | Abyssward | 64 | — | 65 |

- T: Ekipman kademesi (bkz. 9.7).
- Sandık: Kademenin sandıklardan çıktığı kat aralığı (boss ve dükkân katlarında sandık yoktur).
- Dükkân: Kademenin Tem Shop'ta satıldığı kat.
14. kademe oyunda yer almaz: Sandıklar en fazla 13. kademeyi verir, 55. katta da dükkân yoktur.

Türkçe karşılıklar:
| T | Kılıç | Zırh |
|---|---|---|
| 1 | Karton Kılıç | Karton Zırh |
| 2 | Paslı Kılıç | Yamalı Palto |
| 3 | Demir Kılıç | Deri Zırh |
| 4 | Çelik Uzun Kılıç | Zincir Zırh |
| 5 | Kor Pala | Kor Zırh |
| 6 | Yankı Kılıcı | Yankı Kabuğu |
| 7 | Diken Kesici | Diken Koruyucu |
| 8 | Gölge Meçi | Gölge Pelerini |
| 9 | Hilal Kılıcı | Ay İpeği Cüppe |
| 10 | Prizma Kılıç | Prizma Zırh |
| 11 | Derin Çelik Kılıç | Derin Çelik Zırh |
| 12 | Yıldız Kayması | Yıldız Pelerini |
| 13 | Boşluk Satırı | Boşluk Kalkanı |
| 15 | Delta Kılıcı | Delta Zırhı |
| 16 | Uçurumkıran | Uçurumsavar |

Yiyecekler:
| Boy | Ad | Türkçe karşılık | İyileştirme |
|---|---|---|---|
| Küçük | Cave Cookie | Mağara Kurabiyesi | %30 |
| Orta | Mushroom Stew | Mantar Yahnisi | %60 |
| Büyük | Hearty Feast | Doyurucu Ziyafet | %100 |

Adlandırma mantığı:
- Aynı kademedeki kılıç ve zırh çoğunlukla ortak bir temayı paylaşır; böylece oyuncu eşyanın gücünü adından tahmin edebilir.
- 1–4. kademeler derme çatma ve sıradan eşyalardır: karton, pas, demir, çelik.
- 5–7. kademeler karanlık zindana uygun temalar taşır: karanlıkta parlayan kor, mağara yankıları ve Susie'yi kaçıran dikenli kuyruğa gönderme yapan diken seti.
- 8–13. kademeler, derinlere inildikçe gölge, ay, prizma, derin çelik, yıldız ve boşluk temalarıyla ilerler.
- Son iki set (15 ve 16), oyunun adını oluşturan "Delta" ve "Abyss" sözcüklerini taşır.

## 8. ZİNDAN YAPISI

### 8.1 Kat Türleri

Zindan toplam 66 kattan oluşur (DEMO'da 11 kat). Katlar üç türdedir:
- Standart kat: Rastgele oluşturulan labirent. Sandıklar ve rastgele karşılaşmalar içerir; sonunda bir alt kata inişi sağlayan tek bir delik bulunur.
- Dükkân katı: 55 dışında 5'in katı olan katlar (5, 10, 15 ... 50, 60, 65; toplam 12 kat). Sabit bir düzene sahiptir ve Tem Shop içerir.
- Boss katı: 11'in katı olan katlar (11, 22, 33, 44, 55, 66). Boss savaşının geçtiği özel sahnelerdir.

### 8.2 Görsel Stil Döngüsü

Zindanın görünümü (renk paleti, duvar desenleri vb.) her 10 katta bir değişir: 1–10, 11–20, 21–30... Dükkân katları, bulundukları bölümün stilini kullanır. Stil döngüsünün boss döngüsüyle örtüşmesi gerekmez.

### 8.3 Dükkân Katı Düzeni

Tüm dükkân katları, görsel stil dışında birebir aynı yapıya sahiptir:
- Başlangıç noktasından ileri doğru uzanan 9 karelik bir koridor,
- Koridorun tam ortasında 3×3 karelik kare bir alan,
- Bu alanın sol tarafında Tem Shop,
- Koridorun sonunda iniş deliği.

Temsili şema (yukarısı = ileri yön):

```text
                 [ 9 ]  <- İniş deliği
                 [ 8 ]
                 [ 7 ]
            [   ][ 6 ][   ]
  [TEM SHOP][ x ][ 5 ][   ]
            [   ][ 4 ][   ]
                 [ 3 ]
                 [ 2 ]
                 [ 1 ]  <- Başlangıç

  x = Oyuncunun Tem Shop'a bakarak durduğu kare
```

Etkileşim: Oyuncu Tem Shop'a dönük şekilde yanında durduğunda ekranda "Shop" düğmesi belirir; bu düğmeye basılınca dükkân açılır.

### 8.4 Tem Shop (Temmie Dükkânı)

Dükkân katlarındaki Tem Shop'ta, biriktirilen altınla kılıç, zırh ve can yenileyen yiyecekler satın alınabilir. Satılan eşyalar ve fiyatlar için bkz. 9.9.

### 8.5 Boss Katları

Boss savaşlarının geçtiği tüm katlar, rastgele labirent yerine özel olarak hazırlanmış sahnelerdir. Boss katına girildiğinde Kris'in canı yenilenmez; Kris savaşa mevcut canıyla başlar. Oyuncu, boss katına inmeden önce Menü'den yiyecek yiyerek canını doldurabilir.

11. kat: Susie Savaşı (Susie'nin ilk kurtarılışı). Bağışla/öldür seçimi yoktur; savaş bir ara sahneyle biter.
22. kat: Henüz planlanmadı.
33. kat: Henüz planlanmadı.
44. kat: Henüz planlanmadı.
55. kat: Temmie Savaşı. Bu katta Tem Shop yer almaz.
66. kat: Henüz planlanmadı (son boss).

## 9. DENGE DEĞERLERİ

Bu bölümdeki değerler, oyun testlerine başlamak için önerilen başlangıç noktasıdır ve bir oyun simülasyonuyla denenmiştir (bkz. 9.11).
- k: Kat numarası (1–66).
- Aksi belirtilmedikçe ondalıklı sonuçlar en yakın tam sayıya yuvarlanır (0,5 yukarı). Yuvarlama yalnızca en son adımda yapılır; örneğin Güçlü bir canavarın mermi gücü, (6 + 0,45 × (k − 1)) × 1,25 hesaplandıktan sonra yuvarlanır.

### 9.1 Temel Formüller

- Verilen hasar = (10 + ATK) × Ç, yukarı yuvarlanır.
  - Ç: Saldırı barından gelen isabet çarpanı, 0 ile 1 arası (bkz. 9.3).
- Alınan hasar (mermi başına) = M × 100 / (100 + DEF), yukarı yuvarlanır.
  - M: Canavarın mermi gücü (bkz. 9.4). Örneğin DEF 100 iken alınan hasar yarıya iner.
- Ödül tabanı: B = k + 4

### 9.2 Kris'in Gelişimi

- Her seviye atlamada: Maks. HP +10 (mevcut HP de 10 artar), ATK +1, DEF +1.
- Bir sonraki seviye için gereken EXP = 10 × LV²
- Maksimum seviye: 30

- **LV 1 -> 2:** 10
- **LV 2 -> 3:** 40
- **LV 3 -> 4:** 90
- **LV 4 -> 5:** 160
- **LV 5 -> 6:** 250
- **LV 10 -> 11:** 1000
- **LV 15 -> 16:** 2250
- **LV 20 -> 21:** 4000

### 9.3 Saldırı Barı

- Bar genişliği: 400 piksel.
- Mavi bölge genişliği (piksel) = (64 − 0,5 × (k − 1)) × bölge çarpanı
- Çubuk hızı (piksel/sn) = (300 + 4 × (k − 1)) × hız çarpanı
- Canavar kademesine göre çarpanlar:
  - **Zayıf:** bölge ×1,25, hız ×0,85
  - **Normal:** bölge ×1, hız ×1
  - **Güçlü ve boss:** bölge ×0,75, hız ×1,15
- İsabet çarpanı (Ç):
  - Çubuk mavi bölgenin içindeyse Ç = 1 (tam hasar).
  - Dışındaysa Ç = 1 − d / 160, en az 0,1. (d: Çubuğun bölgenin en yakın kenarına uzaklığı, piksel.)
  - Çubuk durdurulmadan sol uca dönerse Ç = 0 (ıska).

Uç değerler: 1. kattaki Zayıf bir canavarda bölge 80 piksel, hız 255 piksel/sn'dir (çubuk barı 1,6 sn'de geçer). 66. kattaki Güçlü bir canavarda bölge 24 piksel, hız 644 piksel/sn'dir (0,6 sn).

### 9.4 Canavarlar

- Kademe olasılıkları: Zayıf %30, Normal %50, Güçlü %20.
- Normal canavar HP'si = 20 + 5 × (k − 1)
- Normal canavar mermi gücü (M) = 6 + 0,45 × (k − 1)
- Kademe çarpanları:
  - **Zayıf:** HP ×0,7, M ×0,8, ödül ×0,7
  - **Normal:** hepsi ×1
  - **Güçlü:** HP ×1,5, M ×1,25, ödül ×1,6
- Mermi desenleri için hedef: Ortalama bir oyuncu, yaklaşık 8 saniyelik düşman turu boyunca ortalama 1 isabet almalıdır (tur süresi ve dokunulmazlık için bkz. 5.4).

Normal canavar, örnek katlar:
| Kat | HP | M | B | Bölge | Hız |
|---|---|---|---|---|---|
| 1 | 20 | 6 | 5 | 64 | 300 |
| 11 | 70 | 11 | 15 | 59 | 340 |
| 22 | 125 | 15 | 26 | 54 | 384 |
| 33 | 180 | 20 | 37 | 48 | 428 |
| 44 | 235 | 25 | 48 | 43 | 472 |
| 55 | 290 | 30 | 59 | 37 | 516 |
| 66 | 345 | 35 | 70 | 32 | 560 |

(Bölge: mavi bölge genişliği, piksel. Hız: çubuk hızı, piksel/sn. Boss katlarındaki değerler, boss hesaplamalarına temel oluşturur.)

### 9.5 Boss'lar

- Boss HP'si = O kattaki Normal canavar HP'si × 2,5
- Boss mermi gücü = O kattaki Normal canavar M'si × 1,1
- Saldırı barında Güçlü kademe çarpanları kullanılır. Mermi desenleri, aynı kattaki canavarlarınkinden yaklaşık %10 daha yoğun olmalıdır.
- Ödül (seçim varsa): Seçilen seçeneğin normal ödülünün 8 katı. Bağışla: 24B altın + 16B EXP; Öldür: 24B EXP + 8B altın.
- Susie savaşı (seçimsiz): 5B altın + 5B EXP (75 altın + 75 EXP).
- Boss katında can yenilenmediği için (bkz. 8.5) boss değerleri, oyuncunun savaşa eksik canla girebileceği varsayılarak belirlendi.

| Kat | HP | M | Boss |
|---|---|---|---|
| 11 | 175 | 12 | Susie |
| 22 | 313 | 17 | — |
| 33 | 450 | 22 | — |
| 44 | 588 | 28 | — |
| 55 | 725 | 33 | Temmie |
| 66 | 863 | 39 | — |

### 9.6 Ödüller (Normal Canavarlar)

- Bağışla: 3B altın + 2B EXP
- Öldür: 3B EXP + 1B altın
- Sonuç, canavarın kademe çarpanıyla (Zayıf ×0,7, Güçlü ×1,6) çarpılır.

Örnekler (Normal kademe):
1. kat (B = 5): Bağışla 15 altın + 10 EXP; Öldür 15 EXP + 5 altın
33. kat (B = 37): Bağışla 111 altın + 74 EXP; Öldür 111 EXP + 37 altın
66. kat (B = 70): Bağışla 210 altın + 140 EXP; Öldür 210 EXP + 70 altın

Not: Bağışlamanın EXP payı 1B olduğunda, simülasyonda bağışlayan orta oyuncuların oyunu bitirme oranı %35'te kalıyordu (öldürenlerde %73). EXP, güç açısından altından daha değerli olduğu için bu pay 2B olarak belirlendi.

### 9.7 Ekipman

- Kılıç: ATK = 6 × T
- Zırh: DEF = 4 × T
  - (T: Ekipman kademesi. Kademelere göre eşya adları için bkz. 7.7.)
- Sandıklardaki ekipmanın kademesi: T = k / 5, yukarı yuvarlanır. Örneğin 1–4. katlarda T1 (6 ATK / 4 DEF), 61–64. katlarda T13 (78 ATK / 52 DEF).
- Sandık içeriği: Kılıç %20, Zırh %20, Yiyecek %60.
- Kat başına sandık sayısı için bkz. 9.10.

### 9.8 Yiyecekler

| Boy | İyileştirme | Sandıkta | Fiyat |
|---|---|---|---|
| Küçük | Maks. HP'nin %30 | %60 | 4B |
| Orta | Maks. HP'nin %60 | %30 | 8B |
| Büyük | Maks. HP'nin %100 | %10 | 16B |

(Sandıkta: Sandıktan çıkan bir yiyeceğin bu boyda olma olasılığı. Fiyat: Tem Shop fiyatı; B, dükkânın bulunduğu katın ödül tabanıdır.)

### 9.9 Tem Shop

- Her dükkân bir kılıç, bir zırh ve üç boy yiyecek satar.
- Ekipman kademesi: T = k / 5 + 3 (o noktada sandıklardan çıkan kademenin 3 üstü).
- Ekipman fiyatı: 8 × T² (kılıç ve zırh için ayrı ayrı).

| Kat | Kılıç | Zırh | Fiyat | Küçük | Orta | Büyük |
|---|---|---|---|---|---|---|
| 5 | 24 | 16 | 128 | 36 | 72 | 144 |
| 10 | 30 | 20 | 200 | 56 | 112 | 224 |
| 15 | 36 | 24 | 288 | 76 | 152 | 304 |
| 20 | 42 | 28 | 392 | 96 | 192 | 384 |
| 25 | 48 | 32 | 512 | 116 | 232 | 464 |
| 30 | 54 | 36 | 648 | 136 | 272 | 544 |
| 35 | 60 | 40 | 800 | 156 | 312 | 624 |
| 40 | 66 | 44 | 968 | 176 | 352 | 704 |
| 45 | 72 | 48 | 1152 | 196 | 392 | 784 |
| 50 | 78 | 52 | 1352 | 216 | 432 | 864 |
| 60 | 90 | 60 | 1800 | 256 | 512 | 1024 |
| 65 | 96 | 64 | 2048 | 276 | 552 | 1104 |

(Kılıç: ATK, Zırh: DEF. Fiyatlar altın cinsindendir. 55. katta dükkân yoktur.)

### 9.10 Labirent ve Karşılaşmalar

| Katlar | Labirent | Adım | Sandık | Savaş/kat |
|---|---|---|---|---|
| 1–11 | 10×10 | 22–34 | 2–3 | 3,1 |
| 12–22 | 10×11 | 24–36 | 2 | 3,2 |
| 23–33 | 10×11 | 26–38 | 3 | 3,0 |
| 34–44 | 11×11 | 28–40 | 3 | 3,1 |
| 45–55 | 11×12 | 30–42 | 4 | 3,2 |
| 56–66 | 11×12 | 32–44 | 4 | 3,0 |

- Tablo standart katlar içindir.
- Hedef: Ortalama bir oyuncu her katta yaklaşık 3 canavarla karşılaşır. Labirent boyutları, duvar takibiyle keşfeden bir oyuncunun bu hedefe ulaşacağı şekilde seçildi.
- Labirent: Kare sayısı (genişlik × yükseklik).
- Adım: Karşılaşma sayacının rastgele seçildiği aralık.
- Sandık: Kattaki sandık sayısı; 1–11. katlarda rastgele 2 ya da 3.
- Savaş/kat: Simülasyonda bir katta yapılan ortalama savaş sayısı.
- Üretim kuralları: Tek çözümlü ("mükemmel") labirent; başlangıç bir köşede; iniş deliği başlangıca en uzak karede; sandıklar çıkmaz sokaklarda.

### 9.11 Simülasyon Özeti

Değerler, oyunun basitleştirilmiş bir modeliyle denendi. Her oyuncu profili ve strateji için 1000 koşu yapıldı; labirentler gerçekten üretildi, oyuncunun keşfi duvar takibiyle yaklaşıklandı. Bir düşman turunda en fazla 8 isabet alınabileceği varsayıldı (8 saniyelik tur, 1 saniye dokunulmazlık).

Oyuncu profilleri:
- İyi: Zamanlama hatası 40 ms; düşman turu başına ortalama 0,6 isabet
- Orta: Zamanlama hatası 60 ms; ortalama 1,0 isabet
- Zayıf: Zamanlama hatası 90 ms; ortalama 1,6 isabet

Stratejiler: Hep öldüren, hep bağışlayan ve yarı yarıya seçen (karma) oyuncu. Savaş sırasında "geç yiyen" oyuncu canı %30'un, "dikkatli" oyuncu (en az 5 yiyeceği varken) %45'in altına inince yemek yer. Dikkatli oyuncu ayrıca boss'tan önce canını yiyecekle %90'a tamamlar. İki profil de savaştan sonra canı %50'nin altındaysa yemek yer. Boss katında can yenilenmez.

Sonuçlar:
- Kat başına savaş: ~3.
- Normal savaş süresi: 1–11. katlarda ~2,5 tur, 12–44. katlarda ~2,8–3,5 tur, 45–66. katlarda ~3,5–4,1 tur.
- Boss savaşı: ~5–10 tur.
- Orta oyuncunun normal savaş başına can kaybı: %8–17.
- DEMO'yu (11. kat) tamamlama: Orta oyuncu ~%99, Zayıf oyuncu %72–82.

66. katı tamamlama oranı (Orta oyuncu):
| Strateji | Geç yiyen | Dikkatli |
|---|---|---|
| Öldüren | %73 | %85 |
| Bağışlayan | %76 | %96 |
| Karma | %70 | %86 |

- İyi oyuncu her stratejide oyunu %98'in üzerinde bir oranla bitiriyor.
- Zayıf oyuncu tam oyunu bitiremiyor; derinlere inmek pratik gerektiriyor.
- Zorluk ayarı için en etkili değerler: Mermi gücü (M), yiyecek fiyatları ve boss HP çarpanı.

## 10. DEMO SÜRÜMÜ

DEMO, projenin sonraki aşamalarına geçilmeden önce geliştirilmesi planlanan sürümdür. Tam oyundan yalnızca iki farkı vardır:
- Zindan 11 kattan oluşur.
- İlk boss savaşı (Susie) ve ardından gelen ara sahne tamamlandığında bir DEMO bilgilendirme ve teşekkür mesajı gösterilir ve oyun sona erer.

DEMO kat planı:
- **Kat 1–4:** Standart kat
- **Kat 5:** Dükkân katı (Tem Shop)
- **Kat 6–9:** Standart kat
- **Kat 10:** Dükkân katı (Tem Shop)
- **Kat 11:** Boss katı — Susie Savaşı ve ara sahne
- **Bitiş:** DEMO bilgilendirme ve teşekkür mesajı

Not: 1–10. katlar ilk görsel stil grubunda yer alır.

## 11. TEKNİK AYARLAR

- **Platform:** Masaüstü ve mobil
- **Çözünürlük (Viewport):** 640 × 480 (4:3)
- **Ekran yönü:** Yatay (Landscape)
- **V-Sync:** Açık
- **Maksimum FPS:** 60

## 12. TERİMLER

- **Adım:** Bir kareden diğerine geçiş; yerinde dönmek adım sayılmaz.
- **B:** Ödül tabanı; B = k + 4 (k: kat numarası).
- **Bağışla / Öldür:** Canı sıfırlanan canavar için yapılan seçim (Spare / Kill).
- **Ç:** Saldırı barından gelen isabet çarpanı (0–1).
- **EXP:** Tecrübe puanı; seviye atlamak için toplanır.
- **HP / ATK / DEF:** Can / Saldırı / Savunma.
- **Kademe:** Canavarlar için Zayıf / Normal / Güçlü; ekipman için güç seviyesi (T).
- **Kare:** Izgaradaki tek bir hücre; oyuncu her adımda bir kare ilerler.
- **Karşılaşma:** Adım sayacı sıfıra ulaştığında başlayan savaş.
- **Kat:** Zindanın her bir seviyesi.
- **Kontrol arayüzü:** Ekranın sağ alt köşesindeki yön, Onay, Geri ve Menü düğmeleri.
- **M:** Canavarın mermi gücü.
- **Saldırı barı:** Oyuncu turunda verilen hasarı belirleyen, üzerinde hareketli bir çubuk bulunan yatay bar.
- **Savaş kutusu:** Düşman turunda mermilerden kaçılan kare alan.
- **Tem Shop:** Dükkân katlarında bulunan Temmie Dükkânı.

## 13. AÇIK KALAN NOKTALAR

1. Boss'lar: 22, 33, 44 ve 66. kattaki boss'lar henüz belirlenmedi. Hangi boss savaşlarında bağışla/öldür seçimi olacağı ve Temmie savaşının (55. kat) ayrıntıları, boss'lar tasarlandıkça netleşecek.

2. Eşya açıklamaları ve görselleri: Menüde gösterilecek kısa açıklama metinleri ve eşya görselleri hazırlanmalı (eşya adları için bkz. 7.7).

3. Denge testi: Bölüm 9'daki değerler gerçek oyun testleriyle doğrulanmalı. Özellikle mermi desenlerinin, ortalama bir oyuncuya 8 saniyelik düşman turu boyunca yaklaşık 1 isabet ettirmesi hedeflenmeli.
