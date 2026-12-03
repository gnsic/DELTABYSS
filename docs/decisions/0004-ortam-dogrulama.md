# 0004 — Bulut ortamı doğrulaması

- **Durum:** Kabul edildi
- **Tarih:** 2026-12-03
- **İlgili:** docs/WORKFLOW.md A.4 ve A.6, CLAUDE.md §2–3, karar 0001

## Bağlam
Geliştirmenin tamamı Claude Code bulut oturumlarında yapılıyor (karar 0002). Oyun görevlerine başlamadan önce CLAUDE.md'deki araçların bulut ortamında gerçekten çalışıp çalışmadığı bir kez denendi: Godot kurulumu, tam doğrulama, CI'ı okuma, web derlemesi ve ekran görüntüsü.

Ortam: kişisel "DELTABYSS" bulut ortamı. Ubuntu 24.04, 4 çekirdek, 15 GB bellek, Python 3.13, Node 22. Doğrulanan commit: `3fd32e6` (`main`).

## Sonuç özeti

| # | Adım | Sonuç | Süre |
|---|---|---|---|
| 1 | Oturum başında Godot kurulumu ve `tools/godot.sh --headless --version` | ✅ | anında |
| 2 | `tools/ci_check.sh` | ✅ ALL CHECKS PASSED | ~10 sn |
| 3 | CI'ı `gh api` ile okuma (çalıştırma, iş, log) | ✅ | — |
| 4a | `tools/export_web.sh` | ✅ 39 MB derleme | ~9 sn |
| 4b | `python3 tools/web_screenshot.py` | ❌ olduğu gibi çalışmadı; bir paket kurulunca ✅ | ~10 sn |

### 1) Godot
Oturum başındaki mesaj (SessionStart hook'u):
```
Godot 4.7.2-stable hazır (tools/godot.sh). Doğrulama komutu: tools/ci_check.sh
```
```
$ tools/godot.sh --headless --version
4.7.2.stable.official.ed1daf0bf
```
İki indirme kaynağı da erişilebilir durumda: resmî `godotengine/godot` release'i ve bu deponun `godot-4.7.2-stable` aynası. İkisi de ilk 1 KB indirilerek denendi ve HTTP 206 döndü. Web şablonları ilk derlemede aynadan indi (20 MB).

Not: Adresler `curl -I` (HEAD isteği) ile yoklanınca ayna 401 döndürüyor. Bu sonuç yanıltıcıdır, çünkü gerçek indirme (GET) çalışıyor. Erişimi `curl -r 0-1023` ile test edin.

### 2) `tools/ci_check.sh`
```
1/5 import ................ ok
2/5 derleme kontrolü ...... 3 script, 0 hata
3/5 GUT ................... 23 test, 23 geçti, 297 doğrulama (junit: tests=23 failures=0 errors=0)
4/5 duman testi (120 kare)  ok
5/5 depo düzeni ........... ok
ALL CHECKS PASSED (çıkış kodu 0, ~10 sn)
```

### 3) CI okuma
`gh api "repos/{owner}/{repo}/actions/runs?per_page=3"` çalıştı; `{owner}/{repo}` kendiliğinden `gnsic/DELTABYSS` oldu. Toplam 18 çalıştırma vardı. Son üçü:

| Çalıştırma | İş akışı | Olay | Dal | Sonuç |
|---|---|---|---|---|
| 47158068564 | pages build and deployment | dynamic | gh-pages | success |
| 47158012464 | pages build and deployment | dynamic | gh-pages | cancelled |
| 47157946666 | Web | pull_request | fix/m0-gozden-gecirme | success |

CLAUDE.md §3'teki hata ayıklama zinciri de çalışıyor. Son `CI` çalıştırmasının (47157943822, `main`) işleri `.../runs/<id>/jobs` ile okundu: `test` işi success. Ardından `.../jobs/<job_id>/logs` 227 satırlık logu indirdi ve logda "ALL CHECKS PASSED" görüldü.

### 4) Web derlemesi ve ekran görüntüsü
- `tools/export_web.sh "ortam-dogrulama · ..."` → `build/web/` (39 MB, çoğu `index.wasm`). `project.godot` geri yüklendi ve depo temiz kaldı.
- `python3 tools/web_screenshot.py --wait 8 --out reports/shot.png` **çalışmadı** (çıkış kodu 3):
  ```
  playwright is not installed: pip install playwright
  ```
  **Neden:** Bulut imajında Playwright yalnızca Node.js için kurulu (1.63.0). Chromium da hazır: `/usr/bin/google-chrome` → `/opt/pw-browsers/chromium` (Chrome for Testing 158). Betik ise Python'daki `playwright` paketini istiyor ve bu paket imajda yok.
- **Oturum içi çözüm (~2 sn):** Node'daki sürümle aynı Python paketini kurmak:
  ```
  python3 -m pip install "playwright==$(node -p "require('playwright/package.json').version")"
  ```
  Tarayıcı indirmeye gerek yok. `playwright install` çalıştırılmamalı.
- Kurulumdan sonra araç çalıştı (çıkış kodu 0). Godot web'de WebGL 2 (Compatibility) ve tek iş parçacığıyla açıldı. Konsolda hata yoktu; yalnızca ekran görüntüsü alınırken çıkan, zararsız "GPU stall due to ReadPixels" uyarıları vardı. `--keys`, `--tap` ve `--hold` seçenekleri de hatasız çalıştı.
- Görüntü incelendi: 4:3 oyun alanı yatay telefon ekranında ortalanmış. Başlık, Türkçe karakterler, dönen kare (ana döngü çalışıyor), derleme etiketi ve "Resmî değildir" satırı doğru görünüyor.

## Bulgular ve önerilen çözümler
1. **Python Playwright eksik (adım 4b).** Kalıcı çözüm olarak bu oturumda ortama, paketi kuran bir kurulum betiği eklenmesi önerildi. Kullanıcı bunu onaylamadı. Bu yüzden ekran görüntüsü gereken her oturum paketi yukarıdaki komutla kendisi kurar. Bu ders CLAUDE.md §7'ye eklendi.
2. **Ağ erişimi "Full" (sınırsız).** WORKFLOW.md A.4, "Limited" seviyesini ve "Allow package managers" seçeneğinin açık kalmasını öneriyor. Şu anda her şey çalışıyor, ama Limited daha güvenli. Belgelere göre (code.claude.com/docs/en/cloud-environments) Limited'ın varsayılan listesinde gereken adresler var: `github.com`, `api.github.com`, `release-assets.githubusercontent.com` (resmî Godot ve ayna indirmeleri buraya yönleniyor), `pypi.org` ve `files.pythonhosted.org`. Bu durum Limited modda canlı olarak denenmedi.
   **Öneri:** WORKFLOW.md A.4'teki ortam ayarlarından Network access → **Limited** seçilsin; "Allow package managers" işaretli kalsın. Geçişten sonraki ilk oturumda Claude, oturum başındaki Godot mesajını kontrol eder. "UYARI: Godot ... kurulamadı" görülürse CLAUDE.md'deki "Godot kurulamazsa" adımları uygulanır.

## Karar
- Ortam, CLAUDE.md'deki iş akışına uygun. Oyun görevlerine başlanabilir.
- Ekran görüntüsü gereken oturum, Python `playwright` paketi eksikse onu Node'daki Playwright ile aynı sürümde kurar (bugün 1.63.0). Tarayıcı ayrıca kurulmaz.
- İndirme erişimi test edilirken HEAD isteği değil, küçük bir GET (`curl -r 0-1023`) kullanılır.

## Sonuçlar
- Ekran görüntüsü alan her yeni oturuma ~2 sn'lik bir kurulum adımı eklenir.
- Godot sürümü yükseltilirse (karar 0001) ya da ağ ayarı değişirse bu doğrulama tekrarlanır: WORKFLOW.md'deki 1 numaralı şablon.
- Bulut imajındaki Node Playwright sürümü değişebilir. Python paketi her zaman o sürüme eşitlenir; yukarıdaki komut bunu kendiliğinden yapar.
