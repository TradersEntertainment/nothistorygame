# B44 durum: SÜRÜYOR

UTC saat · ne bitti · sayı · ne kaldı

- 13:55 · içe aktarma (864 GLB) · 8 dk 39 sn · `docs/` ve `assets/audio/voice` için geçici `.gdignore` (kaydedilmez)
- 13:56 · PARSECHECK (onarım ağacı 9578a9b6) · `PASS scripts=413 ortak=6` · İş 1 bölümleri üçerli koşuyor

## İş 3: çakışmalar (dosya · ne vardı · nasıl çözüldü)

### agiz43 (8691eb22)
- `g_deri_yuz.gd` `kur` · onarım çene tablosunu modele göre alıyor, ağız ekibi `ic_m` işaretini koyuyor · ikisi de kaldı
- `g_deri_yuz_yama.gd` `yaz` · onarım çağıranın dizisine yazmayı kesmişti, ağız ekibi uzak dudak payını biçime bağladı ve `ic_m`, `pay` ekledi · pay yerel değişkende (`dud`), dizi değişmez
- `g_deri_yuz_yol.gd` `_sus_hiz` · onarım son durakta taşan sınavı düzeltti, ağız ekibi kısa susta (`SUS_KISA`) rampayı ağırlaştırdı · sınır denetimi önce, rampa sonra
- `g_deri_yuz_yol.gd` `_ham` · onarımın uzak hız/dar payı ile ekibin uzun orta sesi · uzun orta, rampadan önce eklenir; uzak payı ikisine de işler

### durus43
- `g_deri.gd` `_son` · onarım oturma geçişini gerçek süreyle ilerletiyor, ekip etek sırasını ekledi · önce `_otur_gecis(_sdt)`, sonra `_etek_ser()`
- `g_deri.gd` `_eylem` · onarım eylemi devralanın payını saklıyor, ekip gövde kaymasını (`govde_ofs`) ve eğilme duruşunu ekledi · devralma kaydı durur, gövde kayması geri alma kolunda yeniden yazılır, durma süresi eğilme açıkken bu karenin yolundan sayılır
- `g_deri.gd` `_ayak34_hazir_ic` · dinlenme artık 0..1 pay, ekip ayak düzlemini eğimle çarpıyor · iki çarpan birlikte
- `docs/_ajan/gorev/DEVAM43.md` · iki ekip notu · ikisi de kaldı

### kolel43 (15880f22)
- `g_deri.gd` `g37_anahtar` · üç ayrı ek · birleşim (73 ad)
- `docs/_ajan/gorev/DEVAM43.md` · iki not · ikisi de kaldı
- `assets/models/g/kadro/fatih.glb` · kol ekibi gövde ağını (kol altı), ağız ekibi yüz ağını değiştirmiş · gövde kol ekibinden, yüz ağı ve dokusu ağız ekibinden (`tools/model/yuz_tasi.py`); denetim: gövde kol ekibininkiyle, yüz ağız ekibininkiyle bire bir aynı, animasyon ve düğümler aynı
- `kadro_katalog.json` · 22 modelin `bayt`'ı eski kalmıştı (pişmiş kalabalık eski ağı okuyabilirdi) · `tools/model/katalog_bayt.py --yaz`, sonra fark=0

## İş 5: bilinen açıklar

### 5.3 duraklatma (kapandı)
- Kök · "son hesaptan bu yana geçen süre" motorun kare sayısıyla ölçülüyordu; duraklatmada kare sayısı akıyor, sürünce ilk karede süre 0,25 sn'ye kırpılıp geçiş atlıyordu
- Düzeltme · `GDeri._kare_no()`: kişinin işlemediği kareler düşülür (kol salınımı, sarkıtma, yen, parmak, kalkan, yük, el anlık pozu)
- Aynı kalıp başka yerlerde · duvar saatiyle süren görünen hareket ve bekleyişler oyun saatine (`GameState.play_time`) geçti: yazı eli, yontma, etek rüzgârı, kürek, yedek bölük ritmi, talim, alet sallama, 2/4/8/13/26/31o, tırmanış el titremesi, bakış dönüşü. 4'ün 5 sn'lik tutulması duraklatmada da ilerliyordu
- Ölçü (`tests/_onar/A2_goz` sen=sakla, sürdürmenin ilk karesi, üst kol) · nihat2 20,3 → 2,9° · fatih 22,6 → 2,5° · yeniçeri sol el 19,6 → 3,6°

### 5.2 yürüyüşten konuşmaya geçişin son karesi (kapandı)
- Kök · bilek ve ön kol düzeltmesi hız sınırlı söner; ağırlık 0,2 sn'de sıfıra inince döngü kalan düzeltmeyi (14,5°) tek karede bırakıyordu
- Düzeltme · çıkış, sınırlayıcının kalanını da bekler (`_duz_kalan`, `GDERI_DUZKALAN0=1` eskisi)
- Ölçü · fatih sol bilek 13,8 → 3,4° · nihat2 sağ bilek 14,5 → 2,1° (hikmet, yeniçeri ≤ 3,6°)
