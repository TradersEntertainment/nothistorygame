# agizR tur 3 — oyuncu görüntüsünde ağız içi rengi (E4) + O/U köşe (C) denetimi, tur 2 kör incelemesine göre

Proje: `/root/is/w19/kapi/agizQ` (yalnız ağız dosyaları + `tests/_agizR/` araçları). Önce = m58b (OYUNCU; tur 1 çekimleri) ve
Adım 0 videoları (YAKIN; tur 1). Tur 2 sonu yedeği `/root/is/w20/agizR/yedek/agizQ_r2son/` (7 ağız dosyası + kose_ou.py). Son kod
md5: `r3/kod_sonra_agizQ.md5` (g_deri_yuz.gd **d93b1da2**; öbür 6 dosya r2 ile aynı md5). Her çekim akışı başında ve her çekimden
sonra `KOD_MD5_TAMAM`. Ara kayıt: `r3/ara_bulgu.md`.

## 0. Tur 2 kör incelemesinden çıkan işler

| İnceleme notu (sonra = tur 2) | Tanı (bu tur ölçüldü) | Bu turda |
|---|---|---|
| hikmet 1080/1440 b 4 "koyu ruj / siyah ruj", "O 1,01 yüze yapıştırılmış kara yuvarlak delik"; tolga14 b 4 "koyu ruj", "Ü/Ö kara yuvarlak delik"; nihat3 "açık ağız bıyıkla birleşip koyu blok" | sınıf boyaması (donmuş kare, oyun kamerası 2,25 m): açıklığın çevresindeki koyu halka ve tolga'nın alt koyu bordo bandı **rulonun ARKA yüzü (dudağın iç yüzü)**; uzak yolda bu yüzler iç rengini (alt yarıda UZAK_IC_DIL (0,15, 0,065, 0,058), kenarda UZAK_IC_KENAR) alıyordu: doygun koyu bordo, tenle sert sınır | **E4** iç / dil / dudak içi tonu |
| O/U "kara delik" | O karelerinde en koyu %20: kayıpsız kare (63,31,19) G/R ,49, aynı kare JPEG q75 4:2:0 → (77,24,7) ,32 = video. 4–6 px'lik diskte renk alt örneklemesi turuncu dudak/tenle karışıyor | kök rapora (§2.2); çekim yolu önce/sonra aynı kalmalı |
| giustiniani_oyun r2 sonra yok | — | bu turda çekildi |
| hikmet yakın "K 0,97 yuvarlama yana kaymış, çarpık" (r1 ve r2) | yeni ölçü K (açıklık ortasının dudak köşeleri ortasına göre yana kayması) 0/±14/±28/±40°'de: hikmet r3 köşesinde Kmax ,026 (taban ,022): statik O/U'da kayma YOK; yakın şeritte kamera yandan (önce önden) ve baş dönük | köşe değişmedi (§3) |
| theodoros yakın "M 1,02 ardına kadar açık", fatih yakın "E 0,66/0,74 kapalıya yakın" | kare evresi (tur 2 §7.8); yakın yol bu turda değişmedi | — |
| nihat3 "sürekli sırıtma" | önce (m58b) şeridinde de var: doku/ifade | — |

## 1. Değişen dosyalar (tur 2 sonuna göre)

| Dosya | Değişiklik |
|---|---|
| `scripts/npc/g_deri_yuz.gd` (0cfef6fa → **d93b1da2**; diff +11 −3) | **(E4)** 919–926 açıklama (kök + ölçü); 927 `UZAK_IC_RENK` (0,07, 0,04, 0,038) → **(0,085, 0,055, 0,05)**; 950 `UZAK_IC_DIL` (0,15, 0,065, 0,058) → **(0,26, 0,14, 0,12)**; 951 `UZAK_IC_KENAR` (0,09, 0,05, 0,045) → **(0,20, 0,12, 0,10)**. Üçü de yalnız uzak iç bloğunda (`g33r_r`, 1348) `g33r_f = smoothstep(1,3 m, 3,2 m)` ile karışır; yakın kamerada (0,75 m) g33r_f = 0 → yakın yol birebir aynı. |
| `g_deri_yuz_veri.gd`, `lip_sync.gd`, `statik_poz.json`, `olcu.json`, `sayfa.py`, `veri.py` | değişmedi (md5 r2 ile aynı) |
| `tests/_agizR/cek_hizli.gd` + `.tscn` (yeni), `tests/_agizR/cek.sh` (`TAM_KARE`, `UC_KAPALI`, `SURE` geçişi) | çekim hızı: `tests/_agizO/cek.gd`'yi genişletir; satır başından (BAS) önceki kurulum karelerinde `root.scaling_3d_scale` 0,25 (isteğe bağlı `--uc_kapali`: `root.disable_3d`, yalnız giustiniani'de), `--tam_kare` / BAS / ses başında 1,0 (kesimde atılan kareler); `SURE` = Godot zaman aşımı (varsayılan 5400 sn). hikmet 1080 çekimi 50 dk → 5 dk; BAS karesi r2 ile aynı (196) |
| `tests/_agizR/uzak_renk_r.py` | `sonra` = r3 çekimi, `r2` = tur 2 çekimi; yeni sınıf `yuvarlak` (çene ≥ ,20 ve yuvarlaklık ≥ ,5) |
| `tests/_agizR/kod_varyant3.py` (yeni) | tanı: uzak gölgelendiricide sınıf boyaması (diş / cep / rulo arka / rulo ön yan / rulo ön / g33r_arka) |
| `tests/_agizR/kose_kayma.py` (yeni) | C ölçüsü: D'ye ek olarak yana kayma K ve kapsam, 0/±14/±28/±40° |

Bağ denetimi: 7 ağız dosyası `readlink -f` ile agizQ içinde. Tanı kodu/bayrağı ağız dosyalarında yok (tanı yalnız
`tests/_agizR/tani.gd` gölgelendirici kopyalarında).

## 2. Kök ölçüleri (E)

### 2.1 Sınıf boyaması: "ruj" ve "kara halka" rulonun arka yüzü
Araç `tests/_agizR/tani.gd` + `tani_olc.py` (donmuş kare, oyun kamerası 2,25–2,26 m, kutu ±0,6 mw × ±0,45 mw, en koyu %20) ve
`tests/_agizR/kod_varyant3.py` (gölgelendirici KOPYASINDA her ağız içi sınıfı ayrı düz renge boyar: diş, cep/dil, rulo arka, rulo
ön yan, rulo ön, g33r arka). r3/tani/hik1 (bölüm 3 SPK_HIKMET), tol1 (14 SPK_TOLGA), görseller r3/tani/gor/hik1.png, tol1.png:

- Açıklığın çevresindeki kalın koyu halka ve alt kenardaki koyu kızıl-mor bant (tolga14 E karesi; incelemenin "koyu ruj") rulonun
  **arka yüzü**, yani dudağın iç yüzü. Uzak yolda bu yüzler iç rengini alıyor: alt yarıda `UZAK_IC_DIL` (0,15, 0,065, 0,058), köşede
  `UZAK_IC_KENAR` (0,09, 0,05, 0,045). Bu ton doygun koyu bordo, dudağın öne bakan yüzünün turuncusuyla arasında sert bir sınır var.
- O/U karesinde açıklık 4–6 px. Halka, kararmış dişler ve koyu orta birleşip tek "kara yuvarlak delik" gibi okunuyor.
- `e0` (look.gd ayarı kapalı) ≈ t0 (hik1 açık (94,40,29) ↔ (92,40,29)). Bölüm 3 ve 14'te sahne renk düzeltmesi kök değil.

### 2.2 O/U'nun videodaki kızıllığı: çekim yolunun 4:2:0 renk alt örneklemesi
`--write-movie` MJPEG (q 0,75, 4:2:0) yazıyor, kesim yuv444p crf 12 yapıyor. Tanı karelerine Pillow ile JPEG q75 4:2:0
uygulandı (r3/olcu/tani_jpg_benzetim.txt). En koyu %20, png → jpg:

| Kare | t0 (r2 kodu) png → jpg | a1/c1 (r3 kodu) png → jpg | video (r3 çekimi) |
|---|---|---|---|
| hikmet O | (53,24,17) ,46 → (62,19,5) ,31 | (63,31,19) ,49 → **(77,24,7) ,32** | O/U (74,20,7) ,27 |
| hikmet açık | (92,40,29) ,43 → (98,40,18) ,40 | (118,61,41) ,52 → (122,60,32) ,50 | açık (120,55,30) ,46 |
| tolga O | (47,20,18) ,43 → (58,16,7) ,28 | (67,33,25) ,49 → (80,31,14) ,38 | O/U (83,31,16) ,37 |
| tolga açık | (94,38,29) ,41 → (99,39,22) ,39 | (129,65,42) ,50 → (133,64,33) ,48 | açık (134,66,35) ,49 |

Kayıpsız karede O'nun iç rengi hedefte: G/R ,49, B 19–25. 2×2 renk ortalaması turuncu dudak/tenle karıştığı için video B'yi
0–7'ye, G/R'yi ,27–,38'e düşürüyor. Benzetim videoyla 1–3 birim içinde örtüşüyor. Yani O/U'nun videoda "kızıl-kara delik"
okunmasının büyük payı çekimin renk alt örneklemesinden geliyor. Önce (m58b) çekimleri de aynı yoldan geçtiği için kıyas adil;
çekim yolu değiştirilmedi.

hik4 (t0 = c1; d1 merkez açık, d2 merkez + dil + kenar daha nötr, d3 = d2 + albedo 0,6, d4 = d2 merkez soğuk) O png en koyu %20
(54–61, 29–30, 18–22); jpg G/R ,37 / ,37 / ,39 / ,43 / ,44 (t0 ,38). İç sabitlerinin O'ya etkisi en çok ,06 G/R, yani gürültü
düzeyinde: O'nun en koyu pikselleri iç renkten çok dudak kenarı ve rulo gölgesi. **c1 kaldı.**

### 2.3 Değişken seçimi (donmuş kare, en koyu %20 png, açık / O)

| Tanı | t0 (r2 kodu) | a1 / c1 (r3) | KAPALI / ORTA |
|---|---|---|---|
| hik1 hikmet (3) | (92,40,29) ,43 / (53,24,17) ,46 | a1 (118,61,41) ,52 / (63,31,19) ,49 | (181,94,56) aynı |
| tol1 tolga (14) | (94,38,29) ,41 / (47,20,18) ,43 | a1 (129,65,42) ,50 / (67,33,25) ,49 | (170,90,45) aynı |
| nih2 nihat (3) | (66,29,22) ,44 / (62,30,21) ,48 | a1 (79,39,25) ,49 / (69,34,20) ,49 | (79,39,24) / (71,34,22) → (73,36,23) |
| the3 theodoros (23) | (83,29,20) ,35 / (82,29,19) ,35 | c1 (104,48,18) ,46 / (98,39,13) ,40 | (102,46,15) / (102,45,16) → (105,48,17) |

c1 = a1 + b1 (orta 0,085/0,055/0,05): the3'te c1 ile a1 arasındaki fark ≤ 2. KAPALI kare her tanıda birebir aynı (ünsüzde ve
kapalıda leke yok). Dudak doygunluğu (`ruj_doy` = dudak bandı − yanak doygunluğu) ACIK: hik1 +,32 → +,29, tol1 +,26 → +,25,
nih2 +,16 → +,15, the3 +,68 → +,67. Dudağın öne bakan yüzü değişmedi; değişen, dudağın içteki koyu bordo yüzü.

Görsel (JPEG benzetimli, r3/tani/gor/nih2.png, the3.png): t0'da alt dudak içi koyu bordo kalın bir halka, nihat'ta bıyıkla
birleşiyor. c1'de halka gül kurusu-kahve, açıklık bıyıktan ayrı, dişler seçik. imparator 12b tanısı (imp2) ilk pozda bellekten
öldü; yalnız t0 ACIK (29,10,11) ,36 ölçüldü, yeniden koşulmadı. imparator çekiminde doğrulandı (§4).

### 2.4 Yakın plan değişmez (kanıt)
Değişen üç sabit yalnız `uzak_malz` parametreleri olarak (`g_deri_yuz.gd` 1406, 1410, 1411) `g33r_r`'ye (1348) giriyor. `g33r_r`
yalnız `g33r_m = g33r_f × g33r_ic` ağırlığıyla ALBEDO/EMISSION'a karışıyor (1349–1351). `g33r_f = smoothstep(1,3, 3,2,
length(VERTEX))` (1331), yakın kamerada (0,75 m) 0. Yakın sonra şeritleri tur 2 videolarından yalnız kod değiştirilerek üretildi
(r3/olcu/kodla_ozdeslik.txt: başlık bandı dışında piksel farkı ≤ 22/255, ortalama ≤ ,49, JPEG yeniden kodlama gürültüsü).

### 2.5 imparator D12B_K_COUNT2 hizası
Tur 2 kökü (r2 rapor §2.3) geçerli: 12b'de ses yüz hazır olmadan başlıyor, çekimde `time_scale` kurulum hızında kalıyor, süzgeç
devre dışı. Bu tur `zaman.tscn` D12B_K_COUNT2 anahtarıyla ve CSV geri kare ile yeniden ölçüldü (§5). Yeni çekimde
(r3/olcu/konum_oynat_imparator.txt) BAS yine basılmadı. CSV ham konumu gösteriyor: geri 18 (r2'de 24), ilk 40 satırda (kare
< 104) ham sapma +1,02 sn'ye kadar. Aynı ham diziyi oyun dt'siyle (1/30) iki süzgeçten geçirince r2/r3 süzgecinde geri 0, r1'de 4.
Kare ≥ 104'e oturan doğru eğim 0,0334 sn/kare, yani oyun hızı. **Şeritteki karelerde (125–165) sapma −0,025…+0,044 sn**, yani
şerit hizalı. Kör incelemedeki "ma[T]eş'te açık, bazı ünlüler kaçıyor" notu hizadan gelmiyor: ünlüden ünsüze geçişte biçim
zamanlamasından geliyor (lip_sync.gd, bu turda değişmedi; §7.5).

## 3. (C) O/U köşe: karar ve D tablosu

Tur 2'nin model başına köşesi (`olcu.json` 09f528c0) korundu. Tur 2 kuralı: YUZTASMA'yı artırmayan en büyük öne ≤ 0,40; içe
−0,18…−0,26 aralığında ±14°/±28° Dmax'ı en aza indiren değer; O önden yuvarlaklığı ≥ ,95 × taban; köşe beyazı r3 değerini aşmayan
(r2 rapor §3). Tur 2 kör incelemesinde C'ye bağlanabilecek tek not hikmet yakın "K 0,97 yuvarlama yana kaymış" oldu. Bunun için
yeni ölçü `tests/_agizR/kose_kayma.py` yazıldı: sayfa.py çevrimdışı; D'ye ek olarak yana kayma K (açıklık ortası − dudak köşeleri
ortası, köşe eni oranı) ve kapsam (açıklık eni / köşe eni); açılar 0, ±14, ±28, ±40°.

| Konuşmacı | Model | öne/içe (r2 = r3) | Dmax ±14 taban → **r3** | Dmax ±28 taban → **r3** | Dmax ±40 taban → **r3** | Kmax taban → **r3** | kapsam min |
|---|---|---|---|---|---|---|---|
| nihat | nihat2 | ,40 / −,24 | ,109 → **,062** | ,153 → **,089** | ,182 → **,071** | ,047 → **,058** | ,89 |
| fatih, fatih12 | fatih | ,24 / −,18 | ,096 → **,066** | ,141 → **,103** | ,172 → **,118** | ,071 → **,062** | ,88 |
| hikmet | hikmet | ,40 / −,24 | ,090 → **,035** | ,143 → **,039** | ,181 → **,081** | ,022 → **,026** | ,90 |
| tolga | tolga2 | ,40 / −,24 | ,121 → **,082** | ,169 → **,056** | ,125 → **,083** | ,074 → **,081** | ,83 |
| theodoros | theodoros | ,40 / −,24 | ,168 → **,099** | ,242 → **,152** | ,274 → **,172** | ,035 → **,035** | ,91 |
| giustiniani | giustiniani2 | ,40 / −,24 | ,165 → **,118** | ,232 → **,131** | ,147 → **,109** | ,061 → **,062** | ,80 |
| imparator | imparator | ,40 / −,26 | ,071 → **,029** | ,095 → **,052** | ,102 → **,122** | ,041 → **,038** | ,86 |

(taban = POZ 0,16 / −0,26; ayrıntı r3/olcu/kose_kayma.txt, D_tablosu.txt; tur 2'nin ±14/±28 tablosu taban / r1 / r2 ile
r2/olcu/D_tablosu.txt.) Okuma: D her konuşmacıda ±14° ve ±28°'de tabanın altında. ±40°'de yalnız imparator tabanı aşıyor
(,102 → ,122), bu açı yakın kameranın dönüş aralığının (≤ 0,5 rad = 28,6°) dışında. Yana kayma (K) hikmet'te ,026: O
açıklığı dudak köşelerine göre yanda değil. Yakın şeritte görülen "yana kayık" görünüş kameranın yandan bakmasından (R105 ↔
önce R601 önden) ve başın dönük olmasından geliyor, köşe değerinden değil. Köşe değiştirmek için ölçülmüş bir neden olmadığından
C'de değişiklik yok. Bu yüzden YUZTASMA ve köşe beyazı girdileri (GLB, sayfa.py, veri.py, olcu.json, statik_poz.json) tur 2 ile
aynı md5 (§5).

## 4. Renk tablosu (oyuncu görüntüsü videosu, ağız kutusunun en koyu %20'si sRGB ortalaması + G/R)

Araç: `tests/_agizR/uzak_renk_r.py` (r1/r2 ile aynı kutu ve sınıf kuralı; `yuvarlak` = O/U karesi, bu turda eklendi), tablo
`araclar/renk_tablo3.py` → `r3/olcu/renk_tablosu.md`. Kaynak: önce = m58b (tur 1 ölçüsü), r2 = tur 2 sonra, **r3 = bu tur**.
Önce'nin O/U sütunu yok, çünkü tur 1'in önce videoları /dev/shm ile kayboldu. Sınıflar yalnız mp4'ten ölçülebiliyor. nihat3 ve
tolga14 r2'de ölçülmemişti (bu turda yeni satır). "koyu/ten L" = en koyu %20 açıklığın yanak tenine göre parlaklık oranı;
1'e yaklaştıkça açıklık tenle birleşir, 0'a yaklaştıkça kara delik.

| Çekim | önce açık | r2 açık | **r3 açık** | önce kapalı | r2 kapalı | **r3 kapalı** | r2 O/U | **r3 O/U** | koyu/ten L önce / r2 / **r3** |
|---|---|---|---|---|---|---|---|---|---|
| hikmet 1080 | (63,19,10) ,30 | (90,30,15) ,34 | **(120,55,30) ,46** | (146,71,44) ,49 | (172,88,53) ,51 | **(172,89,53) ,52** | (61,12,6) ,19 | **(74,20,7) ,27** | 0.14 / 0.27 / **0.44** |
| hikmet 1440 | (53,14,7) ,26 | (87,30,18) ,35 | **(115,52,30) ,45** | (133,58,34) ,44 | (164,81,48) ,50 | **(171,87,52) ,51** | — | **(61,14,6) ,23** | 0.11 / 0.30 / **0.48** |
| imparator 1080 | (36,7,5) ,20 | (47,14,10) ,29 | **(48,16,10) ,34** | (48,20,13) ,42 | (50,20,14) ,40 | **(52,21,14) ,40** | — | **—** | 0.25 / 0.30 / **0.35** |
| theodoros 1080 | (47,10,3) ,22 | (93,33,11) ,36 | **(106,48,15) ,45** | (91,35,10) ,38 | (102,46,12) ,45 | **(104,48,12) ,46** | (77,18,5) ,24 | **(89,32,9) ,36** | 0.11 / 0.24 / **0.28** |
| giustiniani 1080 | (23,1,3) ,03 | — | **(43,6,5) ,14** | (46,6,4) ,14 | — | **(51,11,7) ,21** | — | **(35,2,1) ,06** | 0.06 / — / **0.21** |
| fatih12 1080 | (53,5,1) ,09 | (61,7,1) ,11 | **(71,11,1) ,16** | (65,7,1) ,11 | (80,10,0) ,12 | **(80,9,0) ,12** | — | **(64,8,1) ,12** | 0.06 / 0.16 / **0.10** |
| fatih12 1440 | (35,2,1) ,04 | (48,4,1) ,08 | **(56,8,2) ,14** | (62,5,0) ,08 | (71,8,0) ,12 | **(72,8,0) ,12** | — | **(49,6,3) ,11** | 0.07 / 0.13 / **0.11** |
| nihat3 1080 | (67,25,18) ,37 | — | **(94,40,22) ,43** | (95,32,19) ,34 | — | **(94,41,24) ,44** | — | **(79,27,10) ,34** | 0.15 / — / **0.22** |
| tolga14 1080 | (72,25,13) ,36 | — | **(134,66,35) ,49** | (156,69,33) ,44 | — | **(171,90,44) ,53** | — | **(83,31,16) ,37** | 0.24 / — / **0.46** |

### 4.1 Okuma
- **Hedef (açık ağız en koyu %20 ≈ (60–80, 30–40, 25–35), G/R ≥ ,4):** G/R hikmet (1080 / 1440), tolga14, nihat3 ve theodoros
  açık ağızda ,43–,49 ile hedefte. Önce'de ,26–,37, r2'de ,34–,36 idi. Kara blok yok: koyu/ten L ,14 / ,27 → ,44 (hikmet 1080),
  ,24 → ,46 (tolga14). Kızıl leke yok. R ise hedefin üstünde (94–134): en koyu %20'ye diş ve dudağın açık iç yüzü giriyor. Bu,
  koyu bloğun ortadan kalkmasının bedeli (§7.2).
- **Kapalı ağız / ünsüz:** r2 ile r3 arasında fark ≤ 2 (hikmet, imparator, theodoros, fatih12). Değişiklik kapalı ağızda leke
  bırakmıyor. tolga14 ve nihat3'te kapalı sütun önce'ye göre farklı. Önce m58b ve kapalı ağız kutusuna dudak bandı giriyor;
  ruj değil. Kapalı G/R ,44–,53, ten tonunda.
- **O/U (yuvarlak):** hikmet 1080 ,19 → ,27, theodoros ,24 → ,36; tolga14 ,37, nihat3 ,34. Hedefin altında kalıyor, çünkü
  4–6 px'lik diskte 4:2:0 renk alt örneklemesi var (§2.2). Kayıpsız karede aynı O G/R ,49. Görünüşte r2'nin "kara yuvarlak
  delik"i kahve-bordo çerçeveli koyu yuvarlak oldu (R548, R323, R695).
- **imparator:** açık (48,16,10) ,34. Hedefin altında ama r2'den (,29) ve önce'den (,20) yüksek. Kapalı deri (52,21,14) ,40,
  yani sahne loş: açıklığın en koyu %20'si tenin en koyu %20'siyle aynı düzeyde. Şeritte kızıl leke yok.
- **fatih12 (bölüm 12):** sahne ışığı kızıl. Kapalı deri bile G/R ,08–,12, iç rengi sahne ışığı belirliyor.
  fatih12 açık G/R ,11 → ,16 (1080), ,08 → ,14 (1440). Arttı ama hedefin altında (§7.3).
- **giustiniani (26):** açık (23,1,3) ,03 → (43,6,5) ,14, kapalı ,14 → ,21, koyu/ten L ,06 → ,21: önce'nin simsiyah açıklığı
  kızıl-kahveye döndü. O/U (35,2,1) ,06 hâlâ koyu kızıl. Sahne ışığı kızıl (kırmızı pelerin, gece meşale ışığı) ve 4:2:0 etkisi
  birlikte. r2'de bu çekim yoktu (üç OOM, §7.7); bu turda ancak 5. denemede çekildi.

## 5. Denetimler (son kod, md5 r3/kod_sonra_agizQ.md5; araclar/akis_denetim3.sh)

| Denetim | Sonuç | Kayıt |
|---|---|---|
| PARSECHECK | PASS scripts=400 (kod dondurulunca da: parsecheck_on.log) | r3/olcu/parsecheck.log |
| YUZTEST | PASS hata=0 model=158 yuzlu=156 | r3/olcu/yuztest.log |
| AGIZBIRIM | PASS hata=0 | r3/olcu/agizbirim.log |
| tests/_agiz33h/zaman.tscn (D12B_K_COUNT2 D3_H_22 D26_G_01 D1P_T_10 D23_TH_01 D10A_N_FORM_3 D43O_F_DARK_B) | ZAMAN_TOPLAM kisa_unlu=116 tepe_tek_kare=39 tepe_yok=3 unsuz=84 unsuz_kapanmayan=18 **mbp_kare=290 mbp_acik_kare=0**; r2 ile birebir | r3/olcu/zaman.txt |
| YUZTASMA (tests/_agiz33g/tasma_once_sonra.py tam tarama, 156 model) | toplam **46 ≤ 46** (G33h r3). 156 modelin TASMAOS satırı r2 ile birebir (diff boş), artan model 0. Araç satırındaki "FAIL" g33g r1 (42) tabanına göre; tur 1–2'de de aynı | r3/olcu/tasma.txt |
| köşe beyazı (tools/agiz/kose_beyaz33g.py tam tarama) | **233 ≤ 233**, yeni_kusur=0; 156 modelin satırı r2 kose_beyaz_son ile birebir | r3/olcu/kose_beyaz.txt |
| gövde bit (tests/_agiz33e/govde_fark.py, g33g r1 kadro ↔ agizQ kadro) | GOVDE_TOPLAM **156/156 TAMAM** | r3/olcu/govde_fark.txt |
| --autotest 3 | PASS (3.3); SCRIPT ERROR 0, KAVRAMAAUDIT 0, VISAUDIT 0 | r3/olcu/autotest_3.log |
| --autotest 12 | PASS (12.1); SCRIPT ERROR 0, KAVRAMAAUDIT 0, VISAUDIT 0 | r3/olcu/autotest_12.log |
| CSV geri kare (araclar/csv_geri2.py, bu turun çekimleri) | **geri 0**: hikmet 1080 (BAS 196) ve 1440, tolga14 (327), nihat3 (196), fatih12 1080 ve 1440 (81), theodoros (266), giustiniani (232). imparator 12b: BAS yok, CSV ham konum, geri 18 (r2 24; aynı ham dizinin oyun dt'siyle oynatması r2/r3 süzgecinde geri 0, şerit bölgesinde sapma ≤ ,044 sn; §2.5). `_oom1` / `_basyok1` = kaybolan denemelerin boş kayıtları | r3/olcu/csv_geri.txt |
| g_deri.gd print | 29 = 29 (m58b); g_deri_yuz.gd 1 = 1 (YUZPERF, önceden var) | grep |
| tanı satırı/bayrağı | ağız dosyalarında yok ("tani" yalnız açıklama satırlarında ölçü dizini atfı); tanı yalnız tests/_agizR kopyalarında | grep |
| bağlar | 7 ağız dosyası `readlink -f` ile agizQ içinde; asıl ağaç / imp_w19'a yazılmadı | readlink |

## 6. Şeritler (r3/seritler/serit_<kod>.jpg; harita r3/harita.json, şerit klasörünün dışında)

Her şerit 12 kare. OYUNCU şeritleri `tests/_agizO/serit.py` ile (yüz kutusu kırpımı, en yakın komşu ×k), YAKIN şeritleri
`tests/_agiz33e/serit.py` ile yapıldı. Önce = m58b (OYUNCU, tur 1 çekimi) ve agizQ başı (YAKIN, tur 1 çekimi). Bu turda yeni çekilen
bütün sonra şeritlerini tam boy açtım ve ağız bölgesini ×3 büyüterek (gor3/z_*.png) baktım. Yeniden kodlanan 27 şeridi
(önce 18 + değişmeyen sonra 9) r2 kaynağıyla piksel olarak karşılaştırdım ve hepsine baktım (§2.4, r3/olcu/kodla_ozdeslik.txt).
Başlıklar doğru, yüz ortada, konuşan dönük değil.

**OYUNCU görüntüsü** (sonra = bu turun kodu d93b1da2 ile yeni çekim; fatih 43o hariç)

| Çekim (anahtar) | Çözünürlük | önce | **sonra** | yüz px / ×k | Sonra şeridinde gördüğüm |
|---|---|---|---|---|---|
| hikmet (D3_H_22) | 1920×1080 | R155 | **R548** | 64,6 / ×2 | r2'nin kara alt dudağı ("siyah ruj") gül kurusu-kahve; A/E'de diş + kahve iç; O (1,00) hâlâ küçük koyu yuvarlak, kahve çerçeveli |
| hikmet | 2560×1440 | R915 | **R231** | 86,0 / ×1 | kahve-bordo alt dudak + diş; O koyu yuvarlak, kara blok yok |
| imparator (D12B_K_COUNT2) | 1920×1080 | R644 | **R940** | 52,5 / ×2 | E/A/I'da diş + açık kahve-gül iç, ünsüzde ve sessizlikte kapalı, kızıl leke yok; 2,59 "ma[T]eş" açık (A geçişi, §4.1) |
| theodoros (D23_TH_01) | 1920×1080 | R250 | **R886** | 44,9 / ×2 | I/E'de diş + açık kahve iç, C/Ü (0,85 / 0,93) küçük yuvarlak kahve iç, M (0,99) kapalı |
| giustiniani (D26_G_01) | 1920×1080 | R467 | **R410** | 70,8 / ×2 | Ü/O (0,34–0,44) sakal içinde küçük yuvarlak açıklık, ortası koyu kızıl-kahve, çevresi dudak tonunda (önce R467'de simsiyah delik); A (0,51–0,65) üst dişler görünür, iç gül-mor; M (0,72 / 0,77) kapalı; bitişte kapalı |
| fatih12 (D12_F_01) | 1920×1080 | R727 | **R765** | 28,0 / ×3 | sakal içinde A (2,48–2,68) koyu kahve-kızıl açıklık; O/U çok küçük; sahne ışığı kızıl |
| fatih12 | 2560×1440 | R520 | **R745** | 37,7 / ×3 | A'da (2,51–2,65) sakal içinde dişli açık ağız, O/U küçük koyu açıklık, sessizlikte kapalı |
| nihat3 (D3_N_20) | 1920×1080 | R606 | **R695** | 74,6 / ×2 | O (2,89 / 2,97) bıyığın altında ayrı okunan kahve-bordo yuvarlak + alt dudak; A/I/E'de diş; r2'nin bıyıkla birleşen koyu bloğu yok; köşeler yukarıda (önce'de de) |
| tolga14 (D14_T_W1) | 1920×1080 | R442 | **R323** | 71,8 / ×2 | Ö (3,00 / 3,03) kahve-mor halkalı yuvarlak açıklık (r2'nin simsiyah diski yerine); E'de diş; alt dudak bandı hâlâ koyuca |
| fatih 43o (D43O_F_DARK_B) | 1920×1080 | R808 | **R839** | 4,5 / ×19 | ağız ≈ 1,3 px; kişi kameraya > 15 m (`UZAK` 15 m kapısı, g_deri_yuz.gd 80): ağız kemikleri dinlenmede, açıklık yok → görüntü bu turun değişikliğinden bağımsız; r2 R143'ün yeniden kodlanmışı |

**YAKIN plan (1280×720)**: değişen sabitler yakın yolu etkilemiyor (§2.4). Sonra şeritleri tur 2 videolarından yeniden kodlandı.

| Konuşmacı (anahtar) | önce | sonra |
|---|---|---|
| hikmet (D3_H_22) | R601 | R105 |
| nihat (D10A_N_FORM_3) | R253 | R715 |
| fatih (D43O_F_DARK_B) | R603 | R642 |
| fatih12 (D12_F_01) | R521 | R263 |
| tolga (D1P_T_10) | R692 | R174 |
| theodoros (D23_TH_01) | R279 | R478 |
| giustiniani (D26_G_01) | R573 | R912 |
| imparator (D12B_K_COUNT2) | R587 | R942 |

İptal edilen kodlar (incelemeye gitmez; r3/olcu/iptal_harita.json): R496 (tolga14) ve R503 (nihat3), yanlış t0 ile (0,35)
yapıldıkları için. Önce şeritleri 2,75 ve 2,8 sn'den başlıyor.

## 7. Bilinen zayıflıklar / açık kalanlar

1. **O/U videoda hâlâ koyu kızıl.** Kayıpsız karede O içi G/R ,49 (hedefte). Videoda ,23–,37'ye düşüyor, çünkü 4–6 px'lik diskte MJPEG
   4:2:0 renk alt örneklemesi var (§2.2). İç sabitleriyle kazanç ≤ ,06 G/R (hik4). Çekim yolunu önce/sonra adil kalsın diye
   değiştirmedim. Oyunda (kayıpsız ekran) O daha az kızıl görünür, ama şeritlerde koyu yuvarlak olarak kalıyor.
2. **Açık ağız en koyu %20 hedefin (R 60–80) üstünde** (hikmet 115–120, tolga 134, theodoros 106). Kutuda diş ve dudağın açık iç
   yüzü baskın. G/R hedefte (,43–,49). Kara blok yok, kızıl leke yok (KAPALI kare her tanıda birebir aynı).
3. **Sahne ışığı:** fatih12 (bölüm 12) ve giustiniani (26) sahnelerinde kapalı ağız derisi bile G/R ,12 / ,21. İç rengi sahne
   ışığı belirliyor. fatih12'de açık ağız G/R ,11 → ,16 (1080) ve ,08 → ,14 (1440) yükseldi; giustiniani ,03 → ,14. İkisi de kızıl
   kalıyor, giustiniani O/U ,06.
4. **YAKIN plandaki notlar bu turda ele alınmadı:** imparator "parlak kızıl iç", nihat "koyu bordo", tolga "koyu kırmızı dudak",
   fatih "E kapalıya yakın, pembe dudak ruj gibi", giustiniani "O/Ü yuvarlak değil", theodoros "M 1,02 açık" (kare evresi, tur 2
   §7.8). Görev bu turda E'yi uzak yolla sınırlıyor (yakın değişmesin ya da yalnız iyileşsin), C'de de ölçülmüş bir neden yok
   (§3). Yakın yolda renk değişikliği ayrı bir tur ister.
5. **imparator "T'de açık":** hiza doğru (şerit bölgesinde sapma ≤ ,044 sn). Açıklık, ünlüden ünsüze geçişte lip_sync biçim
   zamanlamasından geliyor; bu turda değişmedi.
6. **Çekim aracı (tests/_agizO/cek.gd, liste dışı):** 12b'de BAS basılmıyor, CSV ham konum (geri 18). Oynatmayla doğrulandı (§5).
7. **Süreç kayıpları:** giustiniani oyun çekimi 12:56'da (BAS 232'den hemen sonra), imparator 13:14'te cgroup OOM ile öldü (başka
   iş akışlarıyla ortak 13,67 GB bellek sınırı). Sonra büyük sahneleri tek başına çektim. giustiniani (26) beş denemede çekildi:
   ¼ ölçekte 34 dk'da 95 kare (yük 20–25; 5400 sn'lik zaman aşımı BAS'tan önce dolacaktı, kendi zincirimi durdurdum); 3B kapalı
   kurulumla (aşağıda 9) 222 kare 5 dk'da, ama tam ölçeğe geçince 223. karede OOM; sonra BAS 232 + 21 karede OOM (kısmi video,
   şerite yetmedi, renk r3/olcu/kismi_oom3_*); beşincisi (TAM 231, QA 266) tamamlandı. Kayıtlar cekim/r3_sonra_1080/ham/
   giustiniani_{oom1,yavas1,oom2,oom3}*. theodoros'un ilk denemesinde satır 332 kareye
   kadar başlamadı (Hud duvar saati terimi, yük 19). İkinci denemede BAS 266 (r1/r2 ile aynı). nihat3 yeniden çekimi bir kez
   tests/_agizR/cek.sh'nin "eski mp4 varsa AVI'yi sil" satırı yüzünden kayboldu. Bunun için akış araclar/akis_r3b.sh yeniden çekimde
   eski videoyu önce siliyor.
8. **nihat3 sürekli sırıtma** (köşeler yukarı) önce şeridinde de var: doku/ifade, ağız kodu değil.
9. **Çekim hızlandırma** (tests/_agizR/cek_hizli.gd): BAS'tan önceki kurulum kareleri ¼ 3B ölçekle çiziliyor. Yalnız giustiniani'de
   (`UC_KAPALI=1`, `--uc_kapali`) 3B hiç çizilmiyor (`Viewport.disable_3d`); tam ölçek 231'de, BAS'tan 1 kare önce. Yüz sistemi
   ekranda olmayı frustum hesabıyla buluyor (g_deri_yuz.gd 318), çizimden bağımsız. Bu kareler kesimde atılıyor; BAS karesi r2 ile
   aynı (hikmet 196, tolga 327, nihat3 196, fatih12 81, theodoros 266, giustiniani 232 = r1 ve r2'nin OOM denemesi). imparator'da
   kesim 56'dan, TAM 50 < 56. Şerit ve renk karelerinin hepsi tam ölçek.
