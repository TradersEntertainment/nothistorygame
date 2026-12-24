# KARAR 2 (22 Aralık, ana oturum) — doğru ışık formülünün OYUNDAKİ hâli (KARAR 1 madde 1'i düzeltir)

KARAR 1'deki `T = Filmic + sRGB` yalnız **düz** Environment'ta doğru. Oyunda `Look.apply_env` her sahnede **glow + adjustment** açıyor; o zaman Godot sahneyi ara tampona çizer, ton eşlemeyi en sonda yapar.
Yani ek geçiş yalnız **sRGB'de** toplanır, Filmic/AgX karışmaz. Ölçüm (`olc_son.gd`, boş proje, üç kanal, poz 0,85):

| Environment | doğru (gölgesiz) | bugünkü | T = Filmic | **T = yalnız sRGB** |
|---|---|---|---|---|
| düz (glow ve adjustment kapalı) | 0,757 0,667 0,565 | 1,000 0,949 0,776 | **0,757 0,667 0,565** | 0,788 0,667 0,541 |
| glow | 0,753 0,667 0,561 | 0,941 0,855 0,749 | 0,737 0,671 0,580 | **0,753 0,667 0,561** |
| glow + adjustment (OYUN) | 0,769 0,675 0,565 | 0,961 0,875 0,761 | 0,749 0,678 0,584 | **0,769 0,675 0,565** |
| glow + adjustment, AgX | 0,588 0,514 0,443 | 0,737 0,663 0,588 | 0,573 0,518 0,455 | **0,588 0,514 0,443** |

## Yapılacak
1. Oyun gölgelendiricisi: `T(x) = cik(x * poz)`, `Ti(y) = dog(y) / poz`. Ton eğrisi YOK: hem daha ucuz hem bütün ton ayarlarında birebir.
   `cik`/`dog` parçalı gerçek sRGB eğrisi ya da onun aynı doğruluktaki yaklaşığı olsun (`dog(cik(x)) = x`).
2. Bir `uniform float son = 1.0;` kalsın: 1 → yalnız sRGB (oyun), 0 → Filmic (düz sahne). Değeri kuran betik yazar: `son = 1.0 if e.glow_enabled or e.adjustment_enabled else 0.0`.
3. **Önizleme ve eleştirmen kareleri oyunun görünümüyle çekilir:** deneme sahnenizin Environment'ında `glow_enabled = true` (şiddet 0,3, eşik 0,95, bloom 0,03, SOFTLIGHT) ve `adjustment_enabled = true` açık olsun. Düz Environment'ta çekilen kare oyunda başka görünür (bugünkü toplamda da 1,00 → 0,96).
4. P5: `gun.json` bu görünümle ayarlanır; `poz` ve `son` dosyaya yazılır.
5. Uzakta (sis payı > 0,3) formül güneşi biraz fazla verir (motor önce sisi uygular). Yakın ve orta uzaklıkta fark yok; uzak siluetler için kabul.

Adlar aynı kalsın: `is_l`, `T`, `Ti`, `poz`, `son`. Çalışan örnek: `devir/w21/sur/oyun/scripts/world/ist/dis_isik.gd` (ana dal `claude/vigilant-dirac-q0wd2q`).

## 6. Çarpan katmanlar (`blend_mul`: temas gölgesi, su izi, kir) — P1 `ist3d_temas`, P2, P5
Glow açıkken motor sahneyi **¼ parlaklıkta** saklar ve her gölgelendiricinin çıktısını da ¼ ile çarpar; MUL karışımında bu, altındaki yüzeyi simsiyah yapar.
Ölçüm (`olc_carpan.gd`; 0,8 çarpan, altı 0,694): düz **0,624** · glow, düzeltmesiz **0,106** · glow, `kat = 4` **0,604**. Yalnız adjustment açıkken sorun yok.
Çözüm: `ALBEDO = cik(dog(carpan * kat) / poz)`, `uniform float kat` = `4.0 if e.glow_enabled else 1.0`. Çalışan örnek: `dis_isik.gd` `KOD_CARPAN`. (`blend_mix`, `blend_add` etkilenmez.)
