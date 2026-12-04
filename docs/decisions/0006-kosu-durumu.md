# 0006 — Koşu durumu (RunState) ve EXP kuralı

- **Durum:** Kabul edildi. K1 kullanıcı kararıdır; "Varsayılanlar" bölümündeki maddeler değiştirilebilir.
- **Tarih:** 2026-12-04
- **İlgili:** GDD §5.5, §7.1–§7.5, §9.2, §9.7, §9.8; karar K1 (0003); görev M1-T2

## Bağlam
M1-T2, bir koşunun bütün durumunu sahneden bağımsız tek bir sınıfta istiyordu: kat, LV, HP, maks. HP, ATK/DEF (ekipman dahil), altın, EXP ve envanter. GDD §9.2'deki "bir sonraki seviye için gereken EXP = 10 × LV²" kuralı iki türlü okunabiliyordu (K1). GDD, envanterin ve kuşanılan ekipmanın nasıl tutulacağını ayrıntılı olarak tanımlamıyor.

## Karar

### EXP (K1, kullanıcı kararı)
Seviye atlayınca EXP sayacı sıfırlanır ve artan EXP bir sonraki seviyeye aktarılır. 10 × LV², o seviyeden bir sonrakine geçmek için toplanması gereken miktardır.
- Örnek: LV 1'de 55 EXP kazanılırsa 10 + 40 harcanır, LV 3'e geçilir ve sayaçta 5 kalır.
- Tek ödülle birden çok seviye atlanabilir.
- LV 1'den 30'a toplam 85 550 EXP gerekir.

### Durum
- `RunState` (`scripts/run/run_state.gd`) şunları saklar: kat, LV, HP, altın, EXP sayacı, envanter, kuşanılmış kılıç ve zırh.
- Maks. HP, ATK ve DEF saklanmaz. Her seferinde seviyeden ve ekipmandan `Balance` ile hesaplanır; böylece GDD §9'daki değerlerle çelişemez.
- Eşya, `Item` sınıfıdır (`scripts/run/item.gd`): T kademesinde bir kılıç ya da zırh, veya bir boyda yiyecek. Eşya adları M8-T1'de eklenir.
- Değişken adları `floor_number` ve `exp_points`'tir, çünkü `floor` ve `exp` GDScript'in hazır fonksiyonlarıdır. `Balance` de aynı adları kullanıyor.

### Varsayılanlar (GDD'de yok; değiştirilebilir)
1. Kuşanılan ekipman envanter listesinden çıkar ve kendi yuvasında durur. Ekipman değiştirilince eskisi, yenisinin listedeki yerine geçer; liste kaymaz.
2. Yeni bulunan ya da satın alınan ekipman kendiliğinden kuşanılmaz (GDD §7.2).
3. "Çıkar" (hiçbir şey kuşanmama) eylemi yok. Ekipmanın bir dezavantajı olmadığı için gerek görülmedi.
4. Can tamken de yiyecek yenebilir: Yiyecek harcanır, can artmaz. Arayüz isterse oyuncuyu uyarır (M5-T3, M8-T2).
5. LV 30'da gelen EXP birikmez; sayaç 0 kalır. K1 ile bu seviyeye pratikte ulaşılmıyor (son boss'a ~LV 16–18 ile gelinir).
6. Seviye atlamak mevcut canı yalnızca 10 artırır, tam iyileştirmez (GDD §9.2).

### Kurallar
- Kural dışı bir çağrı (negatif miktar, kılıcı yemeye çalışmak, olmayan bir sıra numarası) programlama hatasıdır ve `assert` ile durur. Oyuncunun yol açabileceği bir ret ise dönüş değeriyle bildirilir: Altın yetmezse `spend_gold` false döner ve hiçbir şey değişmez.
- `RunState` rastgelelik kullanmaz, sinyal yaymaz ve kayıt tutmaz.

## Sonuçlar
- Game Over'da `reset()` çağrılır (M7-T3). M1-T3'te `RunState`'i sahneler arasında taşıyacak bir yer (ör. bir autoload) gerekecek.
- Arayüz, değişiklikleri sinyal yerine dönüş değerlerinden öğrenir: `add_exp` atlanan seviye sayısını döndürür (M7-T1'deki bildirim için), `eat` ve `heal` iyileşen can miktarını döndürür. Bir ekran sinyale ihtiyaç duyarsa o görev ekler.
- Kayıt (K9, M11-T3) gelirse `RunState`'e `to_dict()` / `from_dict()` eklenir. Durum yalnızca düz değerlerden oluştuğu için bu kolaydır.
- K1 değişirse yalnızca `RunState.add_exp` ve testlerdeki birkaç beklenen değer değişir.
