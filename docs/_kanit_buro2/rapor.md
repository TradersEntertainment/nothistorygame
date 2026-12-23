# BÜRO 2 · Nihat'ın odası — rapor

Kaynak: `docs/_ajan/blender/buro/{ofis,ek,ek2,ek3,bmalz,desen2,isik}.py`; pişirme `docs/_ajan/blender/pisir3.py`, `buro/isik_takim2.sh`. Küçük deneme projesi: `buro/kucuk/`.

## Kod farkları (ana oturum birleştirirken baksın)
| Dosya | Fark | Neden |
|---|---|---|
| `scripts/level/buro_model.gd` | parça listesine `"zemin"`, `"duvar"` eklendi (tek satır) | parke+halı tek kuşbakışı doku; duvar eşyası ayrı atlas |
| `scripts/level/bureau.gd` | pnömatik boru ve kapsül (-1.0, ·, 4.6) → (-0.62, ·, 4.66); kol (-0.78, 0.87, 4.6) → (-0.92, 0.87, 4.66); `bur_tube` alanı → (-0.72, 1.25, 4.66); fırlayan boş kapsül → (-0.62, 1.0, 4.66) | boru kurucu portresini ikiye bölüyordu (madde 5). Bölüm 3 ve 14 yalnız `position:y` oynatıyor, onlara dokunulmadı |
| `scripts/level/bureau.gd` | eski Props bankacı lambası x -0.35 → -0.27 | `CEVRE3D` kapalıyken de iki görünüm aynı yerde kalsın |
| `scripts/level/bureau.gd` | oda modeli açıkken odanın `Label3D`'leri `ALPHA_CUT_DISABLED` | `Props.label` sert alfa kesimi (`ALPHA_CUT_DISCARD`) harf kenarını dişliyordu. Ortak işleve dokunulmadı; bütün oyunda istenirse orada değişir |
| `scripts/level/bureau.gd` | yeni `_ofis_ince_ayar(yeni)`: aynı yazıların tipine mipmap'li kopya; `get_viewport().positional_shadow_atlas_quad_0 = SUBDIV_1` | uzaktaki yazı titreşimi; sarkıtın gölge haritası atlasın bütün çeyreğini kullansın |
| `scripts/level/buro_model.gd` | aynı listeye `"yer"` eklendi | ek 4 madde 7: ayakkabılık, dosya yığını, vantilatör, terlik, gazete balyası |
| `scripts/level/bureau.gd` | `_ofis_ince_ayar`: oda malzemelerine `sapka = (-0.05, 0.30)`; küre ve çekmece gölge atmaz | abajurun kesimi genişledi: tavandaki ışık halkası ve rozetteki sıcak nokta kalktı |
| `docs/_ajan/blender/golge_pis.py` (yeni), `paket.py`, `golge_govde.py` | duran eşyanın sarkıt gölgesi 13 cm yarıçaplı lambayla pişer, `paket.py` onu `orm.r` ile çarpar; `mob_g`/`esya_g` tek küçük üçgene indi | küp gölge haritası boru ve minderin gölgesini bıçak gibi kesiyordu. Gerçek zamanlı gölgeyi artık yalnız kişi (ve odanın kabuğu) düşürür |
| `scripts/level/buro_kisi.gd` (yeni) + `bureau.gd` 6 satır | kişiye düşen iki geniş pencere lambası kapatılır, yerine bel üstüne bakan iki dar spot (sarkıtın en çok dörtte biri), halıdan kırmızımsı dolgu, ayak altında yumuşak temas gölgesi | ek 4 madde 1 (`buro_model.gd`'deki lambalara dokunulmadı) |
| `assets/shaders/time_window_ofis.gdshader` (yeni) + `bureau.gd` 1 satır | Nihat'ın penceresi net kenarlı manzarayı kullanır; oda modeli kapalıyken eskisi | ek 4 madde 3. Ortak `time_window.gdshader` (koridor kapıları, atrium) değişmedi; beğenilirse orada da kullanılabilir, parametreleri aynı |
| `docs/_ajan/blender/paket.py` | JPEG kalite 91/88/92; pişmiş ışık (`_is*.exr`) 7 bit kesire yuvarlanıyor (en çok %0,4 hata) | boyut sınırı 115 MB; çözünürlük düşürülmedi |

`mekan_model.gd` değiştirilmedi.
| `scripts/level/bureau.gd` | oda modelinde kurucu çerçevesi x -1,5 → -1,90; künyesi 0,32 × 0,074 m, "KURUCU" yazısı 0,27 m; `bur_founder` alanı aynı x'e | FORM Z-1 ile kurucu arasında boruya boşluk; künye 4 m'den okunur. Eski kutulu oda değişmez |
| `scripts/level/bureau.gd` | yeni sabit `OF_CAM_UST = 1,42`: oda modelinde `capsule` 2,9 m yerine buradan iner, `_of_tube_use`'un boş kapsülü 2,95 yerine buraya kadar çıkar | hat artık gözetleme camının üstünde duvara kırılıyor (ek 5 madde 2); kapsül 2,9 m'den havada düşerdi. `chapter3.gd` ve `chapter14.gd` değişmedi: ikisi de kapsülün o anki yerinden başlıyor |
| `scripts/level/bureau.gd` | `OF_SAPKA` (-0,05, 0,30) → (-1,50, 0,0); yeni `OF_HAVUZ = 2,3`: `_ofis_ince_ayar` sarkıtın gerçek zamanlı gücünü bununla çarpar (`buro_model.gd`'ye dokunulmadı) | tek ana ışık: masanın ve halının ortası tam, halının kenarı yarı, duvarın üst yarısı hiç (ek 5 madde 1) |
| `scripts/level/bureau.gd` 2 satır + `assets/models/g/mekan_b1/buro/pencere_cag.jpg`, `pencere_cag_m.png` | pencere gölgelendiricisine dokuz yüzen adanın atlası | adalar düz çizim değil: `manzara.py` kendi üç boyutlu modellerini gün batımı ışığında pişirir |

## Kararlar
- **Duvar saati (madde 10):** görev "akrep ve yelkovan görünür" diyor; seslendirilmiş `D3_N_LOOK_CLOCK` ("Akrep yok, yelkovan yok…") ve `BUR_CLOCKKNOB` tersini söylüyor. İbre konmadı, kadranda ibrelerin solmamış izi var. Rakamlar gerçek Romen rakamı.
- **Kurucu çerçevesi:** `BUR_FOUNDER` "Fotoğraf yok; yalnızca daha az solmuş bir dikdörtgen" → solmuş kumaşta koyu dikdörtgen ve boş fotoğraf köşelikleri.
- **Gizli parçalar:** `dosya` ve `kapsul` oyunda başta görünmez; öbür grupların ışığı pişerken sahnede değiller (eskiden boş yere hayalet gölge düşüyordu).

## Ek 1 denetimi (tur 2 kareleri, tam boy, madde madde)
| Madde | Sonuç |
|---|---|
| 1. sepet kâğıdında sarı parlak leke | yok (`masa` 1430,640): mat kâğıt, yazılı |
| 2. parkede/masa altında beyaz kıymık | yok (`masa` 200,600; `dolap` 1100,700): pah küçüldü, cila pürüzü en az 0,38 |
| 3. koltuk sırtında duvara bitişik beyaz piksel | yok (`masa` 960–1040,260) |
| 4. sümen köşesinde toz gibi yıpranma | yok; yıpranma kenarda koyu |
| 5. kiriş yan yüzünde kesik beyaz çizgi | yok (`oyuncu` 760,100) |

## Ek 3 denetimi: pencere yanağı
Dört eğik kamera (`bak2.py` `y_yanak1..4`), arka yüzleri mor boyayan denetim: **duvar kalınlığı dolu, dışarısı sızmıyor**, yanak ve denizlik yüzleri doğru yöne bakıyor. Mor çıkan tek yer iki perdenin pencereye bakan dik kenarıydı (143–641 teksel); kenarlar arkaya kıvrıldı, denetim 0–7 tekselde. Büronun öteki dört hüküm kamerasında ters yüz 0–1 teksel.

## Ek 4
| Madde | Yapılan |
|---|---|
| 1. Nihat odaya ait durmuyor | `buro_kisi.gd` (yukarıdaki tablo) |
| 2. kapı boşluğu düz mor | `koridor.py`: koridorun oyundaki ölçü/renk/kapı düzeniyle pişmiş görüntüsü. **Yalnız deneme projesinin sahne arkası**; oyunda koridoru hâlâ `bureau.gd` kutularla kurar, orası bu işin dışında |
| 3. pencerenin dışı bulanık | `time_window_ofis.gdshader` |
| 4. sarkıtın içi sarı-yeşil | iç yüz sıcak beyaz, ampul seçiliyor, kenar bileziği koyu emaye |
| 5. masa damarı | `bmalz.tabla()`: uzun kenar boyunca, dört tahta, fincan izi, kenar aşınması; ön aynalarda düşey |
| 6. lambri çizgisi | kir payı 0,65 → 0,30; olukta üst üste binen karartma `paket.py`'de yatıştırıldı |
| 7. boş yerler | `ek4.yerde()`: kapının solunda vantilatör, dosya yığını, ayakkabılık; sedirin önünde terlik, gazete balyası. Hepsi duvardan/sedirden en çok 24–28 cm |

## Ek 5
| Madde | Yapılan |
|---|---|
| 1. ışık | `isik.py` baştan: ana ışık sarkıt; dolgular yaklaşık dörtte bire indi; pencere moru ve pembesi dar huzme (minder, perdenin iç kenarı, küre, pencere önü); bankacı lambası yeşil-beyaz. Ölçü aşağıda |
| 2. boru | istasyon yerinde; hat 2,1 m'den sonra geniş yayla duvara kırılır, FORM Z-1 ile kurucu arasında tavana girer (yay daha alçaktan başlayınca `geri`de pencerenin üstünü örtüyordu; 2,1 m'nin altında kırılsa oyuncunun başından geçerdi). Kurucu ve gölge portre batıya kaydı, `dolap`ta çerçeveye değmez. Çap 8,8 → 5,5 cm. Batı duvarına giden yan kol kalktı |
| 3. pencere | ön ada koyu ve keskin, arka iki kademe puslu; camda sarkıtın ayna yansıması (kamerayla kayar); denizlikte pencere ışığı pişmiş |
| 4. halı | doygunluk ve karşıtlık %26 indi, kapı–masa yolunda aşınma, saçakta boy ve yön düzensizliği, kopmuş demetler |
| 5. koridor | düz, karanlık, tek uzak lamba, damalı zemin (deneme projesinin sahne arkası) |
| 6. ibre izi | karşıtlık 0,32 katına indi, kenarı yumuşadı |
| 7. masa altı, palto | ön perde döşemeye indi, `temas_pis.py` eşyanın dibine temas gölgesi pişirir; palto askıdan çıktı, ilmeğinden çengele asılı, omuzları düşük |

## Ek 6 (tur 4)
| Dosya | Fark | Neden |
|---|---|---|
| `scripts/level/bureau.gd` | `NIHAT_OFFICE_POS` (1,5 · 3,3) → (1,80 · 4,15) | üç bölüm (17, 27, Edirne ara bölümü) aynı sabiti kullanır. Eski yerde Nihat pencerenin üçte birini kapatıyor, `geri` karesinde kapsül makinesinin tam arkasında duruyordu (dört kör eleştirmenin dördü yazdı). Yeni yer masanın ucu; damga, panjur ipi ve masanın batı yanı açık kalır |
| `scripts/level/bureau.gd` | kurucu çerçevesi x −1,90 → −1,50 | resim lambasıyla aynı eksende |
| `scripts/level/buro_kisi.gd` | sarkıtın kişi payı ana ışık (gölgeli), oda ortam ışığı kısık; pencere yanından pembe kenar + pişmiş gün batımı huzmesiyle aynı yönden yan ışık; ayak altında dar, halı renginde temas gölgesi; lambadan uzağa yumuşak gölge | Nihat düz ve yapıştırılmış duruyordu; ayağının altı siyah lekeydi |
| `assets/shaders/buro_huzme.gdshader` (yeni) | pencereden giren huzmenin havadaki tozu; duvardaki izi pişmiş ışıkta | gün batımı odaya girsin |
| `isik.py`, `karis.py`, `agirlik.json` | lambalar 15 gruba ayrıldı, her grup yarım boy ayrı pişti; karışım ağırlıkla yapılır | üç yorum (sarkıt / masa lambası / gün batımı) aynı gün denendi; iki kör eleştirmen de gün batımını seçti (7,5/7,5/6,5) |
| `kenar.py` (yeni), `paket.py` | ışık haritasında bitişik adadan sızan ışık onarılır, ince adaların UV'si içeri çekilir | kornişte ve kapı üstünde pembe çizgi vardı |
| `paket.py` | oda ışığı 1536 → 1280, eşya kabartması 3072 → 2048, renk kalitesi 88 (yazılı eşyada 91) | klasör sınırı 95 MB |

`buro_model.gd` ve `mekan_model.gd` bu turda değiştirilmedi. `geri` karesindeki koridor hâlâ yalnız deneme projesinin arkasıdır (`koridor.py`); oyundaki koridoru `bureau.gd` kurar.

## Tur 5 (ana oturum birleştirirken baksın)
| Dosya | Ne değişti | Neden |
|---|---|---|
| `assets/shaders/time_window_ofis.gdshader`, `pencere_gok.jpg`, `pencere_deniz.png`, `pencere_cark.png` (yeni) | pencere manzarası baştan: pişmiş gök, üç kademe bulut denizi, tek kahraman ada, bulutlardan çıkan çark, sisli uzak adalar | kullanıcı isteği ("cam manzarası daha iyi yapılabilir"); iki eleştirmen de adaların ve çarkların üst üste bindiğini yazdı |
| `bulut.py`, `gok.py`, `cark_doku.py` (yeni, `docs/_ajan/blender/buro`) | üç dokunun kaynağı; kendi modelimiz, hazır görsel yok | yeniden üretilebilsin |
| `scripts/level/bureau.gd` | `OF_YANSI`: parça başına yansıma payı (`yansi_guc`); pencereye üç yeni doku; `NIHAT_OFFICE_POS` (1,54; 0; 4,09) | cila, boya, pirinç ve kumaş birbirinden ayrılsın; Nihat masaya binmesin |
| `ofis.py`, `ek.py`, `ek3.py`, `bmalz.py`, `desen3.py` | halı petrol ve şarap tonunda, 2 cm kalın; masa önü tek ceviz; lambri saten boya; palto deve tüyü; korniş profilindeki ince şerit yok | masa, halı ve perde aynı kızıl kahveydi |
| `paket.py`, `kenar.py` | ahşapta kızıl kayma kalktı; kornişte ışık boyuna yumuşar; `agirlik.json` içinde `ton` sözlüğü | kornişteki mavimsi leke |

Kareler deneme projesinde çekildi: Nihat'ın gövdesi `wip/kolel43` dalından, ışığı G36 düzeniyle. `geri` karesindeki koridor yalnız deneme projesinin arkasıdır. Kör setlerdeki çapa kareleri `wip/batarya40` dalından okundu, bu dala konmadı.

## Eleştirmen turları (kör, üretimde görev almamış iki eleştirmen)
| Tur | Eleştirmen | oyuncu | giris | pencere | masa | dolap | geri | ort. |
|---|---|---|---|---|---|---|---|---|
| 1 (yarım boy ışık) | A | 6,5 | 6,5 | 6,5 | 7 | 6 | 6 | 6,4 |
| 1 (yarım boy ışık) | B | 6,5 | 6,5 | 6,5 | 6,5 | 6 | 5,5 | 6,25 |
| 2 (yarım boy ışık) | A | 7 | 7 | 6,5 | 7 | 6,5 | 6 | 6,7 |
| 2 (yarım boy ışık) | B | 7 | 7 | 6,5 | 7 | 7 | 6 | 6,75 |
| 3 (tam boy ışık) | A | 6,5 | 7 | 6,5 | 7 | 7 | 6 | 6,7 |
| 3 (tam boy ışık) | B | 6,5 | 7 | 6 | 7 | 7 | 6 | 6,6 |
| 4 ara 1 (yarım boy, kişili) | A | 6,5 | 7 | 6,5 | 7,5 | 6,5 | 7 | 6,8 |
| 4 ara 1 (yarım boy, kişili) | B | 7 | 7 | 7 | 7,5 | 6,5 | 6,5 | 6,9 |
| 4 ara 2 (yarım boy, kişili) | A | 6,5 | 7 | 7 | 7 | 6,5 | 7 | 6,8 |
| 4 ara 2 (yarım boy, kişili) | B | 7 | 7,5 | 7 | 7,5 | 6,5 | 7 | 7,1 |
| 4 ara 3 (yarım boy, kişili) | A | 7 | 7,5 | 7 | 7,5 | 7 | 7 | 7,2 |
| 4 ara 3 (yarım boy, kişili) | B | 7,5 | 7,5 | 7 | 7,5 | 7 | 6,5 | 7,2 |
| 4 ara 4 yeni (yarım boy, kişisiz, karışık set) | A | 7 | 7 | 7 | 7,5 | 6,5 | 7 | 7 |
| 4 ara 4 önceki (aynı set) | A | 7,5 | 7,5 | 7 | 7,5 | 7,5 | 6,5 | 7,3 |
| 4 ara 4 yeni | B | 7 | 7 | 7 | 7,5 | 6,5 | 7,5 | 7,1 |
| 4 ara 4 önceki | B | 7 | 7 | 7 | 7 | 6,5 | 7 | 6,9 |
| 4 ara 5 yeni (yarım boy, kişisiz, karışık set) | A | 7 | 7,5 | 7,5 | 7,5 | 7,5 | 7,5 | 7,4 |
| 4 ara 5 önceki (aynı set) | A | 6,5 | 7 | 7 | 7 | 6,5 | 7 | 6,8 |
| 4 ara 5 yeni | B | 7 | 7,5 | 7,5 | 7,5 | 7,5 | 7,5 | 7,4 |
| 4 ara 5 önceki | B | 6,5 | 7 | 6,5 | 7 | 6,5 | 7 | 6,8 |
| **4 tam boy yeni** (kişisiz, çapalı set; oturum sayılır) | A | 7,5 | 8 | 8 | 7 | 7,5 | 7,5 | 7,6 |
| 4 tam boy, önceki (aynı set) | A | 7 | 7,5 | 7 | 7,5 | 7 | 7 | 7,2 |
| **4 tam boy yeni** (çapalı set; oturum sayılır) | B | 7,5 | 7 | 7,5 | 7,5 | 7 | 7,5 | 7,3 |
| 4 tam boy, önceki | B | 7 | 7,5 | 7 | 7,5 | 7 | 7 | 7,2 |
| **5 tam boy yeni** (çapalı set; oturum SAYILMAZ, çapa kayma farkı 1,0) | A | 8 | 8 | 8 | 8 | 8 | 8 | 8,0 |
| 5 tam boy, önceki (= tur 4) | A | 7,5 | 7 | 7 | 7,5 | 7,5 | 7,5 | 7,3 |
| **5 tam boy yeni** (çapalı set; oturum sayılır) | B | 8 | 8 | 8 | 8,25 | 7,75 | 7,75 | 7,96 |
| 5 tam boy, önceki (= tur 4) | B | 7,25 | 7 | 7,25 | 7,5 | 7 | 7 | 7,2 |

Tur 1'de ikisinin de yazdığı kusurlar: borunun gölgesi sert ve kenarı kırık; ışıkta öncelik yok, tek kehribar; sarkıtın içi patlak, tavanda kahverengi halka; batı duvarının önü boş; kapsül makinesinin arkası boş kutu; dosya dolabı düz; palto içi dolu gibi; büyüteç camı turuncu disk; masa ahşabı bulanık; halı fazla bağırıyor; KURUCU levhası okunmuyor.

Tur 2'de ortak kusurlar: koridor görüntüsünde kaynağı belirsiz oval ışık; pnömatik boru `dolap`ta kurucu çerçevesini, `geri`de pencereyi bölüyor; pencere manzarası karton gibi düz ve ışığı odaya girmiyor; temas gölgeleri zayıf; masa altında aydınlık parke; halı masadan baskın; palto içi dolu gibi; boru camı düz; daktilo kâğıdı soluk.

Tur 3'te ortak kusurlar: Nihat odanın ışığını almıyor (pencere tarafında kenar ışığı yok, yönlü gölgesi zayıf); kapı ardı kara delik; sahipsiz izler (masanın arkasındaki yatay ışık çizgisi: duvara 10 cm yakın dolgu lambası; kurucu yanındaki dikdörtgen ve kiriş altındaki yuvarlak: çerçeve ve boru taşınmadan pişmiş kir); `geri`de boru Nihat'ı ve pencereyi bölüyor; masa odakta değil, bankacı lambası yanmıyor gibi; halı baskın, saçağı kırık çizgi; arka duvar ölü; pencere dışı `pencere` ve `geri`de okunmuyor; koltuk kolu mumsu, ıstampa düz kırmızı, ön panel damarı bulanık.
