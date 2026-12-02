# G28b durum: sürüyor

Görev: `docs/_ajan/gorev/G28b_kol.md` (taban `wip/aa27fix` 3d594709). Dal: `wip/kol28b`.

## Faz 0: TAMAM

- Paket birleştirildi: `wip/gmekan-paket` 24a40d09 (5 kol modeli `assets/models/g/kol/`, ev3 dalgaları).
- Ölç-ve-düzelt (DÜZELTME 1): `tools/kol/olc.py` + `tools/kol/iskelet.py`. Ağ birim kutuda ve eğik geliyor
  (PCA ana ekseni `kol_tolga`'da YZ çaprazı, `kol_tolga_pijama`'da üç eksende eğik: doğrulandı). El ucu: kesit yarıçapı
  küçük uç. Parmaklar: dirsek ağzından jeodezik uzaklığın birleşme ağacı (her parmak bir yaprak, ölüm köşesi parmak arası
  ağ; kalıcılık eşiği gürültü tümseklerini eler). Başparmak: ağı en derinde olan yaprak. Avuç normali: el bölgesinin
  eksene dik PCA'sı; avuç yanı başparmak ucunun sarktığı yan. Sağ/sol: başparmak −X'te değilse aynalanır.
  - Sonuç: `kol_tolga`, `kol_tolga_pijama`, `kol_nihat` modelde SOL el çıktı (aynalandı); `kol_hikmet` ve
    `kol_tolga_kaftan` sağ el (görev yazısındaki "Hikmet +X, Nihat −X" gözlemi eğik eksenden; ölçülen budur).
  - **`kol_tolga_kaftan` ALTI parmaklı** (Tripo hatası: serçenin dışında ikinci bir serçe). İskelette ayrı zincir
    `Altinci1..3`, serçe düğümlerini izler. Model iste.
  - `kol_hikmet`: bilekteki koli bandının çıkıntısı sahte bir "parmak" yaprağı veriyordu; yapraklar el ucundaki %30'la
    sınırlandı. Avuçtaki koyu leke kumaş sayılıyordu; manşet ağzı kesitte kumaş oranının %50'yi geçtiği yer.
- Gerçek ölçek: avuç eni (işaret–serçe MCP'leri ± bir parmak yarıçapı, boğumun hemen bilek tarafındaki deri kesiti;
  başparmak ve tenar hariç) = `PALM_W` 0,078 m.
- Ölçüler (m; HandRig sabitleriyle):

| Ölçü | HandRig | kol_tolga | kol_tolga_pijama | kol_tolga_kaftan | kol_hikmet | kol_nihat |
|---|---|---|---|---|---|---|
| avuç eni | 0.078 | 0.078 (ölçek ×0.400) | 0.078 (ölçek ×0.229) | 0.078 (ölçek ×0.426) | 0.078 (ölçek ×0.405) | 0.078 (ölçek ×0.397) |
| avuç boyu bilek→MCP | 0.082 | 0.099 | 0.063 | 0.078 | 0.081 | 0.084 |
| avuç kalınlığı | 0.026 | 0.051 | 0.050 | 0.053 | 0.056 | 0.052 |
| avuç iç yüzü y | −0.013 | −0.0284 | −0.0219 | −0.0280 | −0.0351 | −0.0282 |
| işaret boğumları | 0.036+0.034 | 0.030+0.028+0.012 | 0.036+0.021+0.011 | 0.041+0.024+0.014 | 0.045+0.032+0.010 | 0.043+0.028+0.016 |
| orta | 0.040+0.036 | 0.043+0.039+0.015 | 0.030+0.033+0.013 | 0.038+0.022+0.014 | 0.045+0.030+0.018 | 0.051+0.038+0.017 |
| yüzük | 0.038+0.034 | 0.041+0.029+0.012 | 0.048+0.021+0.010 | 0.048+0.027+0.010 | 0.059+0.018+0.016 | 0.043+0.017+0.012 |
| serçe | 0.030+0.028 | 0.032+0.023+0.009 | 0.022+0.017+0.009 | 0.025+0.015+0.006 | 0.041+0.019+0.021 | 0.033+0.014+0.010 |
| başparmak | 0.034+0.030 | 0.068+0.044+0.012 | 0.044+0.031+0.008 | 0.043+0.035+0.009 | 0.058+0.029+0.014 | 0.063+0.051+0.016 |
| ön kol bilek→dirsek | 0.18 (kolluk) | 0.253 | 0.174 | 0.269 | 0.229 | 0.226 |

  Üçüncü sayı uç boğumu (DIP → parmak ucu köşesi). Pijama elinin avucu modelde geniş-kısa: kural avuç eni olduğundan
  pijamalı Tolga'nın eli redingotlu Tolga'nınkinden kısa (raporda).
- Doku yoğunluğu (el yüzeyi, doku px/cm, G28 KARAR 3 yöntemi: UV alanı × doku² / dünya alanı):

| kol | 4096 | 2048 |
|---|---|---|
| kol_tolga | 93,0 | 46,5 |
| kol_tolga_pijama | 126,4 | 63,2 |
| kol_tolga_kaftan | 79,8 | 39,9 |
| kol_hikmet | 88,7 | 44,4 |
| kol_nihat | 105,9 | 52,9 |

  Hedef ≥ 15: 2048 her kolda ≥ 39,9 → KARARLARIM 4: türev 2048 (G28'in eski elinde 3,6 idi).
- Hikmet (DÜZELTME 16): kadro modeli (`assets/models/g/kadro/hikmet.glb`) kahve ceket/hırka + pijama altı → `kol_hikmet`
  (kahve örgü hırka + pijama manşeti) uyumlu. Hikmet model el kullanır; bugünkü mavi prosedürel kol (5b7fb3) eskimiş.
- İskelet planı (KARARLARIM 1, numpy): `Kol` (dirsek, kök) → `El` (bilek, orijin) → `Isaret/Orta/Yuzuk/Serce 1..3`
  (MCP, PIP, DIP) ve `Bas1..3` (CMC, MCP, IP); kaftanda `Altinci1..3`. Eklemler: halka eninin yerel en küçüğü (DIP/PIP
  penceresinde belirginlik ≥ %1), tutmazsa ölçülen serbest boy (uç → ağ) ve falanks oranı 1:0,63:0,45 (hangisi
  kullanıldı `olcu.json`'da `yontem`). MCP: yanal yer ağ aralarının ortası; derinlik ortak ağ gerisi (P1'in %40'ı).
  Ağırlık: kumaş (doku rengi kümeleri) → Kol; parmak köşeleri yalnız kendi zinciri + avuç (komşu parmak ağırlığı = 0,
  ölçüldü: 5 kolda 0,00); bilek geçişi ±1,2 cm; boğum yakını avuç iki komşu kök kemiği arasında. Avuç dönüşü burulma
  (bütün ön kol) + bükülme (bilek) olarak ayrılır (DÜZELTME 4). Dirsek ucunda 0,30 m kol borusu (KARARLARIM 3), dokusu
  kolun son bandından aynalı tekrar.
