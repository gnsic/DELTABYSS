# 0001 — Teknik temel

- **Durum:** Kabul edildi
- **Tarih:** 2026-12-03
- **İlgili:** GDD §11, görev M0-T1

## Bağlam
Geliştirmenin tamamını Claude Code bulut oturumları yapacak. Kullanıcının bilgisayarı yok; oyunu yalnızca Android telefonunun tarayıcısında test edebilecek.

## Karar
- **Godot 4.7.2-stable** (18 Ağustos 2026) sürümüne sabitlendi; sürüm `tools/GODOT_VERSION` dosyasında. Resmî SHA512-SUMS'tan alınan özetler `tools/GODOT_SHA512` (editör) ve `tools/GODOT_TEMPLATES_SHA512` (export şablonları) dosyalarında; indirilen her resmî dosya bunlarla doğrulanır. Godot 4.8 kararlı sürümü çıksa da DEMO bitene kadar yükseltilmez; yükseltme ayrı bir PR'la yapılır.
- **GDScript** seçildi: C# web'e export edilemiyor. Renderer **Compatibility** (web için WebGL 2 zorunlu).
- Ekran 640×480; `stretch/mode=viewport`, `aspect=keep`, nearest filtre; yatay (sensör yatay).
- Testler **GUT 9.7.1** ile yazılıyor; kütüphane `addons/gut` altında depoda tutuluyor, ağ gerekmez. Tek doğrulama komutu `tools/ci_check.sh`: import, her `.gd` için `--check-only`, GUT (JUnit'te en az 1 test şartıyla) ve 120 karelik duman testi. Bulut oturumu ile CI aynı betiği kullanır.
- **Web derlemesi thread desteği kapalı.** COOP/COEP başlığı gerekmez, GitHub Pages'te çalışır. PWA kapalı, çünkü service worker eski derlemeyi önbellekte tutar.
- **Yayın:** `gh-pages` dalı. Sitenin köküne **yalnızca `main`** gider (JamesIves/github-pages-deploy-action@v4); her PR `pr-preview/pr-N/` altına gider (rossjrw/pr-preview-action@v1) ve PR kapanınca silinir. Pages ayarı: "Deploy from a branch → gh-pages / (root)". Derleme işi yalnızca okuma yetkisiyle çalışır; yazma yetkisi yalnızca yayınlama işindedir.
- **Godot aynası:** Claude Code bulut oturumları, oturuma bağlı olmayan depolardan yapılan indirmelere 403 verebiliyor. Bu yüzden `mirror-godot.yml`, Godot editörünü ve web şablonlarını bu deponun `godot-4.7.2-stable` release'ine kopyalar. `tools/setup_godot.sh` önce resmî kaynağı, sonra aynayı dener.
- Oturum başında `.claude/settings.json` içindeki SessionStart hook'u Godot'u kurar (yalnızca `CLAUDE_CODE_REMOTE=true` olduğunda).
- Derleme etiketi (main/PR, kısa SHA, UTC saat) `application/config/version` ayarına yazılır ve ekranda gösterilir. Böylece telefonda hangi sürümün açık olduğu görülebilir.

## Sonuçlar
- Godot sürümünü yükseltmek için şu dosyalar değişir: `tools/GODOT_VERSION`, `tools/GODOT_SHA512`, `tools/GODOT_TEMPLATES_SHA512`, `project.godot` (`config/features`), `addons/gut` (uyumlu sürüm), bu belge. Ayna iş akışı yeni sürüm için kendiliğinden çalışır.
- GitHub Pages, HTML'yi yaklaşık 10 dakika önbellekte tutar. Eski bir derleme görürsen sayfayı yenile ya da gizli sekmede aç; ekrandaki etiket hangi sürümde olduğunu gösterir.
