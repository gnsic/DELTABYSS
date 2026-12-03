# 0005 — Girdi eylemleri ve ekran kontrol pedi

- **Durum:** Kabul edildi
- **Tarih:** 2026-12-03
- **İlgili:** GDD §3.1, §3.2, §11; kararlar K12, K14, K15; görev M1-T1

## Bağlam
GDD §3, sağ alt köşede hem masaüstünde hem mobilde kullanılan küçük bir kontrol arayüzü tanımlar: oklar, Onay (Z), Geri (X) ve Menü (C). Telefonda oyunu oynamanın tek yolu bu ped. Oyun kodu yalnızca eylemleri dinlemeli (CLAUDE.md §4). K14 farenin pedde nasıl çalışacağını, K12 ise savaşta çapraz hareketin ayrıntısını bu göreve bırakmıştı.

## Karar

### Eylemler ve tuşlar
| Eylem | Tuşlar | Savaşta |
|---|---|---|
| `move_forward` | ↑ | kalp yukarı |
| `move_back` | ↓ | kalp aşağı |
| `turn_left` | ← | kalp sola |
| `turn_right` | → | kalp sağa |
| `confirm` | Z, Enter, Numpad Enter | |
| `cancel` | X, Shift (sol/sağ) | |
| `menu` | C, Ctrl (sol/sağ) | |

- Tuşlar **fiziksel konumla** bağlanır: Hangi klavye düzeni kullanılırsa kullanılsın, tuş Z'nin yerindeki tuştur. Numpad Enter, Enter'ın eşi olarak eklendi.
- Adlar `InputActions` sınıfında tutulur (`scripts/input/input_actions.gd`).
- Godot'un `ui_*` eylemleri değişmedi; ped onları tetiklemez. Menüler de bu 7 eylemi dinler.

### Ped düzeni (640×480 piksel)
- Ok pedi 144×144 px boyutundadır (kollar 48 px) ve sağ alt köşeden 8 px içeridedir; merkezi (560, 400).
- Z/X/C, okların solunda dikey bir sütundaki 44 px'lik dairelerdir; yukarıdan aşağı C, X, Z.
- Dokunma alanları çizimden 3 px büyüktür. En küçük dokunma alanı 50×50 px (40×40 kuralı).
- Pedin alanı x ≥ 433, y ≥ 325. Bu alana oyun düğmesi konmaz; savaş kutusu ve 400 px'lik saldırı barı bu alanın dışına yerleşir.
- Bütün ölçüler `ControlPadLogic` sabitlerindedir; ayar tek yerden yapılır. Bunlar GDD §9 değerleri olmadığı için `Balance` içinde değildir.

### Davranış
- Her parmak (ve fare) ilk dokunduğu yere bağlanır. Ped dışında başlayan bir dokunuş, sonradan pedin üstüne kaysa da yok sayılır.
- Z/X/C, parmak kalkana kadar basılı kalır.
- Ok pedi bir oyun kolu gibi çalışır. Yön, merkeze göre açıyla belirlenir ve ped dışına taşınca da korunur. Merkezde 12 px'lik bir ölü bölge vardır.
- **4 yön** (varsayılan; keşif ve menüler): Büyük eksen kazanır; tam 45°'de dikey eksen.
- **8 yön** (kullanıcı kararı; yalnızca savaşta): `diagonals_enabled = true` iken 45°'lik köşe dilimleri iki yön birden verir. Savaş kodu bunu düşman turunda açar, bitince kapatır.
- Aynı eylemi birden çok kaynak tutabilir (iki parmak, fare ve parmak, klavye ve ped). Eylem, sonuncusu da bırakınca bırakılır. Klavye ile ped arasında bunu Godot 4.7'nin kaynak başına takibi sağlar; testlerle doğrulandı.
- Pencere odağı kaybedince, ped gizlenince ya da sahneden çıkınca bütün eylemler bırakılır.
- Ped tekrar (echo) olayı üretmez. Basılı tutunca tekrarlanması gereken bir davranış (ör. menüde kaydırma) `Input.is_action_pressed` ve kendi zamanlayıcısıyla yazılır; böylece klavyede de pedde de aynı çalışır.

### Fare (K14'ün seçimi)
Ped farenin sol tuşunu kendisi işler ve dokunmayla aynı kuralları uygular. Godot'un dokunmadan ürettiği fare kopyaları (`InputEvent.DEVICE_ID_EMULATION`) yok sayılır, böylece bir dokunuş iki kez sayılmaz. `emulate_touch_from_mouse` ayarı açılmadı.

### Teknik yapı
- `ControlPad` autoload'u (`scenes/ui/control_pad.tscn`) 100. katmandaki bir CanvasLayer'dır. Her ekranda, masaüstünde de görünür (GDD §3.1).
- Ped, olayları `Input.parse_input_event(InputEventAction)` ile gönderir. Bu olaylar hem `Input.is_action_pressed` ile hem de `_input` / `_unhandled_input` içinde görülür.
- Kurallar sahnesiz test edilen `ControlPadLogic` sınıfındadır (`scripts/input/control_pad_logic.gd`). Sahne yalnızca çizer ve olayları iletir.
- Script'ler autoload'a global adla (`ControlPad.x`) erişmez. `--check-only` derlemesi autoload adlarını tanımadığı için bunun yerine `get_node(^"/root/ControlPad")` sonucu `preload(...)` edilen script tipine dönüştürülür.
- Girdi test ekranı (`scenes/debug/input_test.tscn`) M1-T3'e kadar ana sahnedir. M0'daki boot ekranı kaldırıldı; derleme etiketi ve "Resmî değildir" satırı test ekranına taşındı.

## Sonuçlar
- Pedin yeri ve boyutu telefonda denendikten sonra `ControlPadLogic` sabitleriyle ayarlanabilir (M11-T2).
- 4:3 oyun alanı yatay telefonda iki yanda siyah boşluk bırakır. Ped telefonun kenarında değil, oyun alanının köşesindedir. Başparmağa uzak gelirse M11-T2'de ele alınır; pedi bu boşluğa taşımak GDD §3.1 ve §11'de değişiklik gerektirir.
- Godot, dokunmadan yalnızca ilk parmak için fare olayı üretir. Bu yüzden ped basılıyken ikinci parmakla ekrandaki bir Godot `Button`'una basılamayabilir. M5-T1'de Attack/Items düğmeleri tasarlanırken bu göz önünde tutulmalı.
- Ekrandaki Godot düğmelerinde klavye odağı kapatılmalı (`focus_mode = FOCUS_NONE`); aksi hâlde Enter hem düğmeyi hem `confirm` eylemini tetikler.
