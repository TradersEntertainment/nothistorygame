# KUM HAVUZU D0 özeti (30 Kasım 2026, 0.99.132)

D0'ın dört işi: asker başarım sondası, varlık envanteri, bölüm × dünya matrisi, davranış envanteri.

## 1. Asker başarım sondası

- **Sahne:** `scenes/kum/asker_olcum.tscn` (`scripts/kum/asker_olcum.gd`). Gizli menüde (başlıkta "yarat") "Kum Havuzu ·
  Asker ölçümü" kartı.
- **Kurulum:** düz ovada iki ordu, 10 × 10'luk bölükler. Dört çizim yolu:
  - tam karakter;
  - donmuş kopya (`Crowd`);
  - poz değiştiren (`PoseCrew`);
  - dört karelik koşu (her kare dönüşüm yazılır).
- **Seçenekler:** 250 / 500 / 1000 / 2000 asker; tepeden ya da göz hizası; gölge, dış hat ve "Yürüt" anahtarları.
- **"Hepsini ölç":** 32 hücre (4 kip × 4 sayı × 2 kamera), her biri 2 sn oturma + 6 sn ölçüm. Tablo:
  - ekranda gösterilir;
  - `user://kum_olcum.txt` dosyasına yazılır;
  - panoya kopyalanır.
- **Test:** `--autotest` her kipi 250 ve 1000 kişiyle kurar; sayı tutmalı, NaN olmamalı. `tests/run_tests.sh` parça 2'de koşar.
  - `kare=KLASÖR` her kip için iki kamera karesi alır.
  - `arayuz=yok` paneli gizler.
  - `hepsi=hizli` "Hepsini ölç" yolunu kısa sürelerle sınar.

### Kapta ölçülenler

Ortam: xvfb, Uyumluluk (OpenGL) çizicisi, yazılımla çizim. FPS anlamsız, yalnız sahibinin makinesinde ölçülür. Çizim çağrısı ve üçgen ekran kartından bağımsızdır.

**1000 asker, 1280×720:**

| Kip | Kamera | Çizim çağrısı | Görünen üçgen (milyon) | Düğüm | Kurulum (sn) |
|---|---|---|---|---|---|
| tam | tepeden | 59 108 | 36,5 | 45 053 | 16,0 |
| tam | göz | 33 196 | 25,4 | 45 053 | 16,0 |
| donuk | tepeden | 72 | 3,2 | 77 | 0,06 |
| donuk | göz | 66 | 2,8 | 77 | 0,06 |
| poz | tepeden | 136 | 3,4 | 106 | 0,18 |
| poz | göz | 100 | 3,4 | 106 | 0,18 |
| koşu | tepeden | 156 | 4,3 | 83 | 0,13 |
| koşu | göz | 156 | 6,4 | 83 | 0,13 |

**İşlemci (başsız, 250 asker, kare başına betik süresi):**

| Kip | İşlem süresi |
|---|---|
| tam | ≈ 28 ms (asker başına ≈ 0,11 ms; 1000 askerde ≈ 110 ms) |
| donuk / poz / koşu | 1–4,5 ms |

**Sonuçlar:**
- Tam karakter pahalı: asker başına ≈ 59 çizim çağrısı, ≈ 45 düğüm ve ≈ 0,11 ms betik süresi. Kum havuzunda yalnız kameraya en yakın N asker tam olabilir. N, sahibinin ölçümünden gelir: tahmin 50–150.
- MultiMesh yolları 1000 askeri 66–156 çizim çağrısıyla çiziyor. Asıl yük üçgen sayısı: pişmiş asker en ayrıntılı katmanda ≈ 20 bin üçgen. G-model'in asker hedefi 1,5–3 bin üçgen; bu, aynı görünüşle 5–10 kat az üçgen demek.
- Koşan kip (D2'nin çizim yolu), dönüşümleri her kare yeniden yazdığı hâlde 1000 askerde ≈ 4,5 ms işlem süresinde kalıyor.
- Uyumluluk çizicisinde binlerce tam karakterde "global shader instance" sınırı aşılıyor (`Kumas` kumaş değişkenleri). Forward+ çizicisinde sınır çok daha yüksek.

## 2. Envanterler

- `VARLIK_ENVANTERI.md`: v2 kataloğu (145 kayıt) + katalog dışı kurucular, dört sınıf, D1 için ilk 15 varlık önerisi.
- `BOLUM_MATRISI.md`: 63 bölüm dosyası × birincil dünya, sabit konum / await sayıları, düzey adayı, pilot adayları.
- `DAVRANIS_ENVANTERI.md`: davranış döngüleri, dövüş, kalabalık katmanları, Rig pozları/işleri, D2 eksikleri.

## 3. Sahibine sorulan D0 kararları (varsayılanlar parantezde)

1. Sabit harita İstanbul v2 mi? (evet)
2. İç mekânlar (Büro, sokaklar, Edirne, otağ, lağım) ayrı set mi? (evet, kapıyla bağlı)
3. İlk pilot taşıma bölümü (28o)
4. Kum havuzu ana menüye D3'ten sonra mı? (evet)
5. İlk beş model örneği: kule, ev, çadır, top, asker? (evet)
