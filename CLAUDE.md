# DELTABYSS — Claude Code çalışma kuralları

DELTARUNE evreninde geçen, ızgara tabanlı birinci şahıs zindan keşif oyunu (ticari olmayan hayran yapımı).
Motor: **Godot 4.7.2** (`tools/GODOT_VERSION`), **GDScript**, Compatibility renderer, 640×480 (4:3), yatay ekran.

| Ne | Nerede |
|---|---|
| Tasarımın tek doğruluk kaynağı | `docs/GDD.md` (bölüm numaralarıyla atıf yap: "GDD §5.3") |
| Tüm sayılar ve formüller (GDD §9) | `scripts/core/balance.gd` (`Balance` sınıfı) |
| Oyundaki bütün metinler (yalnızca İngilizce) | `text/texts.csv` (karar 0008) |
| Görev listesi ve sıra | `docs/ROADMAP.md` |
| Verilmiş kararlar, GDD yorumları | `docs/decisions/` (dosya başına bir karar) |
| Kullanıcının çalışma rehberi | `docs/WORKFLOW.md` |

## 1. Kullanıcı ve ortam: önce bunu oku

- Kullanıcının **bilgisayarı yok**. Yalnızca Android telefondaki Claude uygulamasından yazıyor. Oyunu yalnızca **PR önizlemesinde**, telefon tarayıcısında görebiliyor.
- Bu yüzden kullanıcıdan komut çalıştırmasını, Godot editörünü açmasını ya da dosya düzenlemesini **isteme**. Doğrulamayı sen yaparsın.
- Kullanıcıya **Türkçe**, kısa ve jargonsuz yaz. PR başlığı ve açıklaması Türkçe olsun. Kod, tanımlayıcılar ve kod yorumları İngilizce olsun.
- GDD'de belirsiz bir nokta varsa önce `docs/decisions/` içine bak. Orada da yoksa en makul yorumu seç, yeni bir karar dosyası yaz ve PR'da belirt. Yalnızca geri alınması zor ya da oyunun hissini belirleyen kararlarda **dur ve sor**.

## 2. Her görevde iş akışı (bir oturum = bir görev = bir PR)

1. Şunları oku: bu dosya, ilgili ROADMAP görevi, görevin atıf yaptığı GDD bölümleri, `docs/decisions/`.
2. Görev büyükse ya da kullanıcı "önce plan" dediyse bir plan sun ve onay bekle. Planda değişecek dosyalar, testler ve riskler yer alsın.
3. **Önce test, sonra kod.** Saf mantık için `tests/unit/` altına GUT testi yaz. Beklenen değerleri GDD'den al.
4. `tools/ci_check.sh` yeşil olana kadar düzelt. **Kırmızıyken PR açma.**
5. Görsel ya da arayüz değişikliğinde `tools/export_web.sh` ve `python3 tools/web_screenshot.py ...` ile ekran görüntüsü al ve kendin incele. Araç bu oturumda çalışmazsa bunu PR'da yaz.
6. Küçük ve anlamlı commit'ler at. Commit mesajları İngilizce olsun. Push et ve PR aç: başlık `[M2-T1] Kısa Türkçe başlık`, gövde `.github/pull_request_template.md` biçiminde.
7. PR gövdesindeki **"Nasıl test edilir (telefonda)"** adımları somut olsun: hangi düğmeye dokunulacak, ne görülmeli. Önizleme bağlantısını bot ayrı bir yorumda verir.
8. `docs/ROADMAP.md` dosyasını **değiştirme**; bunu yalnızca "ROADMAP senkronu" görevi yapar. Paralel PR'lar bu dosyada çakışır. Yeni kararlar `docs/decisions/NNNN-kisa-ad.md` dosyasına yazılır.
9. Bitirirken kalıcı bir ders öğrendiysen bu dosyaya en fazla 3 satır ekle.

## 3. Komutlar

```bash
tools/ci_check.sh                       # TAM doğrulama (CI ile aynı): import, derleme, GUT, duman testi
tools/godot.sh --headless --path . ...  # sabitlenmiş Godot (yoksa kendisi kurar)
tools/export_web.sh "etiket"            # build/web/ içine web derlemesi
python3 tools/web_screenshot.py --wait 8 --keys ArrowUp,z --tap 600,440 --hold ArrowLeft:1.5 --out reports/shot.png
```

- `ci_check.sh` bugün ~15 sn sürüyor, ama ilk çalıştırmada Godot indirildiği için uzayabilir. Bash aracında uzun bir zaman aşımı ver (ör. 600000 ms).
- Tek test dosyası: `tools/godot.sh --headless --path . -s res://addons/gut/gut_cmdln.gd -gselect=test_x`. Tek bir test fonksiyonu için sonuna `-gunit_test_name=test_adi` ekle. `-gtest=` kullanma: `.gutconfig.json` tüm `tests/` klasörünü de eklediği için bütün testleri çalıştırır.
- CI sonucunu oku (REST çalışır; `gh pr` ve `gh issue` GraphQL kullandığı için bulutta 403 verebilir):
  `gh api "repos/{owner}/{repo}/actions/runs?branch=<dal>&per_page=5"`, ardından `gh api repos/{owner}/{repo}/actions/runs/<id>/jobs` ve `gh api repos/{owner}/{repo}/actions/jobs/<job_id>/logs`
- GUT hiç test bulamazsa da 0 koduyla çıkar. `ci_check.sh` bunu JUnit raporundan yakalar (`tests=0` → FAIL). Testleri başka yoldan çalıştırırsan bunu unutma.

### Godot kurulamazsa

Normalde oturum başındaki hook Godot'u kurar. Hook çalışmasa bile `tools/godot.sh` ilk çağrıda kurulumu kendisi yapar. Oturum başında bir `UYARI: Godot ... kurulamadı` iletisi gördüysen ya da `tools/godot.sh` hata verdiyse:
1. `tools/setup_godot.sh` komutunu çalıştır ve hatayı oku. Betik önce resmî GitHub release'ini, sonra bu deponun `godot-<sürüm>` release'ini (ayna) dener ve indirilen dosyayı SHA-512 ile doğrular.
2. Ayna release'i yoksa (ör. Godot sürümü yeni yükseltildiyse) kullanıcıya şunu söyle: "GitHub → Actions → Mirror Godot → Run workflow'u bir kez çalıştır." Ayna varsa ve yine de indirilemiyorsa sorun ağ ayarındadır; hata satırını kullanıcıya göster.
3. Bu sırada kodu yazmaya devam et ve push et. Doğrulamayı CI'dan oku (yukarıdaki `gh api` komutları). PR'da testleri yerelde değil CI'da koştuğunu açıkça yaz. Testleri **sessizce atlama**.

## 4. Kodlama kuralları

**Godot 4 / GDScript 2.0. Godot 3 API'si yasak:**

| Kullanma (Godot 3) | Kullan (Godot 4) |
|---|---|
| `yield(...)` | `await sinyal` |
| `export var`, `onready var`, `tool` | `@export`, `@onready`, `@tool` |
| `KinematicBody2D`, `Spatial` | `CharacterBody2D`, `Node3D` |
| `instance()` | `instantiate()` |
| `connect("sig", obj, "m")` | `sig.connect(callable)` |
| `rand_range`, `randi() % n` | `RandomNumberGenerator` ile `randf_range` / `randi_range` |
| `File`, `Directory` | `FileAccess`, `DirAccess` |
| `Tween.new()` / `interpolate_property` | `create_tween().tween_property(...)` |
| `PoolStringArray` | `PackedStringArray` |
| `deg2rad`, `stepify` | `deg_to_rad`, `snapped` |

- **Statik tipleme zorunlu:** `var x: int`, `func f(a: int) -> void`, `:=`.
- **Mantığı sahneden ayır:** Kurallar `RefCounted` sınıflarında yaşar (`scripts/<alan>/`) ve sahnesiz test edilir. Sahne script'leri yalnızca gösterir ve girdiyi iletir.
- **Sayılar yalnızca `Balance`'tan gelir.** Bir formülü başka bir yere kopyalama. GDD ile çelişen bir test görürsen beklenen değeri değiştirerek "geçirme"; dur ve kullanıcıya sor.
- **Metinler yalnızca `text/texts.csv`'den gelir; oyun yalnızca İngilizcedir (K6).** Ekrandaki her yazı için ekranın grubuna bir satır ekle ve kodda `tr("ANAHTAR")` kullan. Değişen kısımları `{ad}` olarak yaz ve `.format({...})` ile doldur (karar 0008).
- **Rastgelelik:** Her zaman tohumlanabilir (seed) bir `RandomNumberGenerator` kullan, parametre olarak geçir. Testlerde sabit tohum kullan.
- **Klasörler:** `scenes/<alan>/` (sahne + script'i), `scripts/<alan>/` (saf mantık), `tests/unit/test_<ad>.gd`, `assets/` (son varlıklar), `assets_inbox/` (kullanıcının yüklediği ham dosyalar).
- **.tscn dosyalarını elle yazarken:** Sahneleri küçük tut, alt düğümleri kodda kur. `ext_resource` satırlarına **uid uydurma**; yalnızca `path=` kullan. Aynı `.tscn` dosyasına aynı anda tek bir PR dokunsun.
- **.uid ve .import:** Yeni bir `.gd` dosyası ya da varlık ekleyince `ci_check.sh` (import) bu dosyaları üretir. **Onları da commit et.** `.godot/` klasörü commit edilmez.
- **Girdi:** Oyun kodu tuşları değil, yalnızca InputMap **eylemlerini** dinler (M1-T1'de tanımlanır). Klavye, fare ve dokunmatik aynı eylemleri tetikler. GDD §3'teki tuşlar şunlar: oklar, Onay = Z, Geri = X, Menü = C.
- **Dokunmatik:** Dokunma hedefleri 640×480 koordinatında en az 40×40 px olsun. Kontrol pedi sağ alt köşededir (GDD §3.1).
- **Performans:** Web ve orta seviye bir telefonda 60 FPS hedeflenir. Gereksiz `_process` ya da her karede bellek ayırma yapma.
- **Web kısıtları:** Thread desteği kapalı derleme kullanılıyor; thread kullanma. Ses ancak kullanıcının ilk dokunuşundan sonra başlayabilir.

## 5. Görseller, ses ve telif

- Sanat ve ses gelene kadar **yer tutucu** kullan: kodla çizilmiş şekiller, düz renkler, kodla üretilmiş basit piksel dokular.
- DELTARUNE ya da UNDERTALE sprite'larını, müziklerini ve logolarını depoya **koyma**, benzerlerini de çizme. Kris, Susie ve Temmie için ad etiketli basit yer tutucular kullan.
- Kullanıcı dosyaları GitHub web arayüzünden `assets_inbox/` klasörüne yükler. Bunu genellikle **yeni bir dala** yapar ve bir PR açar; dosyalar `main` dalında değil, o daldadır. Kullanıcı dalı ya da PR numarasını verince o dalı `git fetch` ile al ve onun üzerinde çalış. Dosyaları `assets/<alan>/` altına taşı, piksel sanatı için içe aktarmayı filtresiz (nearest) ayarla, `docs/ASSETS.md` listesini güncelle ve **aynı PR'a** push et.
- Hata ekran görüntüleri `docs/bugs/` klasörüne, genellikle üzerinde çalıştığın PR'ın dalına yüklenir. Görmek için önce `git pull` yap.
- Oyun ücretsizdir. Başlık ekranında "resmî değildir" uyarısı kalır; "UNDERTALE" logosu ya da resmî adla bir başlık kullanılmaz.
- **Lisans bildirimi zorunludur:** Godot MIT lisanslıdır; oyun, Godot'un ve kullandığı üçüncü taraf bileşenlerin lisans metnini göstermelidir (`Engine.get_license_text()`, `Engine.get_copyright_info()`). Bu metin bir "Lisanslar" ekranında yer alır (ROADMAP M11-T5). Yeni bir font, ses ya da kütüphane eklendiğinde lisansı `docs/ASSETS.md` dosyasına yazılır.

## 6. Paralel çalışma ve çakışmalar

- Aynı anda en fazla 2 oturum çalışsın ve bunlar farklı klasörlere dokunsun (ör. `scripts/maze/` ile `scripts/battle/`).
- `project.godot`, `export_presets.cfg` ve ortak `.tscn` dosyalarını değiştiren görevler sırayla yapılır.
- Taban dal ilerlemişse ve çakışma varsa: `main` dalına rebase et, çakışmayı çöz, `ci_check.sh` çalıştır, push et. Kullanıcı telefondan çakışma çözemez.

## 7. Öğrenilen dersler

<!-- Kalıcı kurallar buraya eklenir (görev başına en fazla 3 satır). -->
- `ResourceLoader.load(...) as GDScript` başarısız bir yükleme sonrasında script'i durdurur. Derleme kontrolü bu yüzden her dosya için `--check-only` ile yapılır.
- `tools/web_screenshot.py` için gereken Python `playwright` paketi bulut imajında yok (yalnızca Node'da var). Eksikse `python3 -m pip install "playwright==$(node -p "require('playwright/package.json').version")"` ile kur (~2 sn). Chromium hazır; `playwright install` çalıştırma (karar 0004).
- İndirme erişimini `curl -I` (HEAD) ile yoklama: bu deponun Godot aynası HEAD isteğine 401 veriyor ama gerçek indirme (GET) çalışıyor. `curl -r 0-1023` kullan.
- `--check-only` autoload adlarını tanımaz: `ControlPad.x` yazmak `ci_check` derleme adımını kırar. `const Pad := preload("res://scenes/ui/control_pad.gd")` ve `get_node(^"/root/ControlPad") as Pad` kullan. Aynı nedenle `const X := SinifAdi` da derlenmez; `preload(...)` kullan.
- Girdi testlerinde ped ya da `Input.parse_input_event` sonrası `Input.flush_buffered_events()` çağır; `after_each` içinde eylemleri `Input.action_release` ile bırak. Çoklu dokunmayı web derlemesinde `web_screenshot.py --touch X,Y+X,Y:SN` ile dene (karar 0005).
- Ekran değiştirmek için `change_scene_*` kullanma; testlerde GUT'un sahnesini değiştirir. Yeni ekranı `GameFlow` ve `scenes/main/main.gd` üzerinden ekle (karar 0007).
- Headless Chrome sesi hiç kilitlemez ve Playwright'ın `page.evaluate` çağrısı kullanıcı hareketi sayılır. Ses kilidini `web_screenshot.py --audio` ile ölç (karar 0007).
- Godot her `.csv` dosyasını çeviri sayar; veri tablolarını `.json`/`.tres` yap. `text/texts.csv` değişince `ci_check` yeni `text/texts.en.translation` üretir; onu da commit et (yoksa temiz checkout'ta içe aktarma hata verir, karar 0008).
- `Array.shuffle()`, `pick_random()` ve `randi()` küresel RNG'yi kullanır; aynı tohumun aynı sonucu vermesi için seçimi geçirilen `rng` ile yap (ör. `Maze._pick`). Testte iki çağrı arasında küresel durumu `seed()` ile değiştirerek denetle (karar 0009).
- Debug çalışmada (testler) `assert`'in metni, koşul doğru olsa da her çağrıda oluşturulur: Sık çağrılan kodda `%` ile biçimlenen metin yerine sabit metin yaz (1,48 → 0,27 µs). Headless Godot GDScript uyarılarını yazdırmaz; yerel değişkenlerin `free`, `start` gibi yöntem adlarını gölgelemediğini elle denetle.
- Temiz checkout'ta tek test koşmadan önce bir kez `tools/godot.sh --headless --path . --import` çalıştır; yoksa `class_name`'ler tanınmaz ve "Identifier ... not declared" hataları çıkar.
- `-gselect` ada göre alt dize eşleşmesi yapar: `-gselect=test_maze`, `test_maze_map_*` dosyalarını da çalıştırır. Tek dosya için uzantıyı da yaz: `-gselect=test_maze.gd`.
