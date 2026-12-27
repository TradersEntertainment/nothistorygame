# G33d durum: BİTTİ

Dal `wip/agiz33d` (taban dd549464 = G33c sonu + YUZTEST üçgen eki sınırı 600). Görev: konuşan ağız 4. tur — OYUNDA
OKUNAN konuşma (genlik, diş yayı, O/U, simetri, uzak kamera).

## Faz 0: TAMAM

- G33c kanıtları okundu (`rapor.md`, `durum.md`, `kare/sonra/`, `inceleme/`, `test/cekim/*.csv`); Fatih ve Theodoros
  şeritlerine tam boy bakıldı.
- **Genlik ölçüsü** `tests/_agiz33d/genlik.py`: "çene ağırlığı" TAM A'YA GÖRE (vizem ölçeği, A = 1): oyundaki etkin çene
  min(w_agiz_ac · konusma, cene_a) / cene_a. Kare sınıfı: o anda (akış konumu, öndenliksiz) hizalama çizelgesindeki
  vizem. Ölçüler: ünlü çene ortancası, a/e/o %90 dilimi, ünsüz ortalaması, m/b/p ±50 ms kapalı, sessizlik 150 ms,
  ses–ağız ilintisi, ünlü–ünsüz–ünlü dizisinde ünsüzdeki en küçük çene / komşu ünlü tepeleri (`vcv`, kapanmaya gidiyor
  mu). İki kip: `cekim` (oyun içi çekimin CSV'si) ve `sim` (lip_sync.gd poz()'unun Python kopyası, sabitler dosyadan;
  300 rastgele satır).
- **Kök 1 (genlik) — G33c'nin okuması YANLIŞTI:** CSV'deki `cene` sütunu `w["agiz_ac"]` = vizem çenesi × cene_a /
  konusma (konuşma çarpanı _uygula()'da sonradan çarpılır). Fatih (konusma 2,55, cene_a 0,718) için 0,257 etkin olarak
  0,257 × 2,55 / 0,718 ≈ **0,92 × A**: tepe açılıyor. Asıl sorun ORTANCA: ünlü karelerinin çoğu yarı açık.
  Önce (G33c çekimleri, `test/genlik_once_oyun.txt`):

  | Çekim | ünlü ortanca | a/e/o %90 | ünsüz ort. | ilinti | vcv |
  |---|---|---|---|---|---|
  | Fatih 43o | 0,40 | 0,72 | 0,21 | 0,64 | 0,56 |
  | Fatih 12 | 0,46 | 0,87 | 0,34 | 0,60 | 0,72 |
  | Fatih 10a | 0,35 | 0,81 | 0,26 | 0,48 | 0,66 |
  | Hikmet 3 | 0,60 | 1,00 | 0,28 | 0,82 | 0,38 |
  | Nihat 10a | 0,44 | 1,00 | 0,25 | 0,56 | 0,70 |
  | Tolga 10a | 0,32 | 0,79 | 0,36 | 0,18 | 0,35 |
  | Theodoros 23 | 0,33 | 0,84 | 0,26 | 0,48 | 0,75 |
  | Giustiniani 26 | 0,50 | 0,99 | 0,45 | 0,33 | 0,32 |

  Benzetim (300 satır, `test/genlik_sim.txt`): önce ünlü ortanca 0,434, kayıpsız (o anki vizem pozu) 0,62. Kayıpların
  payı: ses zarfı (0,2 + z: ünlünün kendisinde bile kısıyordu) −0,055; 25 ms öndenlik + ±35 ms birlikte söyleme (ünlüler
  kısa: ortanca 70 ms, %25'i ≤ 40 ms; sesin son çeyreğinde ağız sonraki ünsüze dönmüş) −0,05; vurgu (0,78 taban) −0,01;
  ayrıca E/I pozu (0,52 / 0,44) ünlü ortancasını E düzeyine sabitliyor. Yüz güncelleme seyreltmesi yok (`_karistir`
  vizemde doğrudan), Fatih'e özgü bir kısma yok (konusma × cene_a doğru).
- **Kök 2 (simetri / "diş tek yanda"):** `tests/_agiz33d/simetri.py` (önden önizleme): köşe sol/sağ farkı Fatih 0,007,
  Hikmet 0,008, Theodoros 0,090 (göz orta çizgisine göre; Theodoros dokusunda ağız yüzün ortasından kayık). Önden açıklık
  simetrik: oyundaki "tek yana kayık" büyük ölçüde çekim açısından (yakın kamera 0,25 rad yandan) + diş yayının dar ve
  yanlara 0,30 ipd geri kaçması: hafif yandan bakınca yayın bir yanı cebin yan duvarının (derin sıra yanda 0,8 daralıyor)
  arkasına düşüyor.
- **Kök 3 (dişler):** diş yayı yarı genişliği ağız yarı genişliğinin 0,50 (dis_ayar ile ≤ 0,58); görünen diş sütunları
  açıklığın 0,31–0,47'si, ortadaki %60'ta diş görünen sütun 0,51–0,80 (Fatih 0,55, Hikmet 0,51).
- **Kök 4 (O/U):** köşe çarpanı G33c'de "köşe hiç piksel eklemesin" kuralıyla seçiliyordu: Fatih'te O'da 1–6 piksellik
  (dudak çokgeninin 1 px dışında tek cep pikseli) kıpırtı köşeyi 0,15'e, geniş köşeyi 0'a indiriyordu. Ayrıca O pozunda
  açıklık yüksekliği/genişliği 0,34–0,43 (kutu).
- **YUZTASMA yeni tanım** (`tools/yuz/tasma_denetim.py`): (b) = ağız içi pikseli, aynı açı ve pozda ağız içi gizlenmiş
  yüzün (deri + kapak) siluetinin VE pozlu dudak halkası köşelerinin dışbükey zarfının (dudak dış hattı) dışında; eski
  (b) `eski_b` yan sütunda (`TASMA_ESKI=1` eski tanımı ölçüt yapar). `tools/agiz/tasma_vz.py` önden/3–4, profil (yeni),
  profil (eski), kapalı sütunları. Vizem pozları artık `statik_poz.json`'dan okunur (elle kopya kayıyordu).
  Önce (G33c GLB'leri, `test/tasma_vz_once.txt`): toplam 2 491 = önden/3–4 2 247 (roma_lejyoner 1 351,
  asker_yeniceri_mavi 227, baltaoglu 157), **profil 48 (eski tanımla 30 126)**, kapalı 196. Profilin yeni tanımda
  kalan tek modeli roma_lejyoner (nirengi yanlış).

## Faz A: TAMAM

- **Genlik (lip_sync.gd `G33D_GENLIK`):** ünlünün SES süresi boyunca çene en az ünlü pozu × zarf payı (`TUT_ZARF` 0,25:
  kısık ünlü biraz az; ses–ağız ilintisi korunur), birlikte söyleme ±20 ms (`KARIS_ADIM` 0,010), öndenlik 15 ms, vurgu
  indirimi yok, zarf yalnız kısık yerde kısar (`ZARF_TABAN` 0,25), E 0,57 / I 0,50 (statik açıklık E/I ≤ ≈ 0,05 yüz
  boyu sınırına dek), O 0,60 / U 0,54 (O/U yuvarlaklığı dudak ortalarından: aşağıda). Ünsüz daha çok kapanır
  (`ORTA_KARIS` 0,2, `UNSUZ_TAVAN` 0,15). m/b/p tam kapalı aynen en son. `statik_poz.json` yeniden üretildi.
- **O/U pozu** (`sayfa.py` = `g_deri_yuz.gd` POZ): köşe −0,26 → −0,36 z, dudak ortaları 0,17 öne, üst +0,045 / alt
  −0,035: önizlemede açıklık yükseklik/genişlik 0,34–0,43 → 0,42–0,54 (`odeney`: fatih, hikmet, theodoros, nihat2).
- **Uzak kamera artırımı** (`g_deri_yuz.gd` `UZAK_*`): kamera 1,3 m'den uzaksa vizem çenesi × (1 + 0,30 · (d − 1,3)/1,7)
  (en çok A; cene_a sınırı aynen). Yakın planda (0,75 m) değişiklik yok.
- **Simetri:** önden önizlemede köşe farkı Fatih 0,007, Hikmet 0,008, Theodoros 0,090 → 0,074 (köşe çarpanıyla; doku
  ağzı yüzün ortasından kayık). Oyundaki "tek yana kayık" görünüşün kökü çekim açısı (yakın kamera 0,25 rad yandan: G33c
  çekim aracı, önce/sonra aynı tutuldu) + diş yayının yanda cebin arkasında kalması (Faz B).
- **Çekim aracı** `tests/_agiz33d/cek.gd/.sh/.tscn` (G33c'den): kurulum ve sıra beklemesi `Engine.time_scale` 6 (yazılım
  çiziciyle 12b'de 20 sn bekleme yarım saat sürüyordu), 12b'de satır bölümün kendi akışında yinelendiği için BAS sesten
  (konum < 0,12) ve satır yeniden başlayınca SON; 23'te say() satır bitince dönmüyor (seçenek bekliyor): ses 40 kare yoksa
  SON. CSV'ye ağzın ekran yeri (ax, ay; şerit kırpımı). Video çıkmazsa ham AVI silinmez.
- **İmparator 12b önce çekimi** (G33c çekemedi): `video/once/imparator_yakin.mp4`, `test/cekim_once/imparator/` (G33c
  kodu ve GLB'leriyle; 12b'de kare başına ≈ 1,3 sn).
- **Oyun içi genlik, önce (G33c) | sonra (Faz A; GLB'ler henüz G33c)** (`test/genlik_faz_a.txt`; ilinti = videonun
  sesiyle, yalnız satırın kendi ses kareleri):

  | Çekim | ünlü ortanca | a/e/o %90 | ünsüz ort. | m/b/p | ilinti | vcv |
  |---|---|---|---|---|---|---|
  | Hikmet 3 | 0,60 → **0,67** | 1,00 → 1,00 | 0,28 → 0,17 | 3/3 → 3/3 | 0,84 → 0,79 | 0,38 → 0,20 |
  | Nihat 10a | 0,44 → **0,59** | 1,00 → 1,00 | 0,25 → 0,13 | 3/3 → 3/3 | 0,73 → 0,69 | 0,70 → 0,29 |
  | Fatih 43o | 0,40 → **0,56** | 0,72 → 1,00 | 0,21 → 0,13 | 4/4 → 4/4 | 0,58 → 0,66 | 0,56 → 0,23 |
  | Tolga 10a | 0,32 → 0,53 | 0,79 → 1,00 | 0,36 → 0,22 | 2/2 → 2/2 | 0,68 → 0,67 | 0,35 → 0,37 |
  | Theodoros 23 | 0,33 → 0,48 | 0,84 → 1,00 | 0,26 → 0,15 | 5/5 → 5/5 | 0,57 → 0,48 | 0,75 → 0,24 |

  Tolga ve Theodoros ünlü ortancası 0,55'in altında: satırları i/ı/ü ağırlıklı ("Sarayın tercümanı ateşler içinde...")
  ve I/U çenesi statik açıklık tablosuyla sınırlı (I açıklığı ≈ 0,048–0,052 yüz boyu; 0,05 sınırı). Theodoros'ta ilinti
  0,57 → 0,48 (ünlü tutma düz; satır uzun ve kısık bölümlü). Benzetimde (300 satır) ünlü ortanca 0,434 → 0,557, ilinti
  0,623 → 0,592, sessizlik %90,4 → %96,4, m/b/p %100.
- **Ara kontrol, iki taze kör inceleyici** (`inceleme/faz_a_puan.txt`, harita `faz_a_harita.json`, şeritler
  `inceleme/faz_a/`), a/b/c, inceleyici 1 | 2:

  | Şerit | Önce | Sonra |
  |---|---|---|
  | Hikmet 3 | 5/6/4 · 6/7/4 | 6/7/4 · 6/7/4 |
  | Nihat 10a | 5/6/5 · 6/6/4 | 6/7/5 · 6/6/4 |
  | Fatih 43o | 3/3/3 · 4/3/4 | 4/3/3 · 4/3/4 |
  | Tolga 10a | 3/3/4 · 3/2/5 | 3/3/4 · 3/2/5 |
  | Theodoros 23 | 5/5/5 · 5/5/5 | 6/7/5 · 6/6/5 |

  Açılıp kapanma (b) Hikmet, Nihat, Theodoros'ta 1–2 puan arttı; Fatih ve Tolga yerinde. İnceleyicilerin ortak
  bulguları: Fatih'te ağız sakal/bıyık içinde ince çizgi (E/I'da yalnız kıl kadar aralık), Tolga'da dokuda boyalı sabit
  gülümseme (E/N/T ayırt edilmiyor), dişler ortada tek küçük blok, ağız içi düz koyu (bunlar Faz B), O yuvarlak ama öne
  çıkmıyor. **Kök (genlik tavanı):** statik açıklık tablosu insan oranında (A 0,085, E/I ≤ 0,05 yüz boyu); oyunun yakın
  çekiminde yüz ≈ 200 piksel: A ≈ 17, E ≈ 10 piksel; şeritte (240 piksel genişliğe ölçek) E/I birkaç piksel. Bu tabloyu
  aşmadan görünür açıklık artmıyor (bkz. rapor).

## Faz B: TAMAM

(G33d-2 oturumu: Faz A ucundan devam; ana oturumun EK kararı uygulandı. `wip/aa27fix` G33d_ek.md: yok.)

- **Stilize açıklık (EK 1, tablo yalnız alt sınır):** A pozunda alt dudak çeneyle birlikte iner, üst dudak biraz kalkar
  (`g_deri_yuz.gd` = `sayfa.py` POZ agiz_ac: DudakAlt −0,08, DudakUst +0,03 ipd); `cene_a.py` HEDEF 0,085 → 0,125;
  vizem çeneleri O 0,60 → 0,76, U 0,54 → 0,56, E 0,57 → 0,60, I 0,50 → 0,52 (`lip_sync.gd` POZ, `statik_poz.json`).
  Önizleme açıklığı / yüz boyu (önce → sonra): Fatih A 0,085 → 0,125, E 0,048 → 0,075, I 0,043 → 0,065, O 0,052 → 0,098,
  U 0,048 → 0,072; Hikmet A 0,085 → 0,125, O 0,062 → 0,107; Theodoros, Giustiniani, İmparator A 0,125, O ≈ 0,10; Nihat
  A 0,110, Tolga A 0,113 (tam çene yetmiyor). Tam çenede 0,125'e ulaşamayan 68 model (ortanca tam açıklık 0,1275).
  Alt dudak inişi YUZTEST çene inişini (en büyük köşe inişi) 47 modelde %1,6'nın üstüne çıkardı: `cene_sinir33d.py` bu
  modellerde jaw_aci'yi %1,57'ye indirdi, `cene_a` yeniden (`test/cene_sinir.txt`).
- **Boyalı ağız (EK 3) ve sakallıda dudak (EK 2)** `tools/agiz/boya_sil.py`: doku pikseli → 3B yüz konumu (Tripo atlası
  parçalı), yalnız ağız çevresi. `sil`: ağız elipsinde doku halkadan Laplace dolgusuyla ten olur (bıyıklıda elips yalnız
  dudaklar), 3B dudak halkası doğal dudak rengi alır. `biyik`: 3B dudak halkası (kesikten yukarı 0,07, aşağı 0,07 ipd,
  köşeye incelir) dokuyla %85 karışan, az doygun dudak rengi; bıyık dudak hattından 0,01 ipd geri.
  Tarama (olcu.json `boyali` + doku ölçüsü, `/tmp` dökümü raporda): boyalı gülümseme/sırıtma 20 model + `tolga2`
  (işaretsiz ama boyalı dudak çizgili; 10a'daki Tolga bu model). Uygulanan: sil 16 (azap, cayci, ceneviz_tuccar, deniz,
  ece, edirneli_kadin, gagarin, giustiniani, lutfi, mudur, niko, rehber_2187, s1977_cocuk, tolga, tolga_fessiz,
  tolga_pijama) + tolga2 (dar); biyik 8 (fatih, nihat2, balikci, biz_kesis, biz_papaz, biz_saray_2, vezir2, vlad).
  Uygulanmayan (nirengi yanlış: dudak rengi bıyığa/buruna düşüyordu): buro_nuran, rehber_2187b, tolga_kaftan,
  venedik_denizci (G31 ağzı), azap2, fotrlu_1920, gurani, macar_elci, rizzo, s2026_erkek, sipahi, sorucu_aga, zaganos.
- **Diş yayı** `tools/agiz/dis33d.py`: yay genişler (yarı genişlik 0,55 W → 0,58–0,78 W), yanlara geri kaçış × 0,45–0,9,
  yanlara doğru koyulaşır (COLOR_0 × (1 − 0,45 s²)); taşırırsa yan dişler köşe kemiğini izler (O/U'da yay daralır).
  Kademe: YUZTASMA (önden/3–4, vizem) toplamda VE poz başına artmayan en güçlü (pay 3 px). 156 modelin 133'ünde
  uygulandı; 23 modelde G33c dişleri kaldı (her kademe O/U/F'de diş dudak dışına taşıyor): asir, baltaoglu, biz_cocuk,
  biz_erkek2, biz_muhafiz, biz_saray_2, buro_riza, ceneviz_asker, ceneviz_tuccar, ece, edison, giustiniani,
  hikmet_genc, imparator, kasim, macar_elci, niko, osm_kalpak, osm_sarikli_sivil, servis_soforu, sfrancis, theodoros,
  venedik_terzi.
- **Ağız içi derinlik** `tools/agiz/ic_derinlik.py`: rulo/cep köşe rengi derinliğe göre 1,30 (dudak arkası) → 0,90 (dip),
  dil × 1,35 (inceleyiciler: "düz koyu delik").
- **O/U (köşe çarpanı, yeni YUZTASMA tanımıyla)** `kose_sinir.py --yaz` 104 model (`test/kose_b.txt`): kose_o = 1 olan
  model 80, kose_e = 1 olan 136. Fatih kose_o 0,15 → 0,6, kose_e 0 → 1; Tolga kose_o 0,45; Theodoros 0,6.
- **Konuşurken köşe ifadesi** (`g_deri_yuz.gd` KONUSMA_KOSE_IFADE 0,35): Tolga 10a satırı skeptic → alay 0,7 (tek köşe
  yukarı) vizem şekillerini bastırıp ağzı tek yana kaydırıyordu ("sabit sırıtma, Ü tek yana kayık"). Kaşlar aynen.
- **Testler:** PARSECHECK PASS (398); YUZTEST 156 (macar_elci dikiş/perde düzeltmesiyle; tam koşu Faz C'de);
  gövde bit denetimi 156/156 (`test/govde.txt`; kaynak G33c GLB'leri, yüz kemiği ağırlıklı köşeler hariç); üçgen sayısı
  156 modelin hepsinde G33c ile AYNI (bu turun araçları köşe/üçgen eklemez). YUZTASMA vizem `test/tasma_vz_b1.txt`
  (Faz C'de son değer).
- **Ara kontrol** (`inceleme/faz_b_puan.txt`): tur 1 Hikmet 7/7/6 · 7/7/6, Theodoros 7/7/6 · 6/6/5, Nihat 6/7/5 · 6/6/4,
  Fatih 5/5/4 · 4/4/3, Tolga 5/5/5 · 5/6/4. Tur 2 (dudak boyası yumuşak, köşe ifadesi kısık; iki taze inceleyici):
  **Tolga 6/7/6 · 6/6/6**, Nihat 6/7/5 · 7/7/5, **Fatih 6/6/5 · 5/5/4 (< 6)**. Fatih kökü: hizalama çizelgesinde
  "Edepli" içinde sessizlik boşluğu, sakal üstünde dudak "yapıştırılmış bant", I açıklığı E kadar. Kural gereği en iyi
  hâliyle Faz C.
- Değişen GLB'ler: 156 yüzlü kadro modelinin hepsi (diş, ağız içi rengi; 25'inde doku). Yen dokusu değişikliği olan
  theodoros.glb dahil (birleştirmede yen dokusu yeniden uygulanmalı).

## Faz C: TAMAM (görsel kapı geçmedi)

- Oyun içi çekimler (`tests/_agiz33d/cek.sh`, 30 kare/sn, sesli mp4 `video/sonra/`, CSV `test/cekim_c/`): Hikmet 3
  (yakın + oyun), Nihat 10a, Fatih 43o, Fatih 12 (yakın + oyun), Tolga 10a, Theodoros 23, Giustiniani 26, İmparator 12b
  (yakın; ilk kez), figüran (3 kişi; yalnız osm_ulema ağız açtı). Nihat/Fatih/Tolga satırları bölümde yinelenmediği için
  oyun kipi yalnız Hikmet ve Fatih 12'de çıktı.
- Önce|sonra 10 şerit çifti, iki taze kör inceleyici (`inceleme/faz_c_puan.txt`): kapı (her şerit ≥ 7) GEÇMEDİ; en iyi
  Hikmet 7/7/6 · 8/8/7. Ayrıntı ve kökler `rapor.md`.
- Testler: PARSECHECK PASS (398), YUZTEST PASS hata=0 (156), AGIZBIRIM PASS, gövde 156/156, 11 yüzlü bölüm AUTOTEST
  PASS denetim 0 SCRIPT ERROR 0, YUZPERF artış yok, RINFO 10a/26 ölçüldü, YUZTASMA vizem 3 085 (KALDI).
