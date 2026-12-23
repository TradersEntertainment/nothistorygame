# KARAR 3 — hüküm kareleri komşulu sahnede; dumanlı gündüz solgun (22 Aralık 18:55 UTC)

P1, P2, P4, P5, P13 (ve sonradan gelen bütün paketler) için bağlayıcı. Paketler 5–7 turdur 6,5–7,5 arasında dolaşıyor. Karelerinizi tam boy açtım ve ölçtüm; kökün bir bölümü parçada değil, sahnede ve ışıkta.

## 1. Eleştirmene boş çöl gösterilmez
Kuleyi bomboş kum düzlüğünde, arkasında gri bir levhayla puanlatmak parçanın notunu düşürüyor: oyuncu onu hiç öyle görmeyecek. Bundan sonra hüküm kareleri **komşulu sahnede** çekilir. Kalıp hazır: `wip/ist3d-p10:devir/ist3d/p10/arac/komsu.sh` (komşu paketlerin `cikti`sini yalnız kare için `deneme/komsu/`ya alır, git'e girmez, o dallara yazmaz).
- Gök ve su **P8**, toprak ve çakıl **P10**, ot ve ağaç **P9**, kapı ve iki kule **P3** (`wip/ist3d-p3`), dış ve iç sur **P2**, evler **P4**, döşeme ve enkaz **P5**, çadır ve sancak **P11**.
- **P2:** kule + kol, önünde P5 döşemesi ve P10 toprağı, dipte P9 otu, yanda P3 kapısının köşesi. **P4:** iki yanda komşu ev, yerde P5 döşemesi, sokağın ucunda P3 kapısı. **P5:** arkada P4 cephesi ya da P2 suru (düz renkli levha ve kutu görünmez). **P13:** önünde P10 ovası ve hendeği.
- Komşu bir şey bozuksa onu düzeltme, `geri_bildirim.md`'ye yaz. Eleştirmene hangi parçanın sizin olduğu söylenmez; puanı komşu düşürüyorsa kusur listesinden anlaşılır, durum satırına "komşu: P…" diye yaz, kendi parçanın ortak kusuru kalmadıysa o kare için **iki eleştirmenin yalnız senin parçana verdiği puanı** ikinci bir soruyla al ("karedeki kuleye tek başına kaç verirsin?").

## 2. `gunduz_duman` ışığı (P5'in `gun.json`'ı): siyahı kaldırıyor, güneşli taşı ağartıyor
| Kare | parlaklık yüzde 1 / 5 / 50 / 95 (sRGB, 0–255) |
|---|---|
| P2 `tur7_kule_12m` | 95 / 107 / **198** / 217 |
| P2 `tur7_kule_genel` | 113 / 171 / **207** / 215 |
| P3 kapı, 8–8,5 alan kareler | 30–39 / 37–43 / 62–106 / 165–168 |
| P12 Tekfur, açık gündüz | 58 / 76 / 147 / 194 |

Üstelik sis bunu yakında yapıyor: `sis` 0,006 ve sis rengi ufukla aynı (≈ beyaz) olduğundan 20 m'deki siyah gölge 0'dan ≈ 90'a çıkıyor. Duman beyaz değil, kahverengi-gridir.

**P5 bir sonraki kaydında yeni satırı koyar**, ötekiler oradan alır (P1 dahil herkes kendi karesini yeni satırla çeker). Hedef, oyunun son görüntüsünde (Look `ottoman`) ölçülür:
- Güneş alan temiz kireçtaşı ortancası **160–185** (şimdi ≈ 207).
- 12 m'deki derin gölge (mazgal altı, kemer içi) yüzde 1'lik **≤ 55**; 25 m'de ≤ 70.
- Yol: gök/ufuk ortam payı ≈ %25–30 düşer (dumanlı günde ortam açık günden yüksek olamaz), poz gerekirse 0,85'e iner; duman rengi ufuk renginden koyu ve ılık (doğrusal ≈ 0,50 / 0,45 / 0,38), pus ilk 15 m'de yok sayılır, 60 m'de ≈ %20, 200 m'de ≈ %55. Sis `ist3d.gdshader`'da ayrı eğri istiyorsa P1 `sis_bas` (m) değişkenini ekler: `d = max(uzaklık − sis_bas, 0)`; `gun.json`'a `sis_bas` ve `sis_renk` alanları girer. Motorun kendi sisini kullanan malzemeler (kişiler) için aynı değerlerin `Environment` karşılığını P0+P6 bağlar.
- Güneş yönü değişmez (31o'nun yönü).
- `gunduz`, `ikindi`, `sabah` satırlarını da aynı ölçüyle denetle; geçiyorsa elleme.

## 3. Kapı aynı: 8
Not gevşemiyor. İki turdur aynı kusur yazılıyorsa ayar değiştirmeyi bırak, o parçayı baştan yap (biçim + doku birlikte).
