# 0002 — Çalışma modeli

- **Durum:** Kabul edildi
- **Tarih:** 2026-12-03

## Bağlam
Kullanıcı yalnızca telefondan çalışıyor. Telefondan birleştirme çakışması çözülemez, uzun oturumlar bağlamı şişirir ve kullanım limitini hızla tüketir.

## Karar
- **Bir oturum = bir görev = bir PR.** Her görev için yeni oturum açılır. Kalıcı bilgi sohbette değil depoda tutulur (CLAUDE.md, docs/decisions/).
- `docs/ROADMAP.md` dosyasını yalnızca ayrı bir "ROADMAP senkronu" oturumu günceller. Kararlar dosya başına bir ADR olarak (`docs/decisions/NNNN-*.md`) yazılır. Böylece paralel PR'lar aynı dosyada çakışmaz.
- En fazla 2 paralel oturum çalışır ve bunlar farklı klasörlere dokunur.
- `main` dalı yalnızca PR ile değişir. PR'ın CI kontrolü yeşil olmalıdır ve kullanıcı önizlemeyi telefonda denedikten sonra birleştirir ("Squash and merge").

## Sonuçlar
ROADMAP'teki onay kutuları birkaç PR geriden gelebilir. Gerçek durum, birleşmiş PR listesidir.
