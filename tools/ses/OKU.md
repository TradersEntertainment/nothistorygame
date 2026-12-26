# tools/ses: bütün oyunu doğal sesle okutma hattı

Sözleri tek tek değil, **sahne sahne karşılıklı sohbet** olarak okutur (ElevenLabs v4 diyalog), her sözü yazıya geri çevirip
metinle karşılaştırır, oyunun seviyesine getirir, dudak çizelgesini çıkarır ve oyuna koyar. Yeni bir oyunda da aynı sırayla kullanılır.

Anahtar yalnız `ELEVENLABS_API_KEY` ortam değişkeninden okunur; hiçbir dosyaya yazılmaz.

| Sıra | Araç | Ne yapar |
|---|---|---|
| 1 | `sahne_cikar.py` | Bölüm betiklerinden sözleri oynanış sırasıyla çıkarır → `sahneler.json` |
| 2 | `metin/yN.json` | Yazarın sayfası: `k` anahtar, `t` okuma yönergesi (`[whispers]` gibi), `tr`/`en` doğallaşmış söz (değiştiyse) |
| 3 | `uretim.py uret hepsi` | Sahne sahne üretir; kaldığı yerden sürer, biten sahne yeniden ödenmez. `KIM` tablosu haritadaki yanlış konuşanı düzeltir |
| 4 | `dinle.py`, `kenar.py` | Yazıya geri çevirir; yanlış okunanı ve ucu komşusuna kayanı bulur |
| 5 | `onar.py` | Kusurluları komşularıyla yeniden okutur, en iyisini koyar |
| 6 | `bitir.py` | Yapay duraklamayı kısaltır, hızı kişinin hızına yaklaştırır, eski kaydın seviyesine getirir, dudak çizelgesini çıkarır |
| 7 | `uygula_hepsi.sh` | Altyazı, ses, dudak çizelgesi ve ses haritasını birlikte oyuna koyar |

Tek söz değişecekse: `soz_degis.py` → `onar.py ANAHTAR` → `DEVAM=1 bitir.py "^ANAHTAR[.]"` → altyazı ve `uygula.py`.

**Başka dil:** hepsinin başına `DIL=en` yazılır (kadro `docs/voice/cast_en.json`, eksik kişiler `en_yok.json`; önce `DIL=en olc.py`). Sesler sahibinin onayladığı yöntemdir (26 Aralık 2026).

**Oyunda denetim:** `ses_denet.sh <bölüm>` bölümü gerçek hızda oynatır, `ses_ozet.py` kesilen sözü ve sözler arası beklemeyi yazar.

Ölçüler (26 Aralık 2026, Türkçe): 5.817 söz 30 dakikada, söz harfi başına yaklaşık 0,5 kredi; ilk okumada kusurlu çıkan söz binde 7.
Yollar `C:/oyun/ses` klasörüne göredir. `kok/` (hizala.py, voice_gen.py) deponun `tools/agiz` ve `tools` klasöründen kopyalanır.
