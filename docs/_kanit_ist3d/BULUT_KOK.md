# "Bulutsu taş" kusurunun iki kökü: güneşte kabartma, gölgede kuytu × kir (22 Aralık, ana oturumun ölçümü; 21:00'de DÜZELTİLDİ)

**Düzeltme:** bu dosyanın ilk hâli "kuytu payı çok küçük" diyordu. Bu yalnız güneş gören yüzde doğru. Gölgede P5'in teşhisi doğru: leke kuytudan geliyor, kir onu büyütüyor.

`kirec_a`, P1'in `katman.py`'siyle (38640f8) yeniden üretildi. Sayı = bant sapması / ortalama parlaklık.

## 1. Güneş yüzü 60° yalarken (`bulut_gunes.jpg`)
| | < 1,3 cm | 1,3–4 cm | 4–10 cm | 10–40 cm |
|---|---|---|---|---|
| bugün | 0,053 | 0,036 | **0,043** | **0,058** |
| kuytu tümüyle kalkınca | 0,052 | 0,036 | 0,042 | 0,057 |
| eğimin > 1 cm payının %72'si alınınca | 0,052 | 0,029 | **0,025** | **0,035** |

`kirec_b` ve `doseme_a`'da bugünkü dağılım aynı biçimde; düzeltme denemesi yalnız `kirec_a`'da.

## 2. Gölgede (`ist3d.gdshader`'ın ortam ve kir formülüyle, dik duvar; `bulut_golge.jpg`, üst sıra kir 0,3, alt sıra 0,6)
| | < 1,3 cm | 1,3–4 cm | 4–10 cm | 10–40 cm |
|---|---|---|---|---|
| kir 0, kuytusuz | 0,044 | 0,016 | 0,016 | 0,033 |
| kir 0, kuytulu | 0,050 | 0,025 | 0,027 | 0,038 |
| kir 0,3 bugün | 0,054 | 0,033 | 0,037 | 0,051 |
| kir 0,3, iki düzeltme | 0,051 | 0,024 | **0,022** | **0,036** |
| kir 0,6 bugün | 0,062 | 0,049 | 0,057 | 0,102 |
| kir 0,6, iki düzeltme | 0,057 | 0,032 | **0,029** | **0,053** |

Kabartmanın gölgedeki payı yok (0,027 → 0,028). Solucan biçimli koyu lekeler (`ara2/4_cephe` kapı söveleri, `ara2/3_tas`) bu görüntünün aynısı.

## Yapılacak
**P1 (doku):** `kirec_*`, `moloz`, `doseme_*` için, `bitir()` içinde:
1. eğim: `e -= 0,72 · bul(e, 0,010)`;
2. kuytu: `k = min(1, k + 0,8 · (1 − bul(k, 0,010)))` (gözenek ve çatlak kalır, geniş gölge gider);
3. taşın 4 cm'den büyük biçimi dokuda değil modelin ağında durur; yerine < 1,3 cm keskin ayrıntı.

**P6 (gölgelendirici, tek satır):** `kr` içindeki makro payları yarıya: `0.55 * (mk.b - 0.5)` → `0.28`, `0.9 * (mk.g - 0.5)` → `0.45`. Kendi projende yan yana dene; ortak dosya P1/P2/P4/P5 ön izlemelerine de aynı anda gitsin.

**P4, P2, P5 (köşe rengi):** isli olmayan taş yüzünde kir (B) ≤ 0,3; is yalnız açıklık üstünde ve su yolunda.

**P5:** `OLC` 1,7 ve kir ≤ 0,04 geçici çözümdür; yeni doku gelince 1,0'a dönmeyi dene, yan yana koy.

**Hedef:** güneşte de gölgede de 4–10 cm ≤ 0,03, 10–40 cm ≤ 0,04. **Sınır:** ölçüm doku ve formül düzeyinde, oyun karesiyle doğrulanmadı; karede işe yaramazsa durum dosyana yaz, zorlama.
