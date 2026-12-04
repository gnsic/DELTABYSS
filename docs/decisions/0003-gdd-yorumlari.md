# 0003 — GDD'de açık kalan noktalar için varsayılanlar

- **Durum:** Kısmen kullanıcı onayı bekliyor (⏸ işaretli maddeler)
- **Tarih:** 2026-12-03

Aşağıdaki maddeler GDD'de tanımlı değil ya da iki türlü okunabiliyor. Claude Code bu varsayılanlarla çalışır. ⏸ işaretli maddeler ilgili görevden önce kullanıcıya sorulur. Kullanıcı bir maddeyi değiştirirse bu dosya güncellenir.

| # | Konu | Varsayılan | Durum |
|---|---|---|---|
| K1 | EXP eğrisi (GDD §9.2): "bir sonraki seviye için gereken EXP = 10 × LV²" | **Seçilen (a):** Bu, o seviyeden bir sonrakine geçmek için gereken miktardır; seviye atlayınca sayaç sıfırlanır, artan EXP bir sonrakine aktarılır. İki okuma çok farklı sonuç veriyor (GDD §9 değerleriyle ortalama hesap): (a) sayaç sıfırlanırsa öldüren oyuncu son boss'a ~LV 18, bağışlayan ~LV 16 ile gelir; 30 tavanına hiç ulaşılmaz. (b) değerler toplam eşikse 30 tavanına 41.–49. katta ulaşılır ve son ~20 katta EXP işe yaramaz. GDD §9.6'daki not EXP'nin sonuna kadar değerli olduğunu varsaydığı için (a) önerildi. DEMO sonunda (10. kat) fark küçüktür: (a) LV 5–6, (b) LV 7–9. | Kabul (kullanıcı kararı, M1-T2; bkz. 0006) |
| K2 | Mermi gücü M yuvarlaması | M, kendi formülünün sonunda bir kez yuvarlanan **tam sayıdır**. Alınan hasar bu tam sayıyla hesaplanır (§9.1, yukarı yuvarlama). | Kabul |
| K3 | Katlar arası can | Can yalnızca yiyecek ve seviye atlamayla artar; kat geçişinde yenilenmez (§8.5 ile tutarlı). | Kabul |
| K4 | Sandık nasıl açılır? (§4.3) | Sandık, çıkmaz sokaktaki karede durur. Oyuncu o kareye adım attığında sandık kendiliğinden açılır, içerik mesajı gösterilir ve Z ile kapanır. Alternatif: dükkândaki gibi sandığa dönük durunca bir "Open" düğmesi çıkması. | ⏸ Kullanıcı onayı bekliyor (M4-T2) |
| K5 | İniş deliği (§4.2) | Delik kendi karesindedir. O kareye adım atınca "Aşağı inilsin mi?" sorulur: Z ile iner, X ile kalır. Böylece yanlışlıkla inme olmaz. | ⏸ Kullanıcı onayı bekliyor (M4-T3) |
| K6 | Oyun dili | **Seçilen: yalnızca İngilizce.** Düğme ve eşya adları da İngilizce (GDD §7.7'deki İngilizce adlar); Türkçe karşılıklar kullanılmaz. Bütün metinler tek bir çeviri dosyasında: `text/texts.csv`. | Kabul (kullanıcı kararı, M1-T4; bkz. 0008) |
| K7 | DEMO canavarları (1–10. kat) | GDD'de canavar listesi yok. Varsayılan: 4–5 özgün yer tutucu canavar (ad + mermi desenleri). Kullanıcı DELTARUNE canavar adları ve desen fikirleri verirse onlar kullanılır. | ⏸ Kullanıcı onayı bekliyor (M6-T3) |
| K8 | Canavar kademesi görünsün mü? | Adın yanında küçük bir etiket: "Zayıf / Güçlü" (Normal'de etiket yok). | Kabul (değiştirilebilir) |
| K9 | Kayıt | GDD'de kayıt yok. Telefonda sekme kapanınca koşu kaybolabilir. Öneri: kat başında otomatik kayıt; Game Over'da kayıt silinir (roguelike kuralı korunur). | ⏸ Kullanıcı onayı bekliyor (M11-T3) |
| K10 | 11. kat "özel sahne" | Kısa bir koridor; sonunda Susie görünür, kısa bir diyalog geçer, savaş başlar. Görseller yer tutucu. | Kabul (değiştirilebilir) |
| K11 | Tem Shop satış | Yalnızca satın alma var; eşya satma yok (GDD'de geçmiyor). | Kabul |
| K12 | Savaşta çapraz hareket | GDD "dört yön" diyor. İki yön düğmesine birlikte basınca çapraz hareket edilir (UNDERTALE'deki gibi). Ekran pedinde ok pedinin köşesine tek başparmakla basınca da iki yön birden basılır; bu mod yalnızca savaşta açılır (kullanıcı kararı, bkz. 0005). | Kabul (değiştirilebilir) |
| K13 | Bağışlama/öldürme çizimleri | Canavara özel çizimler kullanıcıdan gelir. Gelene kadar ad ve aşama yazılı basit yer tutucu animasyonlar kullanılır. | Kabul |
| K14 | Masaüstünde fare | Ekrandaki düğmeler fareyle tıklanabilir. Kontrol pedi fareyle de çalışır. M1-T1'in seçimi: Ped farenin sol tuşunu kendisi işler (bkz. 0005). | Kabul |
| K15 | Ek tuşlar (GDD §3.2 yalnızca Z/X/C diyor) | Klavyede UNDERTALE/DELTARUNE alışkanlığıyla ek tuşlar da çalışır: Enter = Onay, Shift = Geri, Ctrl = Menü. Ekrandaki pedde yalnızca Z/X/C görünür. | Kabul (değiştirilebilir) |

## GDD tutarlılık kontrolü (M0-T2)
GDD §9'daki bütün örnek tablolar (normal canavar, boss, saldırı barı uç değerleri, EXP, ödül örnekleri, dükkân, labirent) formüllerle **birebir tutarlı**: 23 test ve 297 doğrulama geçti. Tek ayrıntı: §7.7'de 3, 5, 7 ve 9. kademelerin "Sandık" aralığı bir boss katını da kapsıyor (11, 22, 33, 44); boss katlarında sandık olmadığı için bunun oyuna bir etkisi yok.
