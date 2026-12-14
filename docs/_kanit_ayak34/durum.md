# G34 durum: SÜRÜYOR

Dal `wip/ayak34` (taban `wip/aa27fix` a3d6cd17). Ayrıntılı rapor: [`rapor.md`](rapor.md) (D fazında).

## Faz 0: kök doğrulama, denetim, taban

### Kökler (kodla doğrulandı)
1. **Ayak kilidi dar — DOĞRU.** `_ayak_kilit` yalnız katman 1'de ve `rig.speed > 0,35`. Katman 2'de bacaklar bebekten
   (duruşta pivot FK'si, yürürken IK ile bebeğin bileğine). EK BULGU (daha ağır): konuşan/jest yapan kişide `Rig.lock > 0`
   olunca `Rig._update_core` yürüyüş salınımını hiç kurmuyor (`if lock > 0 or busy: return`): bebeğin bacakları donuk,
   kişi tween'le ilerliyor → model kızakla kayıyor. Ayrıca katman 2'de pivotlar kıpırdamayınca (`_imza` aynı) aktarım hiç
   yapılmıyor: 0'da 3,5–4,5 m/sn giden askerlerin ayakları donuk (taban taramasında `kayma_hiz` 4,4–4,7).
2. **Yavaş hareket ve dönüş — DOĞRU.** 0,35 m/sn altında boşta animasyonu, kilit yok; dönüşte iki ayak gövdeyle döner.
   EK BULGU: hiç kıpırdamayan (hız 0) kişide de ayak kayıyor: boşta animasyonları (standing_relax, look_around) ayakları
   oynatıyor, `_hip_sabitle` kalçayı dinlenmeye çekerken bacak da kalçayla kayıyor (taban taramasında en kalabalık sınıf:
   "dur" 290 kişi).
3. **Hız eşlemesi — DOĞRU**, EK BULGU: yeniden üretilen **Fatih**'in walk/run animasyonunda kök hareketi gömülü (kalça bir
   döngüde 1,565 birim ileri gidip başa dönüyor). `_hip_sabitle` yalnız ortalamayı çıkarıyordu: gövde her adımda ±0,75
   birim (≈ 1,5 m) öne-arkaya fırlıyordu; `_olc_anim` basan ayağın hızını iskelet uzayında ölçtüğü için doğal hız ≈ 0
   çıkıyor, animasyon hızı 2,2 tavanına yapışıyordu. (İnceleyiciler: "kameradan çıkıp geri sıçrıyor".)
4. **Zemine uyum yok — DOĞRU** (taban: 93 kişi havada, 125 gömük, gerçek zemine göre).
5. **Kalabalık katmanları:** `Crowd` (scripts/npc/crowd.gd) donmuş MultiMesh kopyası, yer değiştirmez (kayma olamaz);
   `PoseCrew` (scripts/level/pose_crew.gd) yerinde poz değiştiren MultiMesh (yer değiştirmez); `NightArmy`
   (scripts/level/night_army.gd) oynanış alanının ötesinde dört karelik koşu (30/30o ovası, uzak; yakın planda görünmez).
   Üçü de GDeri değil; dokunulmadı.

### AYAKKAYMA denetimi
`scripts/npc/ayak_denet.gd` (`AyakDenet.gderi`, GDeri._son'un sonunda, her karede). Ölçütler görev tanımındaki gibi
(temas ≤ 2,5 cm × ölçek; kayma > 4 cm/sn aralıksız > 0,15 sn; havada > 4 cm, gömük > 3 cm; kameraya ≤ 25 m ve görüşte).
Tek ek: takılma karesi (> 0,25 sn; bölüm açılışında tek kare 0,3–0,4 sn) ve ışınlanma (kök bir karede > 0,5 m) sürekliliği keser, sonraki 0,2 sn de; kapsam sayacı `AYAKKAYMA_KAPSAM`.
Satır: `VISAUDIT_ADAY ayak_kayma|ayak_havada|ayak_gomuk <sahne> <kisi> <hız> <durum> …`.

### Taban taraması
`tests/_ayak34/tara.sh` (62 koşu: `run_tests.sh` bölüm listesi, `--autotest`, `--max-fps 20`, 3 paralel — 4 paralelde
bellek yetmiyor). Tablo: [`once.txt`](once.txt). Toplam 1232 satır (kişi × tür × durum).

### Taban videoları ve puanlar
`video/once_*.mp4`, `kare/serit_once_*.jpg` (8 durum × Nihat2/Fatih/asker). İki inceleyicinin puanları:
[`puan_once.md`](puan_once.md).

## Faz 0: TAMAM

## Faz A: kilit ve adım — TAMAM
`scripts/npc/g_ayak.gd` (yeni): duruşta ayak taşıyıcı uzayında kilitli, eşik (mesafe / açı / erim / IK hatası) aşılınca
sırayla kavisli adım; dönüşte dönüşün ilerisine. Katman ayrımı: `GDeri._bacak_anim_mi` (konuşan/jest/taşıyan kişide
bacak modelin animasyonundan + kilit; oturma, çömelme, binme, sahne bacağı bebekten). Geçişte son karenin ayakları
başlangıç basışı (harmanlama kayması yok).

## Faz B: yavaş yürüyüş ve hız — TAMAM
Kişinin kendi hızı (`_hiz34`), 0,12 m/sn üstü yürüme döngüsü (adım %30'a dek kısalır), koşuda adım uzar, yan/geri
yürüyüş, merdivende kısa adım; basma maskesi animasyondan (`@basma_*`), kök hareketli animasyonda (Fatih) kalça sabit.

## Faz C: zemin uyumu ve başarım — TAMAM
Ayak başına üç ışın (topuk/orta/burun), basamak kenarı, eğime dönme (≤ 24°), leğen alçak ayağa iner (erim sınırı),
≤ 25 m ve görünende. Başarım 10a/13: [`rapor.md`](rapor.md#başarım), günlükler [`basarim/`](basarim/).

## Faz D: son tarama, videolar, inceleme, testler — TAMAM (hedefler kısmen tutmadı)
Ayrıntı ve sayılar [`rapor.md`](rapor.md). Dürüst özet: AYAKKAYMA satırları büyük ölçüde düştü ama 0 olmadı;
ADAY → KESIN yapılmadı (`AyakDenet.KAYMA_KESIN=false`), görsel kapı (≥ 8) merdiven/eğim/dönüş başı/Fatih'te tutmadı.
