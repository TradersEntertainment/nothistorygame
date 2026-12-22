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

## Kararlar
- **Duvar saati (madde 10):** görev "akrep ve yelkovan görünür" diyor; seslendirilmiş `D3_N_LOOK_CLOCK` ("Akrep yok, yelkovan yok…") ve `BUR_CLOCKKNOB` tersini söylüyor. İbre konmadı, kadranda ibrelerin solmamış izi var. Rakamlar gerçek Romen rakamı.
- **Kurucu çerçevesi:** `BUR_FOUNDER` "Fotoğraf yok; yalnızca daha az solmuş bir dikdörtgen" → solmuş kumaşta koyu dikdörtgen ve boş fotoğraf köşelikleri.
- **Gizli parçalar:** `dosya` ve `kapsul` oyunda başta görünmez; öbür grupların ışığı pişerken sahnede değiller (eskiden boş yere hayalet gölge düşüyordu).

## Eleştirmen turları (kör, üretimde görev almamış iki eleştirmen)
| Tur | Eleştirmen | oyuncu | giris | pencere | masa | dolap | geri | ort. |
|---|---|---|---|---|---|---|---|---|
| 1 (yarım boy ışık) | A | 6,5 | 6,5 | 6,5 | 7 | 6 | 6 | 6,4 |
| 1 (yarım boy ışık) | B | 6,5 | 6,5 | 6,5 | 6,5 | 6 | 5,5 | 6,25 |

Tur 1'de ikisinin de yazdığı kusurlar: borunun gölgesi sert ve kenarı kırık; ışıkta öncelik yok, tek kehribar; sarkıtın içi patlak, tavanda kahverengi halka; batı duvarının önü boş; kapsül makinesinin arkası boş kutu; dosya dolabı düz; palto içi dolu gibi; büyüteç camı turuncu disk; masa ahşabı bulanık; halı fazla bağırıyor; KURUCU levhası okunmuyor.
