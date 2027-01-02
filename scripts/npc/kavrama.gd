extends RefCounted
## G27 KAVRAMA: parmaklı kadro modellerinin (L_|R_ + Thumb|Index|Middle|Ring|Pinky + 1..4, avuç ortası L_Avuc|R_Avuc)
## eli. KARAR 1: eşya Rig pivotunda kalır, EL EŞYAYA GİDER. Bu dosya üç şey verir:
##   1. el_bilgi: model ve el başına bir kez (önbellekli) dinlenmedeki el çerçevesi (boğum hattı k0: serçeden işarete,
##      parmak yönü f0: Middle1→Middle4, avuç normali n0: avucun baktığı yan; T-pozda aşağı), avuç ortasının el kemiği
##      uzayındaki yeri ve her parmak ekleminin kıvırma ekseni (dünya ekseni = parmak yönü × avuç normali, kemiğin dinlenme
##      uzayına çevrilir; pozitif açı parmağı avuca büker; Tripo kemiklerinin yerel eksenleri parmaktan parmağa farklı).
##   2. parmak_yaz: tutuş türüne göre parmak pozu. Güç tutuşunda açılar kabza yarıçapından hesaplanır: parmak, avuç
##      ortasına dayanan silindirin çevresine (2B, parmak düzleminde) eklem eklem sarılır; başparmak karşıdan kapanır.
##   3. el_hedef: eşyanın kabza noktası P ve ekseni A (uç yönü) için el kemiğinin iskelet uzayındaki hedef konumu ve
##      küresel dönmesi: boğum hattı A'ya, parmak yönü ön kolun A'ya dik izdüşümüne hizalanır; avuç ortası kabzanın
##      yüzeyinde (P − n × (r + avuç kalınlığı)).
## Kalibrasyon tablosu (TABLO): eşyanın KENDİ uzayında (eşya kök düğümü; metre): eksen (uç yönü), kabza aralığı [a, b]
## (sabit kabzada a = b), yarıçap r, tutuş türü, seçim ("yakin": bebeğin avucuna en yakın; "ideal": dirsek bükük rahat
## tutuş noktasına en yakın, uzun saplarda), boy (oyun boyu; KARAR 5) ve gerçek boy (ayrı sütun). Eşya düğümü kuran
## dosyada set_meta("esya_tur", <anahtar>) alır (DÜZELTME 10); kalkan Rig.arm_shield'den tanınır.

const Bekle := preload("res://scripts/veri/bekle.gd")
const PARMAK := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
## Avucun yarı kalınlığı (m): avuç ortası kemiği elin ortasında; kabza avucun yüzeyine dayanır
const AVUC_YARI := 0.014
## Parmak yarı kalınlığı (m): sarılan silindirin yarıçapına eklenir
const PARMAK_YARI := 0.009
## Rahat el (Hedef 1): kök, orta, uç eklem; başparmak hafif içe.
## 0.99.144 inceleme13 (43o Fatih konuşurken, iki ajan 4–6/10: "parmaklar yelpaze gibi açık", "tek tip kıvrım"): dört
## parmak aynı açıyla (20/26/12) bükülüyordu, el düz bir tarak gibi okunuyordu. Doğal rahat elde kıvrım işaretten serçeye
## artar; başparmak avucun önüne hafif gelir (eski 8/10/6 ve 12° karşıtlıkla jestte dikine kalkıyordu)
## inceleme15 (43o Fatih konuşurken, iki ajan ve sahibi: "eli çok açık", "yelpaze/pençe"): merdiven dikti (işaret 12 → serçe
## 32) ve fatih.glb'nin serçesi dinlenmede zaten 25° kıvrıktı (aşağıda cik0): Fatih'in kirişleri işaret 24 → serçe 85°'ye
## açılıyordu. Kök eklem artık dinlenme ön-kıvrımından arındırılmış (el_bilgi) ve merdiven düz: beş modelde kirişler
## işaret 30–34, orta 35–40, yüzük 40–44, serçe 45–52°.
const RAHAT := {"Index": [16.0, 22.0, 12.0], "Middle": [18.0, 26.0, 12.0], "Ring": [22.0, 28.0, 13.0],
	"Pinky": [26.0, 32.0, 14.0]}
## Rahat başparmak: uç eklemleri hafif bükük, avuç düzleminde işarete doğru yanlar (RAHAT_BAS_YAN; eskisi 8/10/6 ve dikine
## kalkan başparmakla jestte "başparmak yukarı" okunuyordu)
const RAHAT_BAS := [12.0, 28.0, 22.0]
const RAHAT_BAS_YAN := -12.0
## Güç tutuşunda başparmak (kabzayı karşıdan kapar)
const GUC_BAS := [30.0, 30.0, 25.0]
## Başparmak karşıtlığı (derece): rahat elde hafif, güç tutuşunda kabzanın altına
const KARSI_RAHAT := 20.0
const KARSI_GUC := 45.0
## W20 FX-D AÇIK EL (irkilme: 3 Hikmet D3_H_17 "gevşek yumruk"): "acik" pozu rahat elin kıvrımının r_s katı (0 düz, 1 rahat;
## başparmak ve karşıtlık yarı yarıya). İrkilen insanın eli açılır: parmaklar hafif kıvrık, yumruk değil. GDeri kıvrım
## katını kare kare yaklaştırır (sıçramasız açılıp kapanır). Önbellek anahtarı r_s ile (GDeri 0,05 adımla verir)
const ACIK_BAS_PAY := 0.5
## W20 FX-A JEST ELİ (çürütücü 3: "jest eli hâlâ yumruk"): konuşurken anlatan el. "acik" (rahat kıvrımın katı) dört parmağı bitişik
## ve eşit bükük bırakıyordu: el eldiven gibi, parmak boyunca bakan kamerada yumruk. Anlatan elde kıvrım işaretten serçeye
## artar, parmaklar hafif yelpaze (JEST_YAN: orta parmaktan uzağa, derece), başparmak işaretten ayrı (JEST_BAS_ACI). r_s: 1 rahat,
## 0 tam jest eli
const JEST_PARMAK := {"Index": [5.0, 11.0, 7.0], "Middle": [11.0, 17.0, 9.0], "Ring": [18.0, 23.0, 11.0], "Pinky": [23.0, 26.0, 12.0]}
const JEST_YAN := {"Index": 5.0, "Ring": 4.0, "Pinky": 9.0}
const JEST_BAS_ACI := 45.0
## G38 EL DİLİ: jest elinin biçimleri [parmak eklemleri, yelpaze katı, başparmak açısı]: 1 kesme (parmaklar düz, yan yana), 2 cımbız (işaret ve
## orta başparmağa kapanır, öbürleri gevşek), 3 işaret (işaret uzun, öbürleri avuçta). Ağırlıkla jest elinden (JEST_PARMAK) geçilir
const JEST_BICIM := {
	1: [{"Index": [6.0, 7.0, 4.0], "Middle": [7.0, 8.0, 4.0], "Ring": [9.0, 9.0, 5.0], "Pinky": [11.0, 11.0, 6.0]}, 0.15, 30.0],
	2: [{"Index": [50.0, 48.0, 20.0], "Middle": [54.0, 50.0, 22.0], "Ring": [28.0, 24.0, 12.0], "Pinky": [20.0, 20.0, 10.0]}, 0.8, 24.0],
	3: [{"Index": [2.0, 6.0, 4.0], "Middle": [68.0, 86.0, 46.0], "Ring": [74.0, 90.0, 46.0], "Pinky": [76.0, 88.0, 46.0]}, 0.2, 26.0]}
const YASSI_BAS := [-30.0, -20.0, -5.0]

const TABLO := {
	# Mızrak (Soldier.equip 2,7 m; Person.equip 2,6 m): sap yerel +Y, sapın elde tutulabilir aralığı
	"spear": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 1.1, "r": 0.024, "sec": "ideal", "boy": 2.7, "gercek": 2.5},
	# Kılıç (Blades.kilij: kabza -0,10..0,06, balçak 0,07; silah_kilic modeli: kabza -0,10..-0,02, balçak 0,036)
	# 0.99.141 (Fable: kabza sargısı parmakların arasından taşıyor): kılıç, spathion ve meşalede r modelin kabzası (tutuş
	# bölgesinde ölçülen yarıçap 2,9 / 3,0 / 3,1 cm; tablo 2,1 / 2,0 / 2,6 cm varsayıyordu)
	"sword": {"tur": "guc", "eksen": Vector3.UP, "a": -0.065, "b": -0.045, "r": 0.029, "sec": "yakin", "boy": 0.95, "gercek": 0.9},
	# Bizans kılıcı (Blades.spathion: kabza -0,095..0,055, balçak 0,07; silah_spathion: kabza -0,05..0,0, balçak 0,054)
	"spathion": {"tur": "guc", "eksen": Vector3.UP, "a": -0.035, "b": -0.01, "r": 0.03, "sec": "yakin", "boy": 1.0, "gercek": 0.9},
	# Balta (Soldier.equip): sap -0,15..0,75, baş üstte. 0.99.141: r modelin sapı (esya_balta tutuşta ~3,4 cm; 2,5 cm
	# varsayılınca parmaklar sapın içine giriyordu, Fable)
	"axe": {"tur": "guc", "eksen": Vector3.UP, "a": -0.08, "b": 0.12, "r": 0.033, "sec": "yakin", "egim": 0.9, "boy": 0.9, "gercek": 0.8},
	# Meşale (Soldier.equip): sap -0,145..0,805, sargı üstte
	"torch": {"tur": "guc", "eksen": Vector3.UP, "a": -0.06, "b": 0.25, "r": 0.031, "sec": "yakin", "egim": 0.8, "boy": 0.95, "gercek": 0.7},
	# Yay (Blades.bow_parts): kabza orijinde, kollar ±Y; sol el kabzada, başparmak üst kola
	# Bebekte yay (balta, meşale) ön kola koşut iner (kol sapın içinden geçer); modelde dinlenmede üst ucu öne yatar (egim:
	# eşyanın yerel X çevresinde en az bu kadar, rad; nişanda ArcherLoop 1,45 yazar, dokunulmaz). Görsel; eşya pivotta.
	"bow": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.018, "sec": "yakin", "egim": 1.0, "boy": 0.92, "gercek": 1.0},
	# Madenci kazması (Person.equip "pick", sol elde): sap -0,27..0,51, demir baş üstte
	"pick": {"tur": "guc", "eksen": Vector3.UP, "a": -0.12, "b": 0.12, "r": 0.02, "sec": "yakin", "egim": 0.6, "boy": 0.78, "gercek": 0.8},
	# Değnek, haç sırığı, alay feneri sırığı (Person.equip)
	"rod": {"tur": "guc", "eksen": Vector3.UP, "a": -0.1, "b": 0.3, "r": 0.016, "sec": "ideal", "boy": 1.0, "gercek": 1.0},
	"cross": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 0.9, "r": 0.022, "sec": "ideal", "boy": 2.4, "gercek": 2.2},
	"fanari": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 0.8, "r": 0.02, "sec": "ideal", "boy": 2.3, "gercek": 2.2},
	# Kalkan (Rig.arm_shield bağlama düğümü; yerel Y önkol boyunca dirseğe, +Z kalkanın yüzü): tutamak kalkanın arka
	# yüzünde, merkezden ele doğru; yatay (yerel X), avuç kalkana bakar
	# Kanca tutuşu (o: eksenin eşya uzayındaki başlangıcı): kandilin kulpu, buhurdanın zincir başı, kovanın sapı (Items
	# "hang"); parmaklar ince kulpun çevresine kıvrılır. El feneri: güç tutuşu, gövde yerel Y.
	"lamp": {"tur": "guc", "eksen": Vector3.RIGHT, "o": Vector3(0, 0.035, -0.135), "a": 0.0, "b": 0.0, "r": 0.007, "sec": "yakin", "boy": 0.3, "gercek": 0.2},
	"censer": {"tur": "guc", "eksen": Vector3.RIGHT, "o": Vector3(0, 0.0, 0.0), "a": 0.0, "b": 0.0, "r": 0.006, "sec": "yakin", "boy": 0.6, "gercek": 0.6},
	"flashlight": {"tur": "guc", "eksen": Vector3.UP, "o": Vector3(0, -0.03, 0), "a": -0.03, "b": 0.03, "r": 0.022, "sec": "yakin", "boy": 0.2, "gercek": 0.2},
	# Düz tutuş: avuç yukarı bakar, eşya avucun üstünde (kutu altının ortası); parmaklar hafif kıvrık (büyük yarıçap)
	"duz": {"tur": "duz", "eksen": Vector3.RIGHT, "a": 0.0, "b": 0.0, "r": 0.05, "sec": "yakin", "boy": 0.3, "gercek": 0.3},
	"bucket": {"tur": "guc", "eksen": Vector3.RIGHT, "a": 0.0, "b": 0.0, "r": 0.007, "sec": "yakin", "boy": 0.35, "gercek": 0.35},
	# İş aletleri (Items.tool_model: kök avucun ortası, +Z sap yönü elden işe, -Y vuran ağız)
	"arac": {"tur": "guc", "eksen": Vector3(0, 0, 1), "a": -0.01, "b": 0.01, "r": 0.017, "sec": "yakin", "boy": 0.4, "gercek": 0.4},
	# 0.99.139: yontulan sopa (Person "whittle", sol el): sap yerel +Y, avuç dibinde (ucu öbür elin bıçağına doğru)
	"sopa": {"tur": "guc", "eksen": Vector3.UP, "a": -0.04, "b": 0.08, "r": 0.016, "sec": "yakin", "boy": 0.62, "gercek": 0.62},
	# G38: tarihî konukların eldeki eşyaları (FigCostume.EL_MODEL): sap/gövde yerel Y, kök tutuş noktasında; elma avucun üstünde
	# kısa saplı el aleti (davul tokmağı, çekiç, takoz tokmağı, testinin boynu): sap yerel Y
	"sap": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.0155, "sec": "yakin", "boy": 0.5, "gercek": 0.5},
	"testi": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.026, "sec": "yakin", "boy": 0.28, "gercek": 0.28},
	"kalem": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.005, "sec": "yakin", "boy": 0.3, "gercek": 0.3},
	"rulo": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.041, "sec": "yakin", "boy": 0.45, "gercek": 0.45},
	# Dürülü büyük kâğıt (yerel X boyunca, kökü ortasında): yumruk ortasından sarar
	"tomar": {"tur": "guc", "eksen": Vector3.RIGHT, "a": -0.06, "b": 0.06, "r": 0.03, "sec": "yakin", "boy": 0.9, "gercek": 0.9},
	"sise": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.026, "sec": "yakin", "boy": 0.12, "gercek": 0.12},
	# Termos (Items.build, eldeki boyu 0,6): kökü dibinde, gövde yerel Y; yumruk gövdenin ortasını yandan sarar
	"termos": {"tur": "guc", "eksen": Vector3.UP, "a": 0.06, "b": 0.15, "r": 0.046, "sec": "yakin", "boy": 0.29, "gercek": 0.29},
	# Kolonya şişesi (kökü dibinde) ve selfie çubuğu (gövdesi yerel X'te; ortasından): eldeki boyları 0,6
	"kolonya": {"tur": "guc", "eksen": Vector3.UP, "a": 0.05, "b": 0.09, "r": 0.041, "sec": "yakin", "boy": 0.19, "gercek": 0.19},
	"cubuk": {"tur": "guc", "eksen": Vector3.RIGHT, "o": Vector3(0, 0.012, 0), "a": -0.05, "b": 0.05, "r": 0.012, "sec": "yakin", "boy": 0.5, "gercek": 0.5},
	"sise_boyun": {"tur": "guc", "eksen": Vector3.UP, "a": -0.02, "b": 0.02, "r": 0.016, "sec": "yakin", "boy": 0.3, "gercek": 0.3},
	"durbun": {"tur": "guc", "eksen": Vector3.UP, "a": -0.02, "b": 0.02, "r": 0.023, "sec": "yakin", "boy": 0.34, "gercek": 0.34},
	"lamba": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.02, "sec": "yakin", "boy": 0.36, "gercek": 0.36},
	"ampul": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.017, "sec": "yakin", "boy": 0.18, "gercek": 0.18},
	"elma": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.034, "sec": "yakin", "boy": 0.09, "gercek": 0.09},
	# Küçük şey ("uc"): başparmakla işaretin ucunda durur (GDeri._uc_tut); yumruktayken görünmüyor, yumruk ağzı ve burnu örtüyordu
	"lokma": {"tur": "uc", "eksen": Vector3.RIGHT, "a": 0.0, "b": 0.0, "r": 0.011, "sec": "yakin", "boy": 0.06, "gercek": 0.06},
	"kitap": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.024, "sec": "yakin", "boy": 0.22, "gercek": 0.22},
	"shield": {"tur": "kalkan", "eksen": Vector3.RIGHT, "nokta": Vector3(0, -0.1, -0.06), "r": 0.014, "boy": 0.48, "gercek": 0.6},
}

## G38 TARAK (kök, "jest yapan el yarı yumruk", boşta "C/pençe"): poz tabloları (RAHAT, JEST_PARMAK) kök eklemi parmak yönü f0'ın
## düzleminden (n0) sayıyor. Tripo modellerinin çoğunda parmaklar dinlenmede tarak kemiklerine (Hand -> Middle1: elin sırtı) göre
## zaten avuca bükük; ölçü (tests/_k38/el_olc, deri kesitleriyle doğrulandı el_ag): nihat2 33 / 30°, buro_riza 31 / 36°,
## asker_yeniceri 32 / 23°, azap2 23 / 8° (iki eli farklı!), hikmet 23 / 20°, biz_kadin 18 / 14°, theodoros 8 / 11°, fatih 0 / 3°.
## Bilek ise tarak eksenine göre düzleniyor (GDeri._jest_sapma): jestte orta parmak el sırtından 57°, serçe 66° bükülüp avucun
## üstüne kapanıyor, arkadan yumruk okunuyordu. Rahat, açık ve jest pozunda kök eklemden bu pay düşülür: tablo her modelde
## tarak düzleminden sayılır (Fatih'in eli ölçü). Kavramalar (guc, kart, cimdik, yassi) f0/n0 çerçevesinde hesaplandığından değişmez.
## GDERI_TARAK0=1: eskisi
static var _tarak := not OS.has_environment("GDERI_TARAK0")
const TARAK_EN := 38.0

static var _el: Dictionary = {}
static var _poz: Dictionary = {}


## Model ve el ("L_"/"R_") başına el bilgisi; parmak kemiği yoksa boş
static func el_bilgi(sk: Skeleton3D, ad: String, y: String) -> Dictionary:
	var key := ad + "|" + y
	if _el.has(key):
		return _el[key]
	var b := {}
	_el[key] = b
	var gerek := [y + "Hand", y + "Avuc", y + "Middle1", y + "Middle4", y + "Index1", y + "Pinky1", y + "Thumb1"]
	for n in gerek:
		if sk.find_bone(n) < 0:
			return b
	var g := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(y + n))
	var hg: Transform3D = g.call("Hand")
	var f0: Vector3 = ((g.call("Middle4") as Transform3D).origin - (g.call("Middle1") as Transform3D).origin).normalized()
	var k0: Vector3 = ((g.call("Index1") as Transform3D).origin - (g.call("Pinky1") as Transform3D).origin)
	k0 = (k0 - f0 * k0.dot(f0)).normalized()
	# Avuç normali: başparmağın kökü avuç tarafına düşer (T-pozda aşağı); boğum ve parmak yönüne dik
	var nn := f0.cross(k0).normalized()
	var th: Vector3 = (g.call("Thumb2") as Transform3D).origin if sk.find_bone(y + "Thumb2") >= 0 else (g.call("Thumb1") as Transform3D).origin
	var av: Vector3 = (g.call("Avuc") as Transform3D).origin
	if (th - av).dot(nn) < 0.0 and absf(nn.y) < 0.7:
		nn = -nn
	elif absf(nn.y) >= 0.7 and nn.y > 0.0:
		nn = -nn
	var s := signf(nn.dot(f0.cross(k0)))
	var hb := hg.basis.orthonormalized()
	# inceleme15 kökü (Fatih'in açık/pençe eli): parmak kirişinin (kök → uç) dinlenmede avuç düzleminden avuca açısı modelden
	# modele değişiyor (fatih.glb serçe +25°, yüzük +7°; öbür modeller −8..+3°). Bütün tutuşlar kök eklemin dinlenmesinin
	# üstüne açı eklediğinden Fatih'in serçesi her pozda 25° fazla kıvrılıyordu. Kök eklemin dinlenmesi bu açı kadar
	# düzeltilir (aşağıda eklem[1]): açılar her modelde düz avuçtan sayılır. KAVRAMA_CIK0=1 eskisi.
	var cik0 := {}
	for p in PARMAK:
		if p == "Thumb":
			continue
		var a1 := sk.find_bone(y + p + "1")
		var t4 := sk.find_bone(y + p + "4")
		if t4 < 0:
			t4 = sk.find_bone(y + p + "3")
		if a1 >= 0 and t4 >= 0:
			var dd := (sk.get_bone_global_rest(t4).origin - sk.get_bone_global_rest(a1).origin).normalized()
			# Yalnız avuca ön-kıvrım düşülür (geriye açık dinlenme düzeltilmez: kalın parmaklı modellerde yumruk oluyordu)
			cik0[p] = clampf(rad_to_deg(asin(clampf(dd.dot(nn), -1.0, 1.0))), 0.0, 35.0)
	b["cik0"] = cik0
	var cik_ac := not OS.has_environment("KAVRAMA_CIK0")
	var eklem: Array = []
	for p in PARMAK:
		for j in [1, 2, 3]:
			var i := sk.find_bone("%s%s%d" % [y, p, j])
			var c := sk.find_bone("%s%s%d" % [y, p, j + 1])
			if i < 0 or c < 0:
				continue
			var gi := sk.get_bone_global_rest(i)
			var d := (sk.get_bone_global_rest(c).origin - gi.origin)
			var eks := (gi.basis.orthonormalized().inverse() * d.normalized().cross(nn)).normalized()
			var q0 := sk.get_bone_rest(i).basis.get_rotation_quaternion()
			if j == 1 and cik_ac and cik0.has(p):
				q0 = q0 * Quaternion(eks, -deg_to_rad(float(cik0[p])))
			# [8]: yanlama ekseni (avuç normali, kemiğin yerel çerçevesinde; okuma kipinde kök eklemde parmağı ortaya yaklaştırır)
			eklem.append([i, q0, eks, d.length(), p, j, sk.get_bone_rest(i).origin,
				sk.get_bone_rest(c).origin, (gi.basis.orthonormalized().inverse() * nn).normalized()])
	# Başparmak karşıtlığı (güç tutuşunda kabzanın altından dolanır): Thumb1 parmak yönü çevresinde, ucu avuç yanına
	var karsi := Vector3.ZERO
	var t1 := sk.find_bone(y + "Thumb1")
	var t2 := sk.find_bone(y + "Thumb2")
	if t1 >= 0 and t2 >= 0:
		var g1 := sk.get_bone_global_rest(t1)
		var dt := (sk.get_bone_global_rest(t2).origin - g1.origin).normalized()
		var isaret := 1.0 if dt.rotated(f0, 0.3).dot(nn) > dt.dot(nn) else -1.0
		karsi = (g1.basis.orthonormalized().inverse() * f0 * isaret).normalized()
	b["karsi"] = karsi
	# Parmak kökünün avuç ortasından uzaklığı (f yönünde) ve yüksekliği (n yönünde): sarma hesabı için
	var m1: Vector3 = (g.call("Middle1") as Transform3D).origin
	b["id"] = key
	b["hg"] = Transform3D(hb, hg.origin)
	b["avuc_g"] = av
	b["hand_i"] = sk.find_bone(y + "Hand")
	b["avuc_i"] = sk.find_bone(y + "Avuc")
	b["k0"] = k0
	b["f0"] = f0
	b["n0"] = nn
	b["s"] = s
	b["hq0"] = Quaternion(hb)
	b["avuc_l"] = hb.inverse() * (av - hg.origin)
	# G38 TARAK: tarak ekseninin (elin sırtı) parmak düzleminden el sırtına açısı (derece): parmakların dinlenmedeki kök bükümü
	b["on_kiv"] = clampf(rad_to_deg(asin(clampf(-(m1 - hg.origin).normalized().dot(nn), -1.0, 1.0))), 0.0, TARAK_EN) if _tarak else 0.0
	b["kok_f"] = (m1 - av).dot(f0)
	b["kok_n"] = (m1 - av).dot(nn)
	b["eklem"] = eklem
	b["el_k"] = float(sk.get_meta("el_k", 1.0))      # GDeri._el_iskelet: küçültülmüş elin avucu ve parmakları da incelir
	return b


## Avuç ve parmak yarı kalınlığı (m): küçültülmüş elde (GDeri oranı) aynı katla
static func avuc_yari(bilgi: Dictionary) -> float:
	return AVUC_YARI * float(bilgi.get("el_k", 1.0))


## Elin gerçek kalınlığı (iskelet birimi): avuç kemiğinden el sırtına ("el_sirt") ve avuç yüzüne ("el_ic") uzaklık, deri köşelerinden
## (%95'lik; parmaklar ve başparmak sayılmaz). Kadroda yarı kalınlık 19-33 mm, AVUC_YARI 14: üst üste konan eller ona göre
## dizilince 10-20 mm iç içe geçiyordu. El bilgisi başına bir kez
static func el_olc(sk: Skeleton3D, bilgi: Dictionary) -> void:
	if bilgi.is_empty() or bilgi.has("el_sirt"):
		return
	var olc := maxf(sk.global_transform.basis.get_scale().x, 1e-6)
	bilgi["el_sirt"] = avuc_yari(bilgi) / olc
	bilgi["el_ic"] = avuc_yari(bilgi) / olc
	var y := str(bilgi["id"]).get_slice("|", 1)
	var tb := el_taban(bilgi).inverse()      # sütunları k1, t0, n1
	var av: Vector3 = bilgi["avuc_g"]
	var kem := {}
	for p: String in ["Hand", "Avuc", "Index1", "Middle1", "Ring1", "Pinky1"]:
		var i := sk.find_bone(y + p)
		if i >= 0:
			kem[i] = true
	var ust := PackedFloat32Array()
	var alt := PackedFloat32Array()
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh:
			continue
		var bag := {}
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			if kem.has(bi):
				bag[b] = sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(b)
		if bag.is_empty():
			continue
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var B = ar[Mesh.ARRAY_BONES]
			var W = ar[Mesh.ARRAY_WEIGHTS]
			if V.is_empty() or B == null or W == null:
				continue
			var bpv: int = (B as PackedInt32Array).size() / V.size()
			for i in V.size():
				var eb := -1
				var ew := 0.0
				for j in bpv:
					var w: float = W[i * bpv + j]
					if w > ew:
						ew = w
						eb = B[i * bpv + j]
				if not bag.has(eb):
					continue
				var d: Vector3 = (bag[eb] as Transform3D) * V[i] - av
				if absf(d.dot(tb.y)) * olc > 0.04 or absf(d.dot(tb.x)) * olc > 0.045:
					continue
				var u := d.dot(tb.z)
				if u > 0.0:
					alt.append(u)
				else:
					ust.append(-u)
	ust.sort()
	alt.sort()
	# Az köşeli elde (topçubaşı, Urban: avuçta 5-10 köşe) ölçü yine alınır; tek yüzü ölçülen elde öbür yüz ona eşit sayılır
	var us := ust[int(ust.size() * 0.95)] * olc if ust.size() >= 4 else 0.0
	var al := alt[int(alt.size() * 0.95)] * olc if alt.size() >= 4 else us
	us = us if us > 0.0 else al
	if us <= 0.0:
		return
	bilgi["el_sirt"] = clampf(us, 0.012, 0.036) / olc
	bilgi["el_ic"] = clampf(al, 0.012, 0.036) / olc


## Elin tarak çerçevesinin (yan k0, bilekten orta parmağın köküne t0, avuç normali n1) tersi. Parmak yönü f0 modele göre tarağa 0-35°
## bükük; ön kola f0'ı hizalamak bileği o açı kadar geriye kırıyordu (Cengiz, Nihat, yeniçeri): dinlenen elde tarak hizalanır
static func el_taban(bilgi: Dictionary) -> Basis:
	if not bilgi.has("el_tb"):
		var a := deg_to_rad(float(bilgi.get("on_kiv", 0.0)))
		var f0: Vector3 = bilgi["f0"]
		var n0: Vector3 = bilgi["n0"]
		bilgi["el_tb"] = Basis(bilgi["k0"], (f0 * cos(a) - n0 * sin(a)).normalized(), (n0 * cos(a) + f0 * sin(a)).normalized()).inverse()
	return bilgi["el_tb"]


static func parmak_yari(bilgi: Dictionary) -> float:
	return PARMAK_YARI * float(bilgi.get("el_k", 1.0))


## Kart tutuşunda parmak yarı kalınlığı (m): PARMAK_YARI ile modelin ölçülen parmağının (parmak_olc) büyüğü. Modellerin
## parmakları PARMAK_YARI'dan kalın (1,7 m boyda avuç yanı %90'lık 13–19 mm): yaprağın arka yüzüne 9 mm'de oturan uçlar
## kâğıdın içinden öne çıkıyordu (inceleme9, 10a/12 yeniçeri: kâğıdın önünde ten lekeleri)
static func kart_parmak_yari(bilgi: Dictionary, olc: float) -> float:
	return maxf(parmak_yari(bilgi), float(bilgi.get("parmak_r_s", 0.0)) * olc)


## İşaret ile ortanın orta ve uç boğumlarına baskın bağlı deri köşelerinin kemik ekseninden avuç yanına uzaklığı
## (iskelet birimi, %90'lık; dinlenmede, küçültülmüş elde de: bağ' · köşe dinlenme konumunu verir) → bilgi["parmak_r_s"];
## yan (k0) yöndeki yarı kalınlık (%75'lik) → bilgi["parmak_r_k"] (okuma kipinde yanlama: _oku_yan).
## El bilgisi başına bir kez; kart_poz'dan önce çağrılır (önbellek anahtarı kalınlığı içermez).
static func parmak_olc(sk: Skeleton3D, bilgi: Dictionary) -> void:
	if bilgi.is_empty() or bilgi.has("parmak_r_s"):
		return
	bilgi["parmak_r_s"] = 0.0
	bilgi["parmak_r_k"] = 0.0
	var y := str(bilgi["id"]).get_slice("|", 1)
	var nn: Vector3 = bilgi["n0"]
	var kk: Vector3 = bilgi["k0"]
	var seg := {}
	for p in ["Index", "Middle"]:
		for j in [2, 3]:
			var i := sk.find_bone("%s%s%d" % [y, p, j])
			var c := sk.find_bone("%s%s%d" % [y, p, j + 1])
			if i >= 0 and c >= 0:
				seg[i] = [sk.get_bone_global_rest(i).origin, sk.get_bone_global_rest(c).origin]
	if seg.is_empty():
		return
	var h := PackedFloat32Array()
	var hk := PackedFloat32Array()
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh:
			continue
		var bag := {}
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			if seg.has(bi):
				bag[b] = [sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(b), seg[bi]]
		if bag.is_empty():
			continue
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var B = ar[Mesh.ARRAY_BONES]
			var W = ar[Mesh.ARRAY_WEIGHTS]
			if V.is_empty() or B == null or W == null:
				continue
			var bpv: int = (B as PackedInt32Array).size() / V.size()
			for i in V.size():
				var eb := -1
				var ew := 0.0
				for j in bpv:
					var w: float = W[i * bpv + j]
					if w > ew:
						ew = w
						eb = B[i * bpv + j]
				if ew < 0.5 or not bag.has(eb):
					continue
				var p: Vector3 = (bag[eb][0] as Transform3D) * V[i]
				var a: Vector3 = bag[eb][1][0]
				var d: Vector3 = (bag[eb][1][1] as Vector3) - a
				var t := (p - a).dot(d) / maxf(d.length_squared(), 1e-12)
				if t < 0.1 or t > 0.95:
					continue
				var u := (p - a - d * t).dot(nn)
				if u > 0.0:
					h.append(u)
				hk.append(absf((p - a - d * t).dot(kk)))
	if hk.size() >= 12:
		hk.sort()
		bilgi["parmak_r_k"] = hk[int(hk.size() * 0.75)]
	if h.size() < 12:
		return
	h.sort()
	bilgi["parmak_r_s"] = h[int(h.size() * 0.9)]


static var _rahatyan0 := OS.has_environment("KAVRAMA_RAHATYAN0")      # HIZ 44: bir kez okunur

## Parmak pozunu yazar. tur: "rahat" ya da "guc" (r_s: kabza yarıçapı, iskelet birimi; olc: iskelet birimi başına metre);
## "kart" (gösterilen yaprak, kart_poz; "kart_goster": yandan gösterilen, kip "goster"): r_s yaprağın kalınlığı (m);
## "kart_oku": iki elle okunan yaprağın kart tutuşu
## (kart_poz okuma kipi; r_s kalınlık, bukum parmak köklerinin bükülmesi); "cimdik": r_s uçların istenen aralığı (m; 0:
## buluşur)
static func parmak_yaz(sk: Skeleton3D, bilgi: Dictionary, tur: String, r_s := 0.0, olc := 1.0, bukum := 0.0, bicim := Vector3.ZERO) -> void:
	if bilgi.is_empty():
		return
	var bas_aci := JEST_BAS_ACI
	var acilar: PackedFloat32Array
	var yan := {}
	var karsi_aci := 0.0 if tur == "yassi" else (KARSI_RAHAT if tur == "rahat" else KARSI_GUC)
	if tur == "acik" or tur == "jest":
		# W20 FX-D: rahat karşıtlığın kıvrım katıyla ölçeklisi
		karsi_aci = KARSI_RAHAT * lerpf(ACIK_BAS_PAY, 1.0, clampf(r_s, 0.0, 1.0)) + 9.0 * maxf(r_s - 1.0, 0.0)
	if tur == "yassi":
		# Yassı eşya avuçta (tepsi, tabak, katlı kaftan): parmaklar düz, başparmak yanda (kıvrılan parmak tepsiyi deliyordu)
		acilar = PackedFloat32Array()
		acilar.resize((bilgi["eklem"] as Array).size())
		# Başparmak dinlenmede avuç düzleminden yukarı bakıyor (tepsinin içinden çıkıyordu): geriye açılır
		for k in acilar.size():
			if (bilgi["eklem"] as Array)[k][4] == "Thumb":
				acilar[k] = YASSI_BAS[mini(int((bilgi["eklem"] as Array)[k][5]) - 1, 2)]
	elif tur == "kart" or tur == "kart_oku" or tur == "kart_goster":
		var kp := kart_poz(bilgi, olc, r_s, tur == "kart_oku", bukum, "goster" if tur == "kart_goster" else "")
		if kp.is_empty():
			return
		acilar = kp["acilar"]
		karsi_aci = kp["karsi"]
		yan = kp.get("yan", {})
	elif tur == "cimdik":
		var cp := cimdik_poz(bilgi, olc, r_s)
		acilar = cp["acilar"]
		karsi_aci = cp["karsi"]
	else:
		acilar = _acilar(bilgi, tur, r_s, olc)
		if (tur == "rahat" or tur == "acik") and not _rahatyan0:
			yan = rahat_yan(sk, bilgi, olc)
		elif tur == "jest":
			yan = _jest_yan(sk, bilgi, olc, clampf(r_s, 0.0, 1.0))
			if bicim != Vector3.ZERO:
				# G38 EL DİLİ: biçimin ağırlığı kadar (jest elinin açıklığıyla ölçekli)
				acilar = acilar.duplicate()
				yan = yan.duplicate()
				var ac := 1.0 - clampf(r_s, 0.0, 1.0)
				for b in 3:
					var bw := bicim[b] * ac
					if bw <= 0.0:
						continue
					var bt: Array = JEST_BICIM[b + 1]
					bas_aci += (float(bt[2]) - JEST_BAS_ACI) * bicim[b]
					for k in acilar.size():
						var e: Array = (bilgi["eklem"] as Array)[k]
						if e[4] != "Thumb" and JEST_PARMAK.has(e[4]):
							var jj := clampi(int(e[5]) - 1, 0, 2)
							acilar[k] += (float(bt[0][e[4]][jj]) - float(JEST_PARMAK[e[4]][jj])) * bw
					for y in yan:
						yan[y] = float(yan[y]) * (1.0 - (1.0 - float(bt[1])) * bw)
	var eklem: Array = bilgi["eklem"]
	var karsi: Vector3 = bilgi.get("karsi", Vector3.ZERO)
	for k in eklem.size():
		var e: Array = eklem[k]
		var q := (e[1] as Quaternion) * Quaternion(e[2], deg_to_rad(acilar[k]))
		if e[4] == "Thumb" and e[5] == 1 and karsi != Vector3.ZERO:
			q = (e[1] as Quaternion) * Quaternion(karsi, deg_to_rad(karsi_aci)) * Quaternion(e[2], deg_to_rad(acilar[k]))
			if (tur == "rahat" or tur == "acik" or tur == "jest") and not _rahatyan0:
				# Rahat elde başparmak avuç düzleminde işarete yaklaşır (avuç normali çevresinde; W20 FX-D: açık elde de)
				q = (e[1] as Quaternion) * Quaternion(e[8], deg_to_rad(RAHAT_BAS_YAN * float(bilgi.get("s", 1.0)))) * \
					Quaternion(karsi, deg_to_rad(karsi_aci)) * Quaternion(e[2], deg_to_rad(acilar[k]))
		elif e[5] == 1 and yan.has(e[4]):
			q = (e[1] as Quaternion) * Quaternion(e[2], deg_to_rad(acilar[k])) * Quaternion(e[8], deg_to_rad(float(yan[e[4]])))
		sk.set_bone_pose_rotation(e[0], q)
	if (tur == "rahat" or tur == "acik" or tur == "jest") and _bas_rahat_acik:
		_bas_rahat(sk, bilgi, lerpf(bas_aci, BAS_RAHAT_ACI, clampf(r_s, 0.0, 1.0)) if tur == "jest" else BAS_RAHAT_ACI)
	if tur == "acik" and bukum != 0.0:
		_bas_alt(sk, bilgi, bukum)


## KAVUŞUK ELLERDE ALTTAKİ EL: başparmak el sırtının üstüne kalkık duruyor, üstteki elin avucuna 14-19 mm giriyordu. Burada işaret
## parmağının altına, avuç yanına yatar. BAS_ALT: hedef yön (parmak yönü, avucun baktığı yön payı); w: ağırlık (parmak_yaz "acik", bukum).
## w eksiyse üstteki el: başparmak öbür elin sırtına gömülmez, avuç yönündeki payı BAS_UST'ü geçmez
static var BAS_ALT := Vector2(0.9, 0.42)
static var BAS_UST := 0.05

static func _bas_alt(sk: Skeleton3D, bilgi: Dictionary, w: float) -> void:
	var kem: Array = bilgi.get("bas_kem", [])
	var h := int(bilgi.get("hand_i", -1))
	if kem.is_empty() or int(kem[0]) < 0 or int(kem[1]) < 0 or h < 0:
		return
	var t1: int = kem[0]
	var g1 := sk.get_bone_global_pose(t1)
	var tv := (sk.get_bone_global_pose(kem[1]).origin - g1.origin).normalized()
	var gq := sk.get_bone_global_pose(h).basis.orthonormalized().get_rotation_quaternion() * (bilgi["hq0"] as Quaternion).inverse()
	var B := Basis(gq.normalized()) * el_taban(bilgi).inverse()
	var hd := (B.y * BAS_ALT.x + B.z * BAS_ALT.y).normalized()
	if w < 0.0:
		hd = (tv - B.z * maxf(tv.dot(B.z) - BAS_UST, 0.0)).normalized()
	if tv.length() < 0.5 or tv.dot(hd) < -0.99:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(tv, hd), minf(absf(w), 1.0)) * g1.basis.orthonormalized().get_rotation_quaternion()
	var par := sk.get_bone_parent(t1)
	var pq := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(t1, (pq.inverse() * q).normalized())


## W19E RAHAT BAŞPARMAK (sahibi: "el kol hareketleri bozuk"; w18 A/AV: boşta ve konuşurken herkesin eli "C/pençe"):
## el_bilgi dört parmağın dinlenme ön-kıvrımını (cik0) düşüyor, başparmağı düşmüyor; RAHAT_BAS / KARSI_RAHAT /
## RAHAT_BAS_YAN Tripo T-poz başparmağına GÖRELİ kalıyordu. Ölçü (el_kam, 10 model, katman 1 ve konuşma): başparmak
## (Thumb1->Thumb4) ile el ekseni (Hand->Middle1) arası 58-97°, başparmak ucu ile işaretin orta boğumu arası 7-13 cm.
## "rahat" yazımından sonra Thumb1, bu açı BAS_RAHAT_ACI olana dek el çerçevesinde döndürülür: elin pozundan bağımsız,
## hedefe göre (birikmez), yalnız "rahat" dalında (kart, kart_oku, kart_goster, cimdik, guc, yassi ve dizgin değişmez).
## GDERI_BASRAHAT0=1: eski (göreli) başparmak.
static var _bas_rahat_acik := not OS.has_environment("GDERI_BASRAHAT0")
## Derece. Rahat elde başparmak işaret parmağının yanında, el eksenine 30-45°; 38 ile on modelde uç-işaret 3-6 cm
## (w18 AV k/t2, k/t3)
## İNSAN: 38°'de sarkan elde başparmak hâlâ "C" gibi ayrıktı (stüdyo durus/s1); 27°'de işaretin yanına yatar. KAVRAMA_BASACI0=1: eskisi
static var BAS_RAHAT_ACI := 38.0 if OS.has_environment("KAVRAMA_BASACI0") else 27.0
## Derece / m: açı uyarlaması. 38°'de uç-işaret (Thumb4 - Index2) azap R 6,2 cm (ev2: plan 3-6 cm): uç işaretin orta
## boğumundan BAS_UI_ARA dışındaysa açı BAS_RAHAT_PAY içinde (35-41°) aralığa çekilir (iki açıdaki uzaklıktan doğrusal; elin
## pozuna sürekli bağlı, kare başı sıçramaz). Öbür dokuz modelde 3,2-5,8 cm: değişmez
const BAS_RAHAT_PAY := 3.0
static var BAS_UI_ARA := Vector2(0.033, 0.058) if OS.has_environment("KAVRAMA_BASACI0") else Vector2(0.022, 0.044)

static func _bas_rahat(sk: Skeleton3D, bilgi: Dictionary, aci := 0.0) -> void:
	if aci <= 0.0:
		aci = BAS_RAHAT_ACI
	# Kemik dizinleri el bilgisinde (model ve yan başına; her kare dize birleştirmesi ve arama olmasın)
	var kem: Array = bilgi.get("bas_kem", [])
	if kem.is_empty():
		var y := str(bilgi.get("id", "")).get_slice("|", 1)
		var t4_ := sk.find_bone(y + "Thumb4")
		kem = [sk.find_bone(y + "Thumb1"), t4_ if t4_ >= 0 else sk.find_bone(y + "Thumb3"), sk.find_bone(y + "Middle1"),
			sk.find_bone(y + "Index2")]
		bilgi["bas_kem"] = kem
	var t1: int = kem[0]
	var t4: int = kem[1]
	var m1: int = kem[2]
	var h := int(bilgi.get("hand_i", -1))
	if t1 < 0 or t4 < 0 or m1 < 0 or h < 0:
		return
	var gh := sk.get_bone_global_pose(h)
	var ax := (sk.get_bone_global_pose(m1).origin - gh.origin).normalized()
	var g1 := sk.get_bone_global_pose(t1)
	var tv := sk.get_bone_global_pose(t4).origin - g1.origin
	if tv.length() < 1e-6:
		return
	var a := tv.angle_to(ax)
	var hedef := deg_to_rad(aci)
	var n := tv.cross(ax)
	if n.length() < 1e-6:
		return
	n = n.normalized()
	var i2: int = kem[3]
	if i2 >= 0:
		# Uç-işaret uzaklığı (m) hedef açıda ve PAY kadar içerde/dışarıda; aralığın dışındaysa açı doğrusal kaydırılır
		var ws := sk.global_basis.get_scale().y
		var pi2 := sk.get_bone_global_pose(i2).origin
		var pay := deg_to_rad(BAS_RAHAT_PAY)
		var u0 := (g1.origin + Quaternion(n, a - hedef) * tv).distance_to(pi2) * ws
		var sn := BAS_UI_ARA.y if u0 > BAS_UI_ARA.y else (BAS_UI_ARA.x if u0 < BAS_UI_ARA.x else -1.0)
		if sn > 0.0 and aci == BAS_RAHAT_ACI:
			var h1 := hedef - pay if sn == BAS_UI_ARA.y else hedef + pay
			var u1 := (g1.origin + Quaternion(n, a - h1) * tv).distance_to(pi2) * ws
			if absf(u1 - u0) > 1e-5:
				hedef = clampf(hedef + (h1 - hedef) * (sn - u0) / (u1 - u0), hedef - pay, hedef + pay)
	if a <= hedef:
		return
	var q := Quaternion(n, a - hedef) * g1.basis.orthonormalized().get_rotation_quaternion()
	var par := sk.get_bone_parent(t1)
	var pq := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(t1, (pq.inverse() * q).normalized())


## ---------------------------------------------------------------------------------------------------------------------
## ÇİMDİK TUTUŞU (Hedef 2: mektup, form, tezkire, kart): başparmak ile işaret parmağının uçları kâğıdın iki yüzünde
## buluşur; orta, yüzük ve serçe avuca kıvrılır. Poz model ve el başına bir kez (dinlenmedeki el çerçevesinde ileri
## kinematikle aranır): işaret ve başparmak açı ölçekleri ile karşıtlık, iki ucun arası iki parmak yarı kalınlığı olacak
## biçimde. Döner: açılar, karşıtlık, çimdik noktası (iki ucun ortası) ve çimdik ekseni (başparmaktan işarete) el kemiği
## dinlenme çerçevesinde; parmak yönü.
const CIMDIK_ISARET := [32.0, 38.0, 22.0]
const CIMDIK_KIVRIK := [60.0, 70.0, 40.0]
const CIMDIK_EK := {"Middle": 4.0, "Ring": 8.0, "Pinky": 12.0}
## Kart tutuşu (gösterilen yaprak, kart_poz; derece): işaret ile orta yaprağın arka yüzünde düze yakın (uçları aynı
## yükseklikte, geride kalanın kökü bükülür), yüzük ve serçe avuca kıvrık. 0.99.144 inceleme7: el alt dış köşede çimdikti,
## yalnız işaretin ucu kâğıda değiyordu (öbür uçlar 0,5–6,7 cm, yeniçeride orta 12 mm uzakta), el havada pençe gibiydi.
## KART_PARMAK: [işaret, orta, ceza] takımları; düz takım önce gelir. 12/10/6 ile işaretin orta boğumu arka yüzden 1,6–3,5 cm
## uzaktaydı (pençe; Nihat 29 mm, yeniçeri 35 mm), düzde 1–1,6 cm. Bükük takımlar yalnız başparmak düzde kâğıda girmeden
## kenarı aşamıyorsa (tellal, tüccar) cezasıyla seçilir
const KART_PARMAK := [[[0.0, 2.0, 2.0], [2.0, 3.0, 2.0], 0.0], [[6.0, 6.0, 4.0], [8.0, 7.0, 4.0], 1.5],
	[[12.0, 10.0, 6.0], [14.0, 12.0, 6.0], 3.0]]
## Yandan gösterilen yaprağın (GDeri GOSTER_YANDAN; kart_poz kip "goster", "kart_goster" pozu) parmak takımları: işaret
## ile orta yazılı yüzde hafif bükük takım önce, düz takım yedek. KART_PARMAK'ın düz takımında (okunan kartvizit de onu
## kullanır, ona dokunulmaz) Nihat'ın yüzük ve serçesi düz kalıyor (hiçbir KART_KIVIR katında arka yüzü aşmadan
## kıvrılamıyordu), orta, yüzük, serçe alt kenarın 2,0 / 4,6 / 7,0 cm dışında havada duruyordu (GOSOLC). 12/10/6'da
## Nihat'ın yüzük ile serçesi kıvrılır (77/91/63), uçları alt kenarın üstünde; 22/18/8, 9/8/5, 6/6/4 Nihat'ta kurulamıyor,
## iç oğlanında işaretin orta boğumunu yüzden 4,2 cm kaldırıyordu (düzde 2,8)
const GOSTER_PARMAK := [[[12.0, 10.0, 6.0], [14.0, 12.0, 6.0], 0.0], [[0.0, 2.0, 2.0], [2.0, 3.0, 2.0], 1.0]]
const KART_YUZUK := [55.0, 65.0, 45.0]
const KART_SERCE := [60.0, 70.0, 45.0]
## Yaprağın normalinin avuç normalinden parmak yönüne yattığı açılar (derece, sırayla; ilkinden uzaklaştıkça derece başına
## KART_EGIM_CEZA). Başparmağın kökü parmakların düzleminden rig'e göre 1,1–3,6 cm avuç yanında: yakın olanda (biz_erkek,
## vezir) yaprak avuca yaklaşmazsa başparmak kâğıdı ancak ucuyla aşar, ucu ön yüzde kenardan içeri giremez
const KART_EGIMLER := [10.0, 5.0, 0.0, -5.0, -10.0]
const KART_EGIM_CEZA := 0.2
## Parmak yönünün yaprağın düzleminde üst yönden gövdeye doğru açısı (derece; aranır, kenar payı önce gelir). Altında derece
## başına ek KART_ACI_CEZA: 60–70°'de bilek ön kola göre 36–42° kırılıyordu (Theodoros, Halil, Galileo)
const KART_ACI := 75.0
const KART_ACI_CEZA := 0.5
## Yandan gösterilen yaprakta parmak yönü (KART_ACI gibi; GDeri GOSTER_YAN_ALT ile birlikte tarandı: 0,25–0,40 × 60–75).
## 75°'de parmak sırası başparmağın altına diziliyor, orta ile yüzük alt kenarın dışına taşıyordu (Nihat orta −1,7 cm);
## 70°'de (başparmak izi 0,35'te) orta ile yüzük alt kenarın 0,8 / 1,4 cm üstünde, 0,40'ta serçe de. 60–65°'te yaprak
## 7–12 cm iniyor, orta yine alt kenarın altında kalıyordu
const GOSTER_ACI := 70.0
## Başparmağın ucu dış kenardan, işaret ile ortanın uçları dış kenardan en az bu kadar içeride (m); başparmak orta düzlemi
## kenarın en az KART_PAY dışından aşar (kökü kâğıdın içinden geçmez: GDERIAUDIT_ADAY kart_basparmak)
const KART_YAN := 0.022
const KART_DERIN := 0.012
const KART_PAY := 0.002
## Başparmağın dış kenarın içinde kalan kemikleri (kapsül) yaprağa KART_KENAR_PAY'dan (mm) çok girerse mm başına ceza. Yalnız
## uçlar ölçülünce orta boğum kâğıdı deliyordu: Nihat 6,3 mm, Halil 6,8 mm (kenarda başparmağın ekseni orta düzleme 2,9 mm)
const KART_KENAR := 2.0
const KART_KENAR_PAY := 1.0
## Yüzük ile serçenin kıvrım katları (sırayla denenir): kıvrık parmak yaprağın arka yüzünü dış kenarın içinde aşmasın (yarı
## kıvrık olan aşar, tam kıvrık avuçta kalır; kenarın dışındaki boğumlar serbest); hiçbiri olmazsa düz, KART_KIVIR_CEZA
## (0,25'te yarısı)
const KART_KIVIR := [1.0, 1.2, 1.4, 0.25]
const KART_KIVIR_CEZA := 2.0
## Okuma kipi (kart_poz oku; iki elle okunan yaprak, GDeri._oku_kart, "kart_oku" pozu). inceleme13 (üç ajan, 4–7/10):
## başparmak işaret ile ortanın yastıklarının karşısında değildi (5–7 cm ötede, yan kenarda 5 cm yukarıda), dümdüzdü
## (uç boğumu bükülmüyordu); yüzük ile serçe avuca kıvrık, kâğıdın alt kenarının altında sarkıyordu; 3/4 bakışta bilek
## ~70° kırıktı. Düz parmaklar arka yüzdeyken avuç kâğıda koşut kalır: öne uzanan ön kolla bilek 50–90° bükülmek
## zorundaydı. Okurken parmak kökleri bükülür, avuç kâğıttan açılır (kenar başparmak ile işaretin arasındaki ağda):
## bukum (derece) işaret ile ortanın kök eklemlerine eklenir, yaprağın normali avuç normalinden aynı açıyla parmak yönünün
## tersine yatar (KART_OKU_EGIM ±; GDeri._oku_kart_ara bukum'u bileğe göre seçer). Başparmağın ucunun işaretin yastığına
## (uç boğumunun %60'ı) düzlemdeki uzaklığı KART_OKU_KARSI'yı aşınca cm başına KART_OKU_KARSI_CEZA; başparmağın bükülme
## katı KART_OKU_BUKUM'a yakın (düz başparmağı yeğleyen 0,05 × |kat| yerine kat başına KART_OKU_BUKUM_CEZA: uç boğumu
## hafif bükük); yüzük ile serçe avuca kıvrılmaz, ortanın açılarıyla (köke KART_OKU_EK) arka yüzde: kök eklemleri, uçları
## işaret ile ortanın en yüksek boğumu düzeyine en yakın (aşmadan) olacak kadar ortanınkinden KART_OKU_KOK aralığında
## farklı bükülür. Fatih'in (g2) serçesi −20°'de bile ucu işaret ile ortanın uçlarından 16 mm yüksekte kalıyordu, yaprak
## serçenin ucuna oturuyor, işaretin ucu kâğıdın 2,4 cm ardında kalıyordu (KAVRAMAAUDIT cimdik uc 1,3–1,6 cm): −40° gerekli.
## Okuma kipinde başparmağın ucunun ön yüzden yüksekliğinin hedeften sapması mm başına KART_OKU_UC_CEZA (gösterilende 2):
## 2'de karşıtlık uğruna uç 8 mm havada kalıyordu (uç kemiği orta düzlemden 27 mm, KAVRAMAAUDIT cimdik uc 1,4 cm)
const KART_OKU_UC_CEZA := 6.0
const KART_OKU_KARSI := 0.012
const KART_OKU_KARSI_CEZA := 2.0
const KART_OKU_BUKUM := 4.0
const KART_OKU_BUKUM_CEZA := 0.3
const KART_OKU_EK := {"Ring": 4.0, "Pinky": 8.0}
const KART_OKU_KOK := [-50, 30]
const KART_OKU_EGIM := [5.0, 0.0, -5.0]
## Okuma kipinin parmak takımları (KART_PARMAK gibi; köke bukum eklenir): okurken parmaklar kâğıdın ardında kıvrık
## (KART_PARMAK'ın düz takımları okuma kipinde hiç seçilmiyordu, en bükük takım 3 cezasıyla bile her bükülmede seçildi)
## Okuma kipinde bukum parmağın üç eklemine KART_OKU_BUKUM_PAY oranında dağılır (kök, orta, uç). Bütün bükülme kökteyken
## (12 Aralık öncesi) parmaklar kökten 73–88° kırık, orta ve uç boğumları düz kalıyordu: önden el "pençe" ya da kâğıdı
## alttan taşıyan "tepsi" gibiydi (inceleme14, sahibi: "Fatih'in eli garip"). Dağılınca kıvrım 55/47/23 gibi yumuşar, uç
## boğumları yaprağın arka yüzüne yatar; Fatih'in sol elinde aramanın puanı 18,5'ten 6'ya indi (bilek 27° → 1°)
const KART_OKU_BUKUM_PAY := [0.55, 0.45, 0.2]
const KART_OKU_PARMAK := [[[12.0, 10.0, 6.0], [14.0, 12.0, 6.0], 0.0], [[18.0, 22.0, 12.0], [20.0, 24.0, 12.0], 0.5],
	[[24.0, 35.0, 18.0], [26.0, 37.0, 18.0], 1.0]]
## Okuma kipinde parmakların yanlaması (_oku_yan; kök eklemde bükmeden sonra parmağın sırt normali çevresinde, derece):
## işaret ile yüzük ortaya, serçe yüzüğe yaklaşır; komşu parmakların eksenleri arası (yan yönde, orta/uç boğum ve uçta) iki
## yan yarı kalınlık (parmak_olc "parmak_r_k", %75'lik: %90'lık boğum şişkinliğini ölçüp aralık bırakıyordu) +
## OKU_YAN_ARA'ya inene dek, en çok OKU_YAN_EN. İnce parmaklı modelde (Fatih g2: parmak köşesi el başına ~1.050) düz
## parmakların arasında ~1 cm aralık kalıyordu, önden yelpaze gibi "açık el" (sahibi, 11 Aralık: "çok açık"); kalın
## parmaklılarda (Nihat2) aralık az, yanlama küçük. Bükmeden önce avuç normali çevresinde dönünce (kök 60–70° bükük) uç
## ancak 3–4 mm yana gidiyordu
const OKU_YAN_EN := 10.0
const OKU_YAN_ARA := 0.0005
static var _cimdik: Dictionary = {}
static var _kart: Dictionary = {}

## ara: uçların istenen aralığı (m, dünya; 0: iki parmak yarı kalınlığı, uçlar buluşur). Okunan yaprakta dar çimdikli el
## (aralık kâğıt + iki yastıktan büyük değil) açılır: GDeri._oku_ara
static func cimdik_poz(bilgi: Dictionary, olc: float, ara := 0.0) -> Dictionary:
	var key := "%s|%.4f|%.4f" % [bilgi["id"], olc, ara]
	if _cimdik.has(key):
		return _cimdik[key]
	var eklem: Array = bilgi["eklem"]
	var karsi: Vector3 = bilgi.get("karsi", Vector3.ZERO)
	var hg: Transform3D = bilgi["hg"]
	var bas := {}
	for k in eklem.size():
		var p: String = eklem[k][4]
		if not bas.has(p):
			bas[p] = [k, 0]
		bas[p][1] += 1
	var uc := func(p: String, aci: Array, k_aci: float) -> Vector3:
		var g := hg
		var k0: int = bas[p][0]
		for j in int(bas[p][1]):
			var e: Array = eklem[k0 + j]
			var b := Basis(e[1] as Quaternion)
			if p == "Thumb" and j == 0 and karsi != Vector3.ZERO:
				b = b * Basis(karsi, deg_to_rad(k_aci))
			g = g * Transform3D(b * Basis(e[2] as Vector3, deg_to_rad(float(aci[mini(j, 2)]))), e[6])
		return g * (eklem[k0 + int(bas[p][1]) - 1][7] as Vector3)
	var hedef := (ara if ara > 0.0 else 2.0 * parmak_yari(bilgi)) / olc
	var en := [1e9, 1.0, 1.0, KARSI_GUC]
	if bas.has("Index") and bas.has("Thumb"):
		for si in range(0, 31, 2):
			var ia: Array = CIMDIK_ISARET.map(func(a: float) -> float: return a * si / 10.0)
			var iu: Vector3 = uc.call("Index", ia, 0.0)
			for ti in range(0, 26, 2):
				var ta: Array = GUC_BAS.map(func(a: float) -> float: return a * ti / 10.0)
				for ka in [15.0, 30.0, 45.0, 60.0, 75.0]:
					var tu: Vector3 = uc.call("Thumb", ta, ka)
					# Uçlar buluşsun; parmaklar az bükülsün (eşit uzaklıkta en düz poz)
					var f: float = absf(iu.distance_to(tu) - hedef) + 0.002 / olc * (si + ti) / 10.0
					if f < en[0]:
						en = [f, si / 10.0, ti / 10.0, ka]
	var out := PackedFloat32Array()
	out.resize(eklem.size())
	for k in eklem.size():
		var p: String = eklem[k][4]
		var j: int = mini(int(eklem[k][5]) - 1, 2)
		match p:
			"Index":
				out[k] = CIMDIK_ISARET[j] * float(en[1])
			"Thumb":
				out[k] = GUC_BAS[j] * float(en[2])
			_:
				# Kart tutar gibi: orta, yüzük, serçe işaretin yanında kâğıdın arkasında (işaretin açısı, dışa doğru biraz
				# daha bükük). Avuca kıvrıkken (CIMDIK_KIVRIK) kâğıdın altında yumruk oluyor, kâğıt elin üstünde havada
				# duruyor gibi okunuyordu (0.99.141 Fable).
				out[k] = CIMDIK_ISARET[j] * float(en[1]) * 0.5 + float(CIMDIK_EK.get(p, 0.0))
	var ia2: Array = CIMDIK_ISARET.map(func(a: float) -> float: return a * float(en[1]))
	var ta2: Array = GUC_BAS.map(func(a: float) -> float: return a * float(en[2]))
	var iu2: Vector3 = uc.call("Index", ia2, 0.0)
	var tu2: Vector3 = uc.call("Thumb", ta2, float(en[3]))
	var sonuc := {"acilar": out, "karsi": float(en[3]), "nokta": (iu2 + tu2) * 0.5, "u": (iu2 - tu2).normalized(),
		"hata": float(en[0]) * olc, "isaret": float(en[1]), "aralik": iu2.distance_to(tu2)}
	_cimdik[key] = sonuc
	return sonuc


## Çimdikte el kemiğinin hedefi (iskelet uzayı): [konum, küresel dönme]. P: kâğıdın kenarına yakın çimdik noktası,
## N: kâğıdın normali (çimdik ekseni buna hizalanır; işareti burada seçilir), F: kenardan kâğıdın içine (parmak yönü).
## (Gösterilen yaprağın kart tutuşu kart_poz'dan; GDeri._goster_tutus)
static func el_hedef_cimdik(bilgi: Dictionary, olc: float, P: Vector3, N: Vector3, F: Vector3, ara := 0.0) -> Array:
	var cp := cimdik_poz(bilgi, olc, ara)
	var hg: Transform3D = bilgi["hg"]
	var u0: Vector3 = cp["u"]
	var f0: Vector3 = bilgi["f0"]
	f0 = (f0 - u0 * f0.dot(u0)).normalized()
	var nokta: Vector3 = cp["nokta"]
	var n := N.normalized()
	var f := (F - n * F.dot(n)).normalized()
	var b0 := Basis(u0, f0, u0.cross(f0))
	var b1 := Basis(n, f, n.cross(f))
	var R := (b1 * b0.inverse()).orthonormalized()
	var q := Quaternion(R) * (bilgi["hq0"] as Quaternion)
	var H := P - R * (nokta - hg.origin)
	return [H, q.normalized()]


## Kart tutuşu (gösterilen yaprak; model, el ve kalınlık başına bir kez, el dinlenmede iskelet uzayında): başparmak yaprağın
## orta düzlemini dış kenarın dışından (X) aşar, ucu ön yüze değer ve kenardan KART_YAN içeride; işaret ile orta arka yüzde
## düze yakın. Döner: açılar, karşıtlık, n yaprağın normali (arka yüzden öne, avuç yanına), m düzlemde dış kenardan içe,
## nokta başparmağın ucunun orta düzlemdeki izi, uc_i / uc_t işaretin ve başparmağın uçları; kurulamazsa boş. kal: yaprağın
## kalınlığı (m). Başparmak bükülme × karşıtlık ızgarasında, parmaklar KART_PARMAK'ta, yaprak KART_EGIMLER'de, m düzlemde 10°
## adımla aranır: başparmağın ucu ön yüzde (yastığı düz), kemikleri kenarın içinde kâğıda girmeden, uçlar kenardan içeride,
## parmak yönü KART_ACI'ya yakın, yüzük ve serçe kıvrılabilir. oku: okuma kipi (KART_OKU_*; başparmak işaretin
## yastığının karşısında, uç boğumu hafif bükük, yüzük ile serçe arka yüzde; bukum: parmak köklerinin bükülmesi, derece);
## "uclar": işaret, orta, yüzük, serçenin uçları
static func kart_poz(bilgi: Dictionary, olc: float, kal: float, oku := false, bukum := 0.0, kip := "") -> Dictionary:
	var key := "%s|%.4f|%.4f%s%s" % [bilgi["id"], olc, kal, "|oku%.0f" % bukum if oku else "", "|" + kip if kip != "" else ""]
	if _kart.has(key):
		return _kart[key]
	var sonuc := {}
	_kart[key] = sonuc
	var eklem: Array = bilgi["eklem"]
	var goster := kip == "goster" and not oku
	var aci_h := GOSTER_ACI if goster else KART_ACI
	var bas := {}
	for k in eklem.size():
		var p: String = eklem[k][4]
		if not bas.has(p):
			bas[p] = [k, 0]
		bas[p][1] += 1
	if not bas.has("Thumb") or not bas.has("Index") or not bas.has("Middle") or int(bas["Thumb"][1]) < 2:
		return sonuc
	var io := 1.0 / maxf(olc, 0.0001)
	var py := kart_parmak_yari(bilgi, olc) * io
	var kl := kal * io
	var f0: Vector3 = bilgi["f0"]
	var n0: Vector3 = bilgi["n0"]
	var yan := (KART_YAN + KART_PAY) * io
	var derin := (KART_DERIN + KART_PAY) * io
	var tk: int = bas["Thumb"][0]
	var tn: int = bas["Thumb"][1]
	var ik: int = bas["Index"][0]
	var inn: int = bas["Index"][1]
	var ok: int = bas["Middle"][0]
	var onn: int = bas["Middle"][1]
	# HIZ 44: aynı arama, tablolu ve elemeli (kh_ara, dosyanın sonunda; GDERI_HIZ0=1: aşağıdaki)
	var en: Array = kh_ara(bilgi, bas, olc, kal, oku, bukum, kip) if _kh_acik else []
	var zin: Array = []
	for ti in (range(0) if _kh_acik else range(-10, 17)):
		var ta: Array = GUC_BAS.map(func(a: float) -> float: return a * ti / 10.0)
		for ka in range(-30, 121, 5):
			zin.append([ti, float(ka), _parmak_zincir(bilgi, tk, tn, ta, float(ka))])
	# Yüzük ile serçenin kıvrım katlarındaki zincirleri: [kat, [zincir, ...]]
	var zk: Array = []
	for kv: float in KART_KIVIR:
		var zl: Array = []
		for pn: String in ["Ring", "Pinky"]:
			if bas.has(pn):
				var A: Array = (KART_YUZUK if pn == "Ring" else KART_SERCE).map(func(a: float) -> float: return a * kv)
				zl.append(_parmak_zincir(bilgi, int(bas[pn][0]), int(bas[pn][1]), A, 0.0))
		zk.append([kv, zl])
	var cs := PackedFloat32Array()
	var sn := PackedFloat32Array()
	for fi in range(0, 360, 10):
		cs.append(cos(deg_to_rad(fi)))
		sn.append(sin(deg_to_rad(fi)))
	var en_p := INF
	# Okuma kipinde yaprak parmak köklerinin bükülmesi kadar avuçtan açık (KART_OKU_EGIM: o açının çevresi)
	var egimler: Array = KART_EGIMLER
	if oku:
		egimler = KART_OKU_EGIM.map(func(e: float) -> float: return e - bukum)
	for pt: Array in ([] if _kh_acik else (KART_OKU_PARMAK if oku else (GOSTER_PARMAK if goster else KART_PARMAK))):
		for E: float in egimler:
			var n := (n0 * cos(deg_to_rad(E)) + f0 * sin(deg_to_rad(E))).normalized()
			var ia: Array = (pt[0] as Array).duplicate()
			var oa: Array = (pt[1] as Array).duplicate()
			if oku:
				for j in 3:
					ia[j] = float(ia[j]) + bukum * float(KART_OKU_BUKUM_PAY[j])
					oa[j] = float(oa[j]) + bukum * float(KART_OKU_BUKUM_PAY[j])
			# İşaret ile ortanın uçları yaprağa aynı yükseklikte değsin: geride kalanın kök eklemi bükülür
			var hI := _parmak_zincir(bilgi, ik, inn, ia, 0.0)[inn].dot(n)
			var hM := _parmak_zincir(bilgi, ok, onn, oa, 0.0)[onn].dot(n)
			var geri: Array = ia if hI < hM else oa
			var gk := ik if hI < hM else ok
			var gn := inn if hI < hM else onn
			for _x in 31:
				if _parmak_zincir(bilgi, gk, gn, geri, 0.0)[gn].dot(n) >= maxf(hI, hM) - 0.0003 * io:
					break
				geri[0] = float(geri[0]) + 1.0
			var I := _parmak_zincir(bilgi, ik, inn, ia, 0.0)
			var Mi := _parmak_zincir(bilgi, ok, onn, oa, 0.0)
			var hb := -INF
			for j in range(1, I.size()):
				hb = maxf(hb, I[j].dot(n))
			for j in range(1, Mi.size()):
				hb = maxf(hb, Mi[j].dot(n))
			# Okuma kipinde yüzük ile serçe arka yüzde (_oku_yuzuk_serce): [[parmak, açılar, zincir], ...]; boğumları arka
			# yüzü aşmaz (yine de aşan olursa yaprak onlara göre)
			var rp: Array = _oku_yuzuk_serce(bilgi, bas, oa, n, hb, io) if oku else []
			for r: Array in rp:
				var Z: PackedVector3Array = r[2]
				for j in range(1, Z.size()):
					hb = maxf(hb, Z[j].dot(n))
			hb += py
			# İşaretin yastığı (uç boğumunun %60'ı): okuma kipinde başparmağın ucu onun karşısında
			var yastik := I[inn - 1].lerp(I[inn], 0.6)
			var hm := hb + kl * 0.5
			var hT := hb + kl + py
			# Kıvrık yüzük ile serçenin aşmaması gereken arka yüz (1 mm pay)
			var arka := hm - kl * 0.5 - py + 0.001 * io
			var e1 := (f0 - n * f0.dot(n)).normalized()
			var e2 := n.cross(e1)
			for c: Array in zin:
				var T: PackedVector3Array = c[2]
				var karsi_cm := 0.0
				var X := Vector3.INF
				for j in tn:
					var h0 := T[j].dot(n) - hm
					var h1 := T[j + 1].dot(n) - hm
					if h0 * h1 < 0.0:
						X = T[j] + (T[j + 1] - T[j]) * (h0 / (h0 - h1))
				if X == Vector3.INF:
					continue
				# Ucu ön yüzde (mm), son boğumu yüze yakın (yastık düz); az bükülme, az karşıtlık, yaprak avuçtan az yatık,
				# parmaklar düz takımda
				var uc := absf(T[tn].dot(n) - hT) * olc * 1000.0
				var duz := (T[tn - 1].dot(n) - hT) * olc * 1000.0
				var cez: float
				if oku:
					# Başparmak hafif bükük (KART_OKU_BUKUM); ucu işaretin yastığının karşısında (düzlemdeki uzaklık, cm)
					var dy := T[tn] - yastik
					karsi_cm = (dy - n * dy.dot(n)).length() * olc * 100.0
					cez = (uc * KART_OKU_UC_CEZA + maxf(0.0, -2.0 - duz) * 2.0 + maxf(0.0, duz - 12.0) + 0.02 * absf(float(c[1]))
						+ KART_OKU_BUKUM_CEZA * absf(float(c[0]) - KART_OKU_BUKUM) + KART_EGIM_CEZA * absf(E + bukum)
						+ float(pt[2]) + KART_OKU_KARSI_CEZA * maxf(0.0, karsi_cm - KART_OKU_KARSI * 100.0))
				else:
					cez = (uc * 2.0 + maxf(0.0, -2.0 - duz) * 2.0 + maxf(0.0, duz - 12.0) + 0.02 * absf(float(c[1]))
						+ 0.05 * absf(float(c[0])) + KART_EGIM_CEZA * (float(KART_EGIMLER[0]) - E) + float(pt[2]))
				if cez >= en_p:
					continue
				for i in cs.size():
					var mm := e1 * cs[i] + e2 * sn[i]
					# Kenar payı (cm): başparmağın ucu, işaretin ve ortanın uçları X'ten içe
					var marj := minf((T[tn] - X).dot(mm) - yan, minf((I[I.size() - 1] - X).dot(mm) - derin,
						(Mi[Mi.size() - 1] - X).dot(mm) - derin)) * olc * 100.0
					var th := rad_to_deg(atan2(e1.dot(mm), e1.dot(mm.cross(n))))
					var pp := (cez + maxf(0.0, -marj) * 20.0 + absf(th - aci_h) * 0.1
						+ maxf(0.0, aci_h - th) * KART_ACI_CEZA)
					if pp >= en_p:
						continue
					# Başparmağın kenarın içindeki kemikleri kâğıda girmesin (ucu ön yüzde olsa da orta boğum delmesin)
					var m_k := T[tn].dot(mm) - KART_YAN * io
					var dl := _kenar_delme(T, tn, n, mm, hm, m_k, kl * 0.5 + py) * olc * 1000.0
					pp += maxf(0.0, dl - KART_KENAR_PAY) * KART_KENAR
					if pp >= en_p:
						continue
					# Yüzük ve serçe: kıvrık, yaprağın arka yüzünü dış kenarın içinde aşmadan (okuma kipinde arka yüzde)
					var kk := 0.0
					if not oku:
						for z: Array in zk:
							if _kivrik_uygun(z[1], n, mm, m_k - py, arka):
								kk = z[0]
								break
						pp += KART_KIVIR_CEZA * (1.0 if kk <= 0.0 else (0.5 if kk < 1.0 else 0.0))
					if pp < en_p:
						en_p = pp
						en = [c[0], c[1], mm, T, n, hm, ia.duplicate(), oa.duplicate(), I[I.size() - 1], kk, rp, karsi_cm]
	if en.is_empty():
		return sonuc
	var kn: Vector3 = en[4]
	var khm: float = en[5]
	var kia: Array = en[6]
	var koa: Array = en[7]
	var ks: float = en[9]
	# Okuma kipinde yüzük ile serçenin açıları arka yüzdeki pozdan (_oku_yuzuk_serce)
	var rpa := {}
	for r: Array in en[10]:
		rpa[r[0]] = r[1]
	var out := PackedFloat32Array()
	out.resize(eklem.size())
	for k in eklem.size():
		var j: int = mini(int(eklem[k][5]) - 1, 2)
		match eklem[k][4]:
			"Thumb":
				out[k] = GUC_BAS[j] * float(en[0]) / 10.0
			"Index":
				out[k] = kia[j]
			"Middle":
				out[k] = koa[j]
			"Ring":
				out[k] = float(rpa["Ring"][j]) if rpa.has("Ring") else KART_YUZUK[j] * ks
			"Pinky":
				out[k] = float(rpa["Pinky"][j]) if rpa.has("Pinky") else KART_SERCE[j] * ks
	var t4: Vector3 = (en[3] as PackedVector3Array)[tn]
	# Okuma kipinde parmaklar ortaya yanlar (aralık kalmasın: _oku_yan); eklemler ve uçlar yanlanmış pozdan
	var yanla := {}
	if oku:
		var A_oku := {"Index": kia, "Middle": koa}
		for pn: String in rpa:
			A_oku[pn] = rpa[pn]
		yanla = _oku_yan(bilgi, bas, A_oku, olc)
	sonuc["yan"] = yanla
	# Dört parmağın eklemleri ve uçları bu pozda (yaprağın kenarlarına göre yerleşim: GDeri._goster_yan)
	var pe := PackedVector3Array()
	var uclar := PackedVector3Array()
	var Zi := _parmak_zincir(bilgi, ik, inn, kia, 0.0, float(yanla.get("Index", 0.0)))
	for Z: PackedVector3Array in [Zi, _parmak_zincir(bilgi, ok, onn, koa, 0.0)]:
		pe.append_array(Z)
		uclar.append(Z[Z.size() - 1])
	for pn: String in ["Ring", "Pinky"]:
		if bas.has(pn):
			var A: Array = rpa[pn] if rpa.has(pn) else (KART_YUZUK if pn == "Ring" else KART_SERCE).map(
				func(a: float) -> float: return a * ks)
			var Z := _parmak_zincir(bilgi, int(bas[pn][0]), int(bas[pn][1]), A, 0.0, float(yanla.get(pn, 0.0)))
			pe.append_array(Z)
			uclar.append(Z[Z.size() - 1])
	sonuc["parmak"] = pe
	sonuc["uclar"] = uclar
	# Tanı: başparmağın orta düzlemi kestiği yer (X) ile işaretin ve ortanın kök eklemleri ucun ne kadar altında (m)
	var TT: PackedVector3Array = en[3]
	var kmm: Vector3 = en[2]
	var xk := INF
	for j in tn:
		var h0 := TT[j].dot(kn) - khm
		var h1 := TT[j + 1].dot(kn) - khm
		if h0 * h1 < 0.0:
			xk = (t4 - (TT[j] + (TT[j + 1] - TT[j]) * (h0 / (h0 - h1)))).dot(kmm) * olc
	sonuc["x_kenar"] = xk
	sonuc["kok"] = minf((t4 - _parmak_zincir(bilgi, ik, inn, kia, 0.0)[0]).dot(kmm),
		(t4 - _parmak_zincir(bilgi, ok, onn, koa, 0.0)[0]).dot(kmm)) * olc
	sonuc["acilar"] = out
	sonuc["kip"] = kip
	sonuc["karsi"] = float(en[1])
	# Okuma kipinde başparmağın ucunun işaretin yastığına düzlemdeki uzaklığı (cm; GDeri._oku_kart_ara puanlar)
	sonuc["karsi_cm"] = en[11]
	sonuc["n"] = kn
	sonuc["m"] = en[2]
	sonuc["nokta"] = t4 - kn * (t4.dot(kn) - khm)
	sonuc["uc_t"] = t4
	sonuc["uc_i"] = Zi[Zi.size() - 1]
	return sonuc


## Okuma kipinde parmakların yanlaması (derece; {parmak: açı}, yalnız 0 olmayanlar): işaret ile yüzük ortaya, serçe yüzüğe
## doğru, kök eklemde bükmeden sonra parmağın sırt normali çevresinde 0,5° adımla; komşunun ekseniyle yan uzaklık (k0 yönünde; orta/uç boğum ve uç,
## eklem sırasıyla eşlenir) iki yan yarı kalınlık + OKU_YAN_ARA'nın altına inmeden en büyük açı, en çok OKU_YAN_EN.
## A: parmak başına kart_poz'un açıları
## Rahat elde parmakların yanlaması (_oku_yan ölçüsüyle; el bilgisi ve ölçek başına bir kez). 0.99.144 inceleme14 (43o
## Fatih konuşurken, iki ajan ve sahibi: "parmak araları açık", "eli çok açık"): rahat kıvrımda (RAHAT) Fatih'in ince
## parmaklarının arasında ~1 cm aralık kalıyor, jestte kaldırılan el önden yelpaze gibi açılıyordu. Kalın parmaklı
## modellerde (Nihat2) aralık az, yanlama küçük ya da sıfır. KAVRAMA_RAHATYAN0=1 eskisi.
static func rahat_yan(sk: Skeleton3D, bilgi: Dictionary, olc: float) -> Dictionary:
	var anahtar := "_rahat_yan|%.3f" % olc
	if bilgi.has(anahtar):
		return bilgi[anahtar]
	parmak_olc(sk, bilgi)
	var eklem: Array = bilgi["eklem"]
	var bas := {}
	for k in eklem.size():
		var p: String = eklem[k][4]
		if not bas.has(p):
			bas[p] = [k, 0]
		bas[p][1] += 1
	var A := {}
	for p: String in RAHAT:
		A[p] = RAHAT[p]
	var out := _oku_yan(bilgi, bas, A, olc)
	bilgi[anahtar] = out
	return out


## Jestte parmak aralama yönü (el başına bir kez; ayrı durması yerel yolda sık çalışan _jest_yan'ı çevrilebilir kılıyor)
static func _jest_yan_kur(sk: Skeleton3D, bilgi: Dictionary) -> void:
	parmak_olc(sk, bilgi)
	var eklem: Array = bilgi["eklem"]
	var bas := {}
	for i in eklem.size():
		var p: String = eklem[i][4]
		if not bas.has(p):
			bas[p] = [i, 0]
		bas[p][1] += 1
	var yon := {}
	if bilgi.has("k0") and bas.has("Middle"):
		var k0: Vector3 = bilgi["k0"]
		var zin := func(p: String, y: float) -> float:
			var z := _parmak_zincir(bilgi, int(bas[p][0]), int(bas[p][1]), JEST_PARMAK[p], 0.0, y)
			return z[z.size() - 1].dot(k0)
		var om: float = zin.call("Middle", 0.0)
		for p: String in JEST_YAN:
			if bas.has(p):
				yon[p] = signf(absf(float(zin.call(p, 4.0)) - om) - absf(float(zin.call(p, -4.0)) - om)) * float(JEST_YAN[p])
	bilgi["_jest_yan"] = yon


## W20 FX-A JEST ELİ: parmakların yelpazesi (derece). k 1: rahat elin yanlaması, 0: komşusundan uzağa JEST_YAN. İşaret (+/-) model
## ve ele göre: yan uzaklığı büyüten yön
static func _jest_yan(sk: Skeleton3D, bilgi: Dictionary, olc: float, k: float) -> Dictionary:
	var rah := {} if _rahatyan0 else rahat_yan(sk, bilgi, olc)
	if not bilgi.has("_jest_yan"):
		_jest_yan_kur(sk, bilgi)
	var out := {}
	for p: String in bilgi["_jest_yan"]:
		out[p] = lerpf(float(bilgi["_jest_yan"][p]), float(rah.get(p, 0.0)), k)
	return out


static func _oku_yan(bilgi: Dictionary, bas: Dictionary, A: Dictionary, olc: float) -> Dictionary:
	var out := {}
	var rk := float(bilgi.get("parmak_r_k", 0.0))
	if rk <= 0.0:
		return out
	var k: Vector3 = bilgi["k0"]
	var hedef := 2.0 * rk + OKU_YAN_ARA / maxf(olc, 0.0001)
	var zin := func(p: String, y: float) -> PackedVector3Array:
		return _parmak_zincir(bilgi, int(bas[p][0]), int(bas[p][1]), A[p], 0.0, y)
	var ara := func(Za: PackedVector3Array, Zb: PackedVector3Array) -> float:
		var m := INF
		for j in range(1, mini(Za.size(), Zb.size())):
			m = minf(m, absf((Za[j] - Zb[j]).dot(k)))
		return m
	for cift: Array in [["Index", "Middle"], ["Ring", "Middle"], ["Pinky", "Ring"]]:
		var p: String = cift[0]
		var r: String = cift[1]
		if not bas.has(p) or not bas.has(r) or not A.has(p) or not A.has(r):
			continue
		var Zr: PackedVector3Array = zin.call(r, float(out.get(r, 0.0)))
		var a0: float = ara.call(zin.call(p, 0.0), Zr)
		if a0 <= hedef:
			continue
		# Ortaya yaklaştıran işaret: yan uzaklığı küçülten
		var s := 1.0 if float(ara.call(zin.call(p, 1.0), Zr)) < a0 else -1.0
		var en := 0.0
		var a := 0.5
		while a <= OKU_YAN_EN + 0.001:
			if float(ara.call(zin.call(p, s * a), Zr)) < hedef:
				break
			en = s * a
			a += 0.5
		if en != 0.0:
			out[p] = en
	return out


## Başparmak zincirinin (kapsül) dış kenarın içinde kalan kısmının yaprağa girmesi (iskelet birimi; > 0 girer): sinir (yarı
## kalınlık + parmak yarı kalınlığı) eksi kemiklerin orta düzleme en küçük uzaklığı. T: kart_poz'un başparmak zinciri, tn:
## eklem sayısı, n / hm: yaprağın normali ve orta düzlemi, mm / m_k: düzlemde dış kenardan içe ve dış kenarın yeri. Kemik
## kenarda kırpılır; doğru parçasında en küçük uzaklık uçlarda ya da orta düzlemi kestiği yerdedir (0)
static func _kenar_delme(T: PackedVector3Array, tn: int, n: Vector3, mm: Vector3, hm: float, m_k: float,
		sinir: float) -> float:
	var en := 0.0
	for j in tn:
		var ma := T[j].dot(mm) - m_k
		var mb := T[j + 1].dot(mm) - m_k
		if ma < 0.0 and mb < 0.0:
			continue
		var s0 := 0.0 if ma >= 0.0 else ma / (ma - mb)
		var s1 := 1.0 if mb >= 0.0 else ma / (ma - mb)
		var ha := T[j].dot(n) - hm
		var hb := T[j + 1].dot(n) - hm
		var h0 := ha + (hb - ha) * s0
		var h1 := ha + (hb - ha) * s1
		var d := 0.0 if h0 * h1 <= 0.0 else minf(absf(h0), absf(h1))
		en = maxf(en, sinir - d)
	return en


## Okuma kipinde yüzük ile serçe (kart_poz oku): ortanın açıları (oa; köke KART_OKU_EK, uca yarısı), kök eklem ortanınkinden
## KART_OKU_KOK aralığında 2° adımla: ucu işaret ile ortanın en yüksek boğumunun düzeyine (h_ust, n yönünde; arka yüz eksi
## parmak yarı kalınlığı) en yakın, boğumları onu 0,3 mm'den çok aşmadan. Döner: [[parmak, açılar, zincir], ...]
static func _oku_yuzuk_serce(bilgi: Dictionary, bas: Dictionary, oa: Array, n: Vector3, h_ust: float, io: float) -> Array:
	var out: Array = []
	var tol := 0.0003 * io
	for pn: String in ["Ring", "Pinky"]:
		if not bas.has(pn):
			continue
		var k0: int = bas[pn][0]
		var nn: int = bas[pn][1]
		var ek: float = KART_OKU_EK[pn]
		var en_a: Array = []
		var en_z := PackedVector3Array()
		var en_f := INF
		for a0 in range(int(KART_OKU_KOK[0]), int(KART_OKU_KOK[1]) + 1, 2):
			var A: Array = [float(oa[0]) + ek + a0, float(oa[1]) + ek, float(oa[2]) + ek * 0.5]
			var Z := _parmak_zincir(bilgi, k0, nn, A, 0.0)
			var ust := -INF
			for j in range(1, Z.size()):
				ust = maxf(ust, Z[j].dot(n))
			# Arka yüzü aşan boğuma büyük ceza; yoksa ucun düzeye uzaklığı
			var f := absf(Z[nn].dot(n) - h_ust) + maxf(0.0, ust - h_ust - tol) * 10.0
			if f < en_f:
				en_f = f
				en_a = A
				en_z = Z
		out.append([pn, en_a, en_z])
	return out


## Kıvrık parmakların (zl: _parmak_zincir'ler) kemikleri yaprağın arka yüzünü (n yönünde arka'dan öteye) dış kenarın içinde
## (mm yönünde m_k'dan içe) aşmıyor mu; kemik kenarda kırpılır, dışarıda kalan kısmı serbest
static func _kivrik_uygun(zl: Array, n: Vector3, mm: Vector3, m_k: float, arka: float) -> bool:
	for Z: PackedVector3Array in zl:
		for j in Z.size() - 1:
			var ma := Z[j].dot(mm) - m_k
			var mb := Z[j + 1].dot(mm) - m_k
			if ma < 0.0 and mb < 0.0:
				continue
			var ha := Z[j].dot(n)
			var hb := Z[j + 1].dot(n)
			if (ma >= 0.0 and ha > arka) or (mb >= 0.0 and hb > arka):
				return false
			if ma * mb < 0.0 and ha + (hb - ha) * (ma / (ma - mb)) > arka:
				return false
	return true


## Parmağın eklemleri ve ucu (iskelet uzayı, el dinlenmede; cimdik_poz'un "uc"u gibi): k0 parmağın ilk eklemi, n eklem sayısı,
## aci derece (üçüncüden sonrası üçüncü), k_aci başparmağın karşıtlığı
static func _parmak_zincir(bilgi: Dictionary, k0: int, n: int, aci: Array, k_aci: float, yan := 0.0) -> PackedVector3Array:
	var eklem: Array = bilgi["eklem"]
	var karsi: Vector3 = bilgi.get("karsi", Vector3.ZERO)
	var g: Transform3D = bilgi["hg"]
	var out := PackedVector3Array()
	for j in n:
		var e: Array = eklem[k0 + j]
		var b := Basis(e[1] as Quaternion)
		if e[4] == "Thumb" and j == 0 and karsi != Vector3.ZERO:
			b = b * Basis(karsi, deg_to_rad(k_aci))
		b = b * Basis(e[2] as Vector3, deg_to_rad(float(aci[mini(j, 2)])))
		# Yanlama bükmeden sonra, parmağın sırt normali çevresinde (kök 60–70° bükükken avuç normali çevresinde dönmek
		# parmağı yana neredeyse taşımıyordu)
		if j == 0 and yan != 0.0 and e[4] != "Thumb":
			b = b * Basis(e[8] as Vector3, deg_to_rad(yan))
		g = g * Transform3D(b, e[6])
		out.append(g.origin)
	out.append(g * (eklem[k0 + n - 1][7] as Vector3))
	return out


## Eklem başına açılar (derece; eklem sırasıyla). Güç tutuşu: parmak düzleminde (x: parmak yönü, y: avuç normali) kökten
## başlayarak her boğum, ucu silindirin (merkez: avuç ortasından n yönünde AVUC_YARI + r, yarıçap r + PARMAK_YARI)
## çevresine değdirecek en küçük açıyla bükülür (en çok 105°).
static func _acilar(bilgi: Dictionary, tur: String, r_s: float, olc: float) -> PackedFloat32Array:
	var anahtar := "%s|%s|%.4f|%.1f" % [bilgi["id"], tur, r_s, float(bilgi.get("on_kiv", 0.0))]
	if _poz.has(anahtar):
		return _poz[anahtar]
	var eklem: Array = bilgi["eklem"]
	var out := PackedFloat32Array()
	out.resize(eklem.size())
	var av_yari := avuc_yari(bilgi) / olc
	var p_yari := parmak_yari(bilgi) / olc
	var merkez := Vector2(0.0, av_yari + r_s)
	var R := r_s + p_yari
	var k := 0
	while k < eklem.size():
		var e: Array = eklem[k]
		var p: String = e[4]
		# Bu parmağın üç eklemi
		var boylar: Array = []
		var n := 0
		while k + n < eklem.size() and eklem[k + n][4] == p:
			boylar.append(eklem[k + n][3])
			n += 1
		for j in n:
			if tur == "rahat":
				out[k + j] = (RAHAT_BAS if p == "Thumb" else RAHAT.get(p, RAHAT["Middle"]))[mini(j, 2)]
			elif tur == "jest":
				# W20 FX-A JEST ELİ: rahat kıvrımdan jest elininkine (r_s 1 -> 0)
				var kj := clampf(r_s, 0.0, 1.0)
				out[k + j] = (RAHAT_BAS[mini(j, 2)] * lerpf(ACIK_BAS_PAY, 1.0, kj)) if p == "Thumb" \
						else lerpf(float(JEST_PARMAK.get(p, JEST_PARMAK["Middle"])[mini(j, 2)]), float(RAHAT.get(p, RAHAT["Middle"])[mini(j, 2)]), kj)
			elif tur == "acik":
				# W20 FX-D AÇIK EL: rahat kıvrımın r_s katı (başparmak ACIK_BAS_PAY'dan)
				# G43 koşu eli: 1'in üstü gevşek yarım yumruk (rahat kıvrımın katı)
				var ka := clampf(r_s, 0.0, 2.6)
				out[k + j] = (RAHAT_BAS[mini(j, 2)] * lerpf(ACIK_BAS_PAY, 1.0, minf(ka, 1.8))) if p == "Thumb" \
						else float(RAHAT.get(p, RAHAT["Middle"])[mini(j, 2)]) * ka
			elif p == "Thumb":
				out[k + j] = GUC_BAS[mini(j, 2)]
			if j == 0 and p != "Thumb" and tur in ["rahat", "jest", "acik"]:
				out[k] -= float(bilgi.get("on_kiv", 0.0))      # G38 TARAK
		if tur != "rahat" and tur != "acik" and tur != "jest" and p != "Thumb":
			# Kök: avuç ortasından parmak yönünde kok_f, avuç yüzeyinde
			var pos := Vector2(bilgi["kok_f"], 0.0)
			var yon := 0.0
			for j in n:
				var l: float = boylar[j]
				var en := 0.0
				var en_f := 1e9
				for a in range(0, 106, 3):
					var q := yon + deg_to_rad(a)
					var u := pos + Vector2(cos(q), sin(q)) * l
					# Uç silindire en yakın; içine girmesin (girerse ceza)
					var dd := u.distance_to(merkez) - R
					var f := absf(dd) + (0.0 if dd >= 0.0 else 3.0 * -dd)
					if f < en_f:
						en_f = f
						en = float(a)
				out[k + j] = en
				yon += deg_to_rad(en)
				pos += Vector2(cos(yon), sin(yon)) * l
			_uydur(bilgi, eklem, k, n, out, r_s, av_yari, p_yari)
		k += n
	_poz[anahtar] = out
	return out


## 3B ileri kinematikle düzeltme: 2B sarma açıları bir katsayıyla ölçeklenir; parmak ucu (X4) silindirin (eksen: avuç
## ortasından n0 yönünde av + r, doğrultu k0) yüzeyine (r + parmak yarı kalınlığı) en yakın gelen katsayı seçilir.
## Dinlenmedeki el çerçevesinde hesaplanır (kavrama el ile birlikte döner).
static func _uydur(bilgi: Dictionary, eklem: Array, k: int, n: int, out: PackedFloat32Array, r_s: float, av: float, py: float) -> void:
	var hg: Transform3D = bilgi["hg"]
	var c0: Vector3 = (bilgi["avuc_g"] as Vector3) + (bilgi["n0"] as Vector3) * (av + r_s)
	var ax: Vector3 = bilgi["k0"]
	var hedef := r_s + py
	var temel: Array = []
	for j in n:
		temel.append(out[k + j])
	var en_s := 1.0
	var en_f := 1e9
	for si in range(30, 171, 4):
		var sc := si / 100.0
		var g := hg
		for j in n:
			var e: Array = eklem[k + j]
			var a := deg_to_rad(minf(float(temel[j]) * sc, 115.0))
			g = g * Transform3D(Basis(e[1] as Quaternion) * Basis(e[2] as Vector3, a), e[6])
		var uc: Vector3 = g * (eklem[k + n - 1][7] as Vector3)
		var d := uc - c0
		var dist := (d - ax * d.dot(ax)).length()
		var f := absf(dist - hedef) + (0.0 if dist >= hedef else 2.0 * (hedef - dist))
		if f < en_f:
			en_f = f
			en_s = sc
	for j in n:
		out[k + j] = minf(float(temel[j]) * en_s, 115.0)


## El kemiğinin hedefi (iskelet uzayı): [konum, küresel dönme]. P: kabza noktası, A: kabza ekseni (birim; güçte uç yönü),
## fd: ön kolun doğrultusu (dirsekten ele; parmak yönünün başvurusu), r_s: yarıçap (iskelet birimi), n_ist: avucun bakması
## istenen yön (kalkan; Vector3.ZERO: serbest). Ekseni simetrik tutuşta (kalkan tutamağı) boğum hattının işareti n_ist'e
## göre seçilir.
static func el_hedef(bilgi: Dictionary, P: Vector3, A: Vector3, fd: Vector3, r_s: float, olc: float, n_ist := Vector3.ZERO) -> Array:
	var k := A.normalized()
	var f := fd - k * fd.dot(k)
	if f.length() < 0.25:
		# Ön kol eksene koşut: parmak yönü eksene dik, ön kolun ve yukarının düzleminden
		var yedek := k.cross(Vector3.UP)
		if yedek.length() < 0.1:
			yedek = k.cross(Vector3.RIGHT)
		f = f.lerp(yedek.normalized() * signf(yedek.dot(fd) + 0.001), 1.0 - f.length() / 0.25)
	f = f.normalized()
	var s: float = bilgi["s"]
	var n := (f.cross(k) * s).normalized()
	if n_ist != Vector3.ZERO and n.dot(n_ist) < 0.0:
		k = -k
		n = -n
	var k0: Vector3 = bilgi["k0"]
	var f0: Vector3 = bilgi["f0"]
	var n0: Vector3 = bilgi["n0"]
	var b0 := Basis(k0, f0, n0)
	var b1 := Basis(k, f, n)
	var R := (b1 * b0.inverse()).orthonormalized()
	var q := Quaternion(R) * (bilgi["hq0"] as Quaternion)
	var C := P - n * (r_s + avuc_yari(bilgi) / olc)
	var H := C - Basis(q) * (bilgi["avuc_l"] as Vector3)
	return [H, q.normalized(), n]


## Elde tutulan eşyanın tutuş tanımı: [anahtar, eşya düğümü] ya da [] (tabloda yok)
static func esya_bul(el: Node3D, rig: Rig, gizli: Array) -> Array:
	var wr := el.get_node_or_null("Wrist")
	for c in el.get_children():
		if c == wr or not c is Node3D or not (c as Node3D).visible or c.has_meta("not_held") or gizli.has(c):
			continue
		# esya_kok: eşyanın asıl düğümü (Duelist: bağlama düğümünün altındaki Blades kılıcı; düşerken o taşınır)
		var kok: Node3D = c.get_meta("esya_kok", c) if is_instance_valid(c.get_meta("esya_kok", c)) else c
		if rig != null and c == rig.arm_shield:
			return ["shield", kok]
		var t := str(c.get_meta("esya_tur", ""))
		if TABLO.has(t):
			return [t, kok]
		# İş aletleri (Items.attach_tool; kök avucun ortası, +Z sap elden işe): tek elle güç tutuşu
		var tk := str(c.get_meta("tool_kind", ""))
		if (tk in ARAC or (K38 and tk in ARAC38)) and str(c.get_meta("tool_mode", "")) != "two":
			return ["arac", c]
		if str(c.get_meta("tool_kind", "")) == "bucket":
			return ["bucket", c]
		# Rig.hold_item kabı (ele verilen belge, kitap, tomar, küçük eşya): düz tutuş, avuç yukarı, eşyanın altında
		if rig != null and c == rig.get("_held"):
			# Eşyanın kendi tutuşu (modelin "kavra" ya da "esya_tur" metası: termos, şarap şişesi, kazık), yoksa düz tutuş
			var es: Node = c.get_child(0) if c.get_child_count() > 0 else c
			var kv := str(es.get_meta("kavra", es.get_meta("esya_tur", "")))
			return [kv if TABLO.has(kv) else "duz", c]
	return []


## ---------------------------------------------------------------------------------------------------------------------
## EŞYANIN GERÇEK MODELİ (Hedef 3; KARAR 1, 3, 4, 5): model açıkken tablodaki eşyanın yordamsal ağları gizlenir, aynı
## düğümün çocuğu olarak GLB modeli takılır (düşen silah, Rig._holding, pişirme ve denetimler aynen çalışır). Oyun boyu
## hedeflenir (KARAR 5). Kalibrasyon: modelin ana ekseni köşelerin ana bileşeninden (PCA; Tripo bazı aletleri çapraz
## üretmiş), uç yönü ve yan yönü (kılıcın eğrisi, baltanın ağzı) ipucuyla işaretlenir. Eşya tarafı: dip (eşya yerelinde
## +Y ekseninde modelin dip ucunun yeri, m), boy (oyun boyu, m). Kalkan: yüz normali, yukarı ve çap.
## Pişmiş kalabalıkta model doku rengi köşe rengine örneklenir (KARAR 3b; Crowd köşe rengini çarpar).
## Model yok ya da kötü (rapor: "model iste"): mızrak (Tripo mızrağı kısa, kalın ve kendi uzayında çapraz yatık).
## Tek elle güç tutuşuyla tutulan iş aletleri ve modelleri (ip: tutuş noktası, dipten boyun bu kesri)
const ARAC := {"hammer": ["esya_cekic", 0.2], "mallet": ["esya_tokmak", 0.25], "axe": ["esya_balta", 0.15],
	"cleaver": ["esya_satir", 0.18], "knife": ["esya_bicak", 0.2, Vector3(0, 0, 1)], "pickaxe": ["esya_kazma", 0.15], "brush": ["esya_firca", 0.15],
	"chisel": ["", 0.0]}
## G38 (KUTU YASAĞI): kalan aletlerin modelleri. Sapı elle tutulan aletlerde ip (tutuş noktası) ilkel aletin kökünün sap boyundaki
## yeridir. "two" aletleri de (kürek, süpürge, tokmak: kişinin çocuğu, GDeri'nin tek el tutuşuna girmez) Items.tool_model'de takılır.
## Sıra: [katalog adı, tutuş kesri, çevirme: "u" uç yönü ters (manivelanın demir ucu ince), "y" ağız ters (testere)].
## Kataloğun küreğinin sap başında kopuk, havada parçalar var: kürek kodla yapıldı (tools/model/esya38.py). GDERI_ESYA380=1: ilkel
const ARAC38 := {"shovel": ["el/esya_kurek", 0.05], "broom": ["esya_supurge", 0.04], "ladle": ["esya_kepce", 0.12],
	"paddle": ["el/esya_karistirma_kuregi", 0.07], "saw": ["esya_testere", 0.15, "y"], "rammer": ["esya_harbi", 0.03],
	"powder_ladle": ["esya_barut_kepcesi", 0.03], "handspike": ["esya_manivela", 0.17, "u"], "chisel": ["esya_cekic", 0.2]}
static var K38 := not OS.has_environment("GDERI_ESYA380")

static func arac_model(kind: String) -> Array:
	if K38 and ARAC38.has(kind):
		return ARAC38[kind]
	return ARAC.get(kind, ["", 0.0])


const MODEL := {
	# Kılıç: ağız yayın dış yanıdır ve düşmana bakar, uç geriye kıvrılır (eskiden ters takılıydı: uç öne, oraklı gibi)
	"sword": {"glb": "res://assets/models/g/silah/silah_kilic.glb", "uc": Vector3(0, 0, -1), "yan": Vector3(0, -1, 0), "dip": -0.125, "boy": 0.95, "kabza": Vector3.ZERO},
	"spathion": {"glb": "res://assets/models/g/silah/silah_spathion.glb", "uc": Vector3(0, 0, 1), "yan": Vector3(1, 0, 0), "dip": -0.135, "boy": 0.955, "kabza": Vector3.ZERO},
	# "sword" tutan Bizans/Latin askeri (Soldier.equip herkese Osmanlı kılıcı veriyordu): düz kılıç, kabzası aynı yerde
	"sword_biz": {"glb": "res://assets/models/g/silah/silah_spathion.glb", "uc": Vector3(0, 0, 1), "yan": Vector3(1, 0, 0), "dip": -0.149, "boy": 0.955, "kabza": Vector3.ZERO},
	# Yan: yayın sırtı (kabzanın kirişten uzak yüzü) düğümün +Z'sine (yordamsal yay: kiriş ve kol uçları -Z, okçu yanı). Eskiden
	# (0, -1, 0): kollar hedefe doğru kıvrık, yay ters tutuluyordu (sahibi 7 Ara: "herkes oku ters tutuyor"; ölçü: kabza
	# z −0,07, uçlar +0,11). Modelde kiriş yok: model_tak uçların arasına kiriş gerer (_kiris).
	"bow": {"glb": "res://assets/models/g/silah/silah_yay.glb", "uc": Vector3(0, 0, 1), "yan": Vector3(0, 1, 0), "merkez": true, "boy": 0.95, "kiris": true},
	"axe": {"glb": "res://assets/models/g/esya/esya_balta.glb", "uc": Vector3(-0.5, 0.86, 0), "yan": Vector3(0, 0, 1), "dip": -0.16, "boy": 0.95},
	"torch": {"glb": "res://assets/models/g/esya/esya_mesale.glb", "uc": Vector3(-0.5, 0.86, 0), "yan": Vector3(0, 0, 1), "dip": -0.15, "boy": 1.02},
	# 0.99.137: Osmanlı kalkanı yeni model (kırmızı-altın ipek sarmallı hasır, çelik göbek; eski hasır modelde delikler vardı)
	# G38: madenci kazması (Person.equip "pick": sap -0,27..0,51, baş üstte)
	"pick": {"glb": "res://assets/models/g/esya/esya_kazma.glb", "dip": -0.27, "boy": 0.84, "k38": true},
	# G38 "ileri": ortadaki ön nokta göbeğin sivri ucudur (levhadan 12 cm önde): uç hizalanınca levha tutamağın gerisine
	# düşüyor, yumruk ve ön kol kalkanın önünden çıkıyordu
	"shield_osm": {"glb": "res://assets/models/g/silah/silah_kalkan_osm2.glb", "kalkan": true, "on": Vector3(1, 0, 0), "cap": 0.56, "ileri": 0.1},
	"shield_biz": {"glb": "res://assets/models/g/silah/silah_bizans_kalkan.glb", "kalkan": true, "on": Vector3(1, 0, 0), "cap": 0.62},
}
static var _kal: Dictionary = {}
static var _ps: Dictionary = {}


## Modelin kalibrasyonu (GLB başına bir kez): [merkez, ana eksen (uç yönünde), yan, uzunluk, dip noktası]
static var MODEL_ARAC: Dictionary = {}

static func _kalibre(anahtar: String, n: Node3D, t: Dictionary) -> Dictionary:
	if _kal.has(anahtar):
		return _kal[anahtar]
	var pts := PackedVector3Array()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := mi.transform          # ağaçta olmayan düğümde de (Items.tool_model) çalışır
		var pp: Node = mi.get_parent()
		while pp != n and pp is Node3D:
			xf = (pp as Node3D).transform * xf
			pp = pp.get_parent()
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				pts.append(xf * v)
	var m := Vector3.ZERO
	for p in pts:
		m += p
	m /= maxf(pts.size(), 1)
	var o := {}
	if t.get("kalkan", false):
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		var mz := (lo + hi) * 0.5
		var on: Vector3 = t["on"]
		var boy := maxf(hi.y - lo.y, hi.z - lo.z)
		# Kavisli kalkan: ortasındaki ön yüz (merkez çevresinde, yüz normali boyunca en öndeki köşe; arkadaki kayış/tutamak
		# yüzünden arka yüz değil)
		var on_y := -1e9
		for p in pts:
			var d := p - mz
			if (d - on * d.dot(on)).length() < 0.12 * boy:
				on_y = maxf(on_y, p.dot(on))
		if on_y < -1e8:
			on_y = hi.dot(on)
		o = {"merkez": mz, "boy": boy, "on_nokta": mz - on * mz.dot(on) + on * on_y}
	else:
		# Ana bileşen: kovaryansın güç yinelemesi
		var cx := Vector3.ZERO
		var cy := Vector3.ZERO
		var cz := Vector3.ZERO
		for p in pts:
			var d := p - m
			cx += d * d.x
			cy += d * d.y
			cz += d * d.z
		var b := Basis(cx, cy, cz)
		var ip: Vector3 = (t["uc"] as Vector3).normalized() if t.has("uc") else Vector3(0.577, 0.577, 0.577)
		var e: Vector3 = ip
		for i in 30:
			e = (b * e).normalized()
		if t.has("kabza"):      # ekseni bilinen kılıç: kıvrık namlunun köşe ağırlığı kabzayı elden kaydırmasın
			m = t["kabza"]
			e = ip
		if t.has("uc") and e.dot(t["uc"]) < 0.0:
			e = -e
		if not t.has("uc"):
			# Baş (alet ağzı) yanı: eksenden en uzağa taşan köşenin bulunduğu yarı; ağız yönü baş köşelerinin eksen dışı ortalaması
			var en_r := 0.0
			var en_s := 1.0
			for p in pts:
				var d := p - m
				var rr := (d - e * d.dot(e)).length()
				if rr > en_r:
					en_r = rr
					en_s = signf(d.dot(e))
			if en_s < 0.0:
				e = -e
		if "u" in str(t.get("cevir", "")):
			e = -e
		if not t.has("yan"):
			# Ağzın yanı: uç yarısının eksen dışı ortalaması (uç ipucu verilen iş aletinde de)
			var yv := Vector3.ZERO
			for p in pts:
				var d := p - m
				if d.dot(e) > 0.0:
					yv += d - e * d.dot(e)
			t["yan"] = yv.normalized() if yv.length() > 0.0001 else e.cross(Vector3.UP).normalized()
		var lo := 1e9
		var hi := -1e9
		for p in pts:
			var s := (p - m).dot(e)
			lo = minf(lo, s)
			hi = maxf(hi, s)
		var yan: Vector3 = t["yan"]
		if "y" in str(t.get("cevir", "")):
			yan = -yan
		yan = (yan - e * yan.dot(e)).normalized()
		o = {"merkez": m, "eksen": e, "yan": yan, "boy": hi - lo, "dip": m + e * lo}
	_kal[anahtar] = o
	return o


## W20 FX-E onarım (20 hamal-1/3 on34, çürütücü engel: "parmaklar / kol yırtık kumaş gibi"): iş aletlerinin kabza yarıçapı tabloda
## tek sayıydı (arac r 1,7 cm); görünen modellerin sapı ondan kalın (tokmak ~3 cm): parmaklar 1,7 cm'lik sapa göre kıvrılıp
## uçları sapın İÇİNDE kalıyor, dışarıda testere dişi gibi dört parça görünüyordu. Kabza, görünen ağın tutuş noktasındaki
## kesitinden ölçülür (5 düzlem; merkez ve yarıçap, aletin yereli). Model başına bir kez. GDERI_FX3E0=1 / GDERI_FX3EKABZA0=1: tablo
static var FX3E_KABZA := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EKABZA0")
const KABZA_YARI := 0.03      # ölçülen dilimin yarı boyu (m)
const KABZA_EN := 0.05        # bundan kalın kesit sap değildir (tabloya dönülür)
static var _kabza: Dictionary = {}

static func arac_tablo(node: Node3D, t: Dictionary) -> Dictionary:
	if not FX3E_KABZA:
		return t
	var sil: Array = node.get_meta("gderi_silah", [])
	if sil.is_empty() or not is_instance_valid(sil[0]):
		return t
	var key := str(node.get_meta("tool_kind", ""))
	if not _kabza.has(key):
		var k := _kabza_olc(sil[0] as Node3D)
		var yeni := {}
		if k.size() == 2 and float(k[1]) > 0.006 and float(k[1]) < KABZA_EN:
			yeni = t.duplicate()
			yeni["r"] = k[1]
			yeni["o"] = k[0]
		_kabza[key] = yeni
	var y: Dictionary = _kabza[key]
	return t if y.is_empty() else y


## G38: takılı modelin yerel +Z'deki `zc` noktasında kesiti ([merkez, yarıçap] ya da []; iki elli aletin alt eli, tüfeğin kabzası
## ve ön kundağı). 2 cm adımla ölçülür, anahtar + adım başına bir kez. En kalın KABZA_EN (değilse sap sayılmaz)
## yerel: kesit w'nin kendi uzayında (tüfek kişinin çocuğu, omuzda durur); değilse w'nin durduğu düğümün uzayında (alet ağı)
static func kesit(w: Node3D, anahtar: String, zc: float, yerel := false) -> Array:
	var ad := roundi(zc / 0.02)
	var key := "%s|%d" % [anahtar, ad]
	if not _kabza.has(key):
		var k := _kabza_olc(w, ad * 0.02, yerel)
		_kabza[key] = k if k.size() == 2 and float(k[1]) > 0.006 and float(k[1]) < KABZA_EN else []
	return _kabza[key]


## [kesitin merkezi (aletin yereli), yarıçap]: sap yerel +Z, tutuş noktası z 0
static func _kabza_olc(w: Node3D, zc := 0.0, yerel := false) -> Array:
	var ps := PackedVector2Array()
	var f := _kabza_ucgen(w)
	if yerel:
		f = w.transform.affine_inverse() * f
	# Beş düzlemin hepsi zc ± KABZA_YARI arasında: bütünüyle dışındaki üçgen hiçbirini kesmez
	var alt := zc + KABZA_YARI * -2.0 * 0.5
	var ust := zc + KABZA_YARI * 2.0 * 0.5
	for i in range(0, f.size(), 3):
		var az := f[i].z
		var bz := f[i + 1].z
		var cz := f[i + 2].z
		if (az < alt and bz < alt and cz < alt) or (az > ust and bz > ust and cz > ust):
			continue
		for d in 5:
			var z0 := zc + KABZA_YARI * (d - 2) * 0.5
			for j in 3:
				var a := f[i + j]
				var b := f[i + (j + 1) % 3]
				if (a.z - z0) * (b.z - z0) < 0.0:
					var q := a.lerp(b, (z0 - a.z) / (b.z - a.z))
					ps.append(Vector2(q.x, q.y))
	if ps.size() < 12:
		return []
	var lo := ps[0]
	var hi := ps[0]
	for q in ps:
		lo = lo.min(q)
		hi = hi.max(q)
	var m := (lo + hi) * 0.5
	var r := PackedFloat32Array()
	for q in ps:
		r.append(q.distance_to(m))
	r.sort()
	return [Vector3(m.x, m.y, zc), r[int(r.size() * 0.75)]]


## HIZ: aletin bütün üçgenleri (w'nin ata uzayında). El sapta kaydıkça aynı alet 2 cm'de bir yeniden ölçülüyor, her
## seferinde bütün üçgenleri baştan çevriliyordu. Bir kez toplanır, aletin üstünde durur (onunla silinir); parçası ya da
## duruşu değişirse yeniden toplanır.
static func _kabza_ucgen(w: Node3D) -> PackedVector3Array:
	var aglar: Array[Mesh] = []
	var imza: Array = []
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.transform
		var pp: Node = mi.get_parent()
		while pp != w and pp is Node3D:
			xf = (pp as Node3D).transform * xf
			pp = pp.get_parent()
		aglar.append(mi.mesh)
		imza.append(mi.mesh.get_instance_id())
		imza.append(w.transform * xf)
	if w.has_meta(&"kabza_ucgen"):
		var o: Array = w.get_meta(&"kabza_ucgen")
		if o[0] == imza:
			return o[1]
	var tum := PackedVector3Array()
	for k in aglar.size():
		tum.append_array((imza[k * 2 + 1] as Transform3D) * aglar[k].get_faces())
	w.set_meta(&"kabza_ucgen", [imza, tum])
	return tum


## HIZ 44: model_tak'ın GLB'si önden (GDeri.on_yukle)
static func model_yukle(anahtar: String) -> void:
	var g := str((MODEL.get(anahtar, {}) as Dictionary).get("glb", ""))
	if g != "" and not _ps.has(g) and ResourceLoader.exists(g):
		var y := Bekle.yukle(g) as PackedScene
		if y != null:
			_ps[g] = y


## Tablodaki eşyaya modeli takar; yordamsal ağları gizler. Dönüş: takılan model ya da null.
static func model_tak(node: Node3D, anahtar: String) -> Node3D:
	if node.has_meta("gderi_silah"):
		return null
	var t: Dictionary
	if anahtar == "arac":
		var tk := str(node.get_meta("tool_kind", ""))
		var ar: Array = arac_model(tk)
		if str(ar[0]) == "":
			return null
		anahtar = "arac_" + tk
		t = {"glb": "res://assets/models/g/esya/%s.glb" % ar[0], "arac": true, "tutus": ar[1], "len": float(node.get_meta("len", 0.4))}
		if ar.size() > 2 and ar[2] is String:
			t["cevir"] = ar[2]
		elif ar.size() > 2:
			t["uc"] = ar[2]          # 0.99.140: modelin uç (iş) yönü; verilmezse baş en geniş uçtan seçilir
		MODEL_ARAC[anahtar] = t
	elif MODEL.has(anahtar) and (K38 or not MODEL[anahtar].get("k38", false)):
		t = (MODEL[anahtar] as Dictionary).duplicate()
	else:
		return null
	var ps: PackedScene = _ps.get(t["glb"])
	if ps == null:
		if not ResourceLoader.exists(t["glb"]):
			return null
		ps = Bekle.yukle(t["glb"]) as PackedScene
		if ps == null:      # yüklenemedi: yordamsal eşya görünür kalır
			return null
		_ps[t["glb"]] = ps
	var gizlenen: Array = []
	for c in node.find_children("*", "MeshInstance3D", true, false):
		# Alev ve halesi eşyanın yordamsal parçası değil: meşale modeli takılınca alev de gizleniyor, taşıyan sönük sopa tutuyordu
		if (c as MeshInstance3D).visible and not ((c as MeshInstance3D).mesh in [Flame.flame_mesh(), Flame.glow_mesh()]):
			(c as MeshInstance3D).visible = false
			gizlenen.append(c)
	var w := ps.instantiate() as Node3D
	w.name = "GDeriSilah"
	node.add_child(w)
	var k := _kalibre(anahtar, w, t)
	if t.get("arac", false):
		# Ana eksen → +Z (elden işe), ağzın yanı → -Y; tutuş noktası köke; tutuştan uca "len"
		var e: Vector3 = k["eksen"]
		var yan: Vector3 = k["yan"]
		var src := Basis(yan.cross(e) * -1.0, -yan, e)
		var bas := src.inverse()
		var boy: float = k["boy"]
		var g: float = t["tutus"]
		bas = bas.scaled(Vector3.ONE * (float(t["len"]) / maxf(boy * (1.0 - g), 0.01)))
		var tp: Vector3 = (k["dip"] as Vector3) + e * boy * g
		w.transform = Transform3D(bas, -(bas * tp))
	elif t.get("kalkan", false):
		# Yüz normali yerel +Z (Rig.arm_shield), yukarı +Y; çap oyun boyu
		var on: Vector3 = t["on"]
		var bas := Basis(on.cross(Vector3.UP) * -1.0, Vector3.UP, on)
		var s: float = float(t["cap"]) / float(k["boy"])
		w.transform = Transform3D(bas.inverse().scaled(Vector3.ONE * s), Vector3.ZERO)
		# Ortadaki ön yüz yordamsal kalkanın ön yüzünün önüne (yerel z +0,055; kavisli kalkanda parmak uçları tahtadan taşmasın): tutamak (TABLO) arka yüzün gerisinde
		w.position = -(w.transform.basis * (k["on_nokta"] as Vector3)) + Vector3(0, 0, 0.055 + float(t.get("ileri", 0.0)))
	else:
		var e: Vector3 = k["eksen"]
		var yan: Vector3 = k["yan"]
		var src := Basis(e.cross(yan), e, yan)          # model: x, ana eksen → +Y, yan → +Z (sağ el sistemi: ayna yok)
		var s: float = float(t["boy"]) / float(k["boy"])
		var bas := src.inverse().scaled(Vector3.ONE * s)
		var dip: Vector3 = (k["merkez"] as Vector3) if t.get("merkez", false) else (k["dip"] as Vector3)
		var hedef := Vector3.ZERO if t.get("merkez", false) else Vector3(0, float(t["dip"]), 0)
		w.transform = Transform3D(bas, hedef - bas * dip)
	_renk_ornek(w)
	if t.get("kiris", false):
		_kiris(w, k)
	node.set_meta("gderi_silah", [w, gizlenen])
	return w


## Yay modelinde kiriş yok (Tripo); yordamsal kiriş model takılınca gizleniyor, okçular kirişsiz yay tutuyordu. Kiriş iki
## kol ucunun (ana eksen boyunca en uç köşeler) arasına gerilir: kollar okçuya doğru kıvrık olduğundan okçu yanında kalır.
## Kara dış çizgi eklenmez (3 mm'lik kirişte kalın kara çizgi olurdu).
static func _kiris(w: Node3D, k: Dictionary) -> void:
	var e: Vector3 = k["eksen"]
	var ust := Vector3.ZERO
	var alt := Vector3.ZERO
	var u_ust := -INF
	var u_alt := INF
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := mi.transform
		var pp: Node = mi.get_parent()
		while pp != w and pp is Node3D:
			xf = (pp as Node3D).transform * xf
			pp = pp.get_parent()
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var q := xf * v
				var u := q.dot(e)
				if u > u_ust:
					u_ust = u
					ust = q
				if u < u_alt:
					u_alt = u
					alt = q
	if u_ust - u_alt < 0.01:
		return
	var a := ust.lerp(alt, 0.02)
	var b := alt.lerp(ust, 0.02)
	var s := maxf(w.transform.basis.get_scale().x, 0.001)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0028 / s
	cm.bottom_radius = 0.0028 / s
	cm.height = a.distance_to(b)
	cm.radial_segments = 5
	cm.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("e8e0cc")
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.roughness = 0.9
	cm.material = mat
	var ki := MeshInstance3D.new()
	ki.name = "Kiris"
	ki.mesh = cm
	ki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ki.set_meta("birlik_yok", true)
	var yv := (a - b).normalized()
	var tmp := Vector3.UP if absf(yv.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var xv := tmp.cross(yv).normalized()
	ki.transform = Transform3D(Basis(xv, yv, xv.cross(yv)), (a + b) * 0.5)
	ki.set_meta("uclar", [a, b])
	w.add_child(ki)


## 0.99.141 (Fable: okçunun çekiş eli kirişte değil, kiriş hiç gerilmiyor): nişanda kiriş iki kol ucundan çekiş noktasına
## (dünya) V çizer; nokta null ise düz kiriş geri gelir. İki yarım aynı malzemeyle, yükseklik 1'lik silindirin boyu ölçekle.
static func kiris_cek(w: Node3D, nokta = null) -> void:
	var ki := w.get_node_or_null("Kiris") as MeshInstance3D
	if ki == null or not ki.has_meta("uclar"):
		return
	var ya := w.get_node_or_null("KirisA") as MeshInstance3D
	var yb := w.get_node_or_null("KirisB") as MeshInstance3D
	var ok := w.get_node_or_null("NisanOk") as MeshInstance3D
	if nokta == null:
		ki.visible = true
		if ya != null:
			ya.visible = false
			yb.visible = false
		if ok != null:
			ok.visible = false
		return
	if ya == null:
		var cm0 := ki.mesh as CylinderMesh
		var cm := CylinderMesh.new()
		cm.top_radius = cm0.top_radius
		cm.bottom_radius = cm0.bottom_radius
		cm.height = 1.0
		cm.radial_segments = 5
		cm.rings = 1
		cm.material = cm0.material
		for ad in ["KirisA", "KirisB"]:
			var y := MeshInstance3D.new()
			y.name = ad
			y.mesh = cm
			y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			y.set_meta("birlik_yok", true)
			w.add_child(y)
		ya = w.get_node("KirisA") as MeshInstance3D
		yb = w.get_node("KirisB") as MeshInstance3D
	var uc: Array = ki.get_meta("uclar")
	var c := w.global_transform.affine_inverse() * (nokta as Vector3)
	ki.visible = false
	for i in 2:
		var y := ya if i == 0 else yb
		var a: Vector3 = uc[i]
		var d := c - a
		var boy := maxf(d.length(), 0.001)
		var yv := d / boy
		var tmp := Vector3.UP if absf(yv.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var xv := tmp.cross(yv).normalized()
		y.transform = Transform3D(Basis(xv, yv * boy, xv.cross(yv)), a + d * 0.5)
		y.visible = true
	# Yaya takılı ok: gezi kirişin çekildiği noktada, ok kabzayı tutan yumruğun üstünden ileri bakar. Nişanda ok yoktu: okçu
	# boş yayı geriyordu (0.99.141 okçu yakın karesi)
	if ok == null:
		ok = MeshInstance3D.new()
		ok.name = "NisanOk"
		ok.mesh = Assault.arrow_mesh()
		# Kontursuz (0.99.141'de eşya konturları kalktı; kara çizgili ok yayın yanında yordamsal kalıyordu)
		ok.material_override = CharKit.vc_mat(false)
		ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ok.set_meta("birlik_yok", true)
		w.add_child(ok)
	var orta_w := w.global_transform * (((uc[0] as Vector3) + (uc[1] as Vector3)) * 0.5)
	var gez_w: Vector3 = nokta
	# Ok yumruğun üstünde yatar (kabza düğümü avuçta; 4 cm yukarısı): kiriş uçlarının ortasına bakınca yumruğun altından geçiyordu
	var kabza := (w.get_parent() as Node3D).global_position + Vector3.UP * 0.04 if w.get_parent() is Node3D else orta_w
	var yon := kabza - gez_w
	var cekis := yon.length()
	if cekis < 0.05:
		ok.visible = false
		return
	yon = yon.normalized()
	var ust := Vector3.UP if absf(yon.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var xo := ust.cross(yon).normalized()
	# Ok çekiş boyunda: gezi kirişte, temren kabzanın 16 cm önünde (ağ 0,93 m: kuyruk -0,425, temren ucu +0,505). Tam boy ok
	# çocuk okçuda yayın yarım metre önüne taşıyordu
	var s := clampf((cekis + 0.16) / 0.93, 0.45, 1.0)
	ok.global_transform = Transform3D(Basis(xo, yon.cross(xo), yon).scaled(Vector3(s, s, s)), gez_w + yon * 0.425 * s)
	ok.visible = true


## Model eşyayı söker, yordamsal ağları geri açar (model geri alınınca)
static func model_sok(node: Node3D) -> void:
	if not is_instance_valid(node) or not node.has_meta("gderi_silah"):
		return
	var m: Array = node.get_meta("gderi_silah")
	if is_instance_valid(m[0]):
		(m[0] as Node).queue_free()
	for c in m[1]:
		if is_instance_valid(c):
			(c as MeshInstance3D).visible = true
	node.remove_meta("gderi_silah")


## Doku rengi köşe rengine (pişmiş kalabalık; KARAR 3b) ve karakter malzemesi (toon, kenar ışığı, dış çizgi; tek görsel dil)
static var _renkli: Dictionary = {}
static var _malz: Dictionary = {}

static func _renk_ornek(w: Node3D) -> void:
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var key := str(mi.mesh.get_instance_id())
		var yeni: Mesh = _renkli.get(key)
		if yeni == null:
			yeni = ArrayMesh.new()
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var mat := mi.mesh.surface_get_material(si) as BaseMaterial3D
				var img: Image = null
				if mat and mat.albedo_texture:
					img = mat.albedo_texture.get_image()
					if img and img.is_compressed():
						img.decompress()
				var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var cols := PackedColorArray()
				cols.resize(v.size())
				var tint := mat.albedo_color if mat else Color.WHITE
				for i in v.size():
					var col := tint
					if img and uv.size() > i:
						var px := Vector2i(clampi(int(fposmod(uv[i].x, 1.0) * img.get_width()), 0, img.get_width() - 1),
							clampi(int(fposmod(uv[i].y, 1.0) * img.get_height()), 0, img.get_height() - 1))
						col = img.get_pixelv(px) * tint
					cols[i] = Color(col.r, col.g, col.b, 1.0)
				arr[Mesh.ARRAY_COLOR] = cols
				(yeni as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				(yeni as ArrayMesh).surface_set_material(si, _malzeme(mat))
			_renkli[key] = yeni
		mi.mesh = yeni
		mi.set_meta("birlik_yok", true)


static func _malzeme(src: BaseMaterial3D) -> Material:
	var k := str(src.get_instance_id()) if src else "-"
	if _malz.has(k):
		return _malz[k]
	var mm: StandardMaterial3D = src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
	mm.vertex_color_use_as_albedo = false
	mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mm.roughness = 0.85
	mm.metallic = 0.0
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.rim_enabled = true
	mm.rim = 0.2
	mm.rim_tint = 0.5
	# 0.99.141 (Fable: kalkan ve tunikte kara kontur dikenleri, üçgen kıymıklar): eşya modelinde kontur yok. Düz büyütmeli
	# kontur Tripo ağlarının dikiş yerlerinde (kırık normaller) kenardan fırlayan kara dikenler bırakıyordu. Mızrak ve
	# değnek gibi (sahibi: "mızrak sapları kara çizgili"): eşyalar dokusuyla okunur
	mm.next_pass = null
	_malz[k] = mm
	return mm


## HIZ 44: kart_poz'un aramasının hızlı yolu (sonuç bit bit aynı). Okunan ya da gösterilen yaprak elden ele geçerken
## ölçeği her karede değişiyor, kalınlığı 0,1 mm'lik anahtar basamağını aşınca kart tutuşu baştan aranıyordu: Fatih mektubu
## alırken 10-12 kare arka arkaya ~300 ms (bölüm 12). Burada:
##  - yaprağın kalınlığına bağlı olmayan her şey (parmak zincirleri, parmak takımlarının normalleri, yüzük ile serçenin
##    pozu, başparmakların bu normallere izdüşümü) el başına bir kez kurulur (_kh_tablo),
##  - önce bir önceki kazananın bugünkü puanı ölçülür; ondan kötü olduğu ucun yüksekliğinden belli olan başparmaklar
##    hiç denenmez (yükseklikte sıralı dizi, ikili arama),
##  - kalanlar eski sırayla, eski ifadelerle puanlanır: ilk en küçük puanlı aday aynıdır.
## GDERI_HIZ0=1: eski arama.
## Aynı sırada elin derisi (GDeri._el_derisi) ile yaprağın kenarına yakın köşeleri (_kart_deri) ve yerleşim araması
## (_oku_kart_ara) da her basamakta baştan yapılıyordu: el_derisi / kart_deri / oku_ara (aşağıda), aynı kural: sonuç aynı bit.
static var _kh_acik := not OS.has_environment("GDERI_HIZ0")
static var _kh_zin := {}          # el kimliği -> [başparmak zincirleri, yüzük-serçe kıvrım zincirleri]
static var _kh_tablo := {}        # [kimlik, olc, oku, bukum, kip] -> takımlar
const KH_TABLO_COK := 400

## Döner: kart_poz'un "en" dizisi (kazanan aday; bulunamazsa boş). bas: parmak -> [ilk eklem, eklem sayısı]
static func kh_ara(bilgi: Dictionary, bas: Dictionary, olc: float, kal: float, oku: bool, bukum: float, kip: String) -> Array:
	var anahtar := [bilgi["id"], olc, oku, bukum, kip]
	var t: Dictionary = _kh_tablo.get(anahtar, {})
	if t.is_empty():
		if _kh_tablo.size() > KH_TABLO_COK:
			_kh_tablo.clear()
		t = _kh_kur(bilgi, bas, olc, oku, bukum, kip)
		_kh_tablo[anahtar] = t
	var son: Array = t["son"]
	var en: Array = []
	if not son.is_empty():
		var o := _kh_tara(t, olc, kal, oku, bukum, INF, int(son[0]), int(son[1]))
		if not o.is_empty():
			en = _kh_tara(t, olc, kal, oku, bukum, float(o[12]) * (1.0 + 1e-9) + 1e-9, -1, -1)
	# İlk arama (ya da önceki kazanan artık kurulamıyor): sınır büyütülerek; sınırın altında aday varsa en iyisi odur
	var sinir := 4.0
	while en.is_empty():
		en = _kh_tara(t, olc, kal, oku, bukum, sinir, -1, -1)
		if sinir == INF:
			break
		sinir = sinir * 4.0 if sinir < 200.0 else INF
	if not en.is_empty():
		t["son"] = [en[13], en[14]]
	return en


static func _kh_kur(bilgi: Dictionary, bas: Dictionary, olc: float, oku: bool, bukum: float, kip: String) -> Dictionary:
	var goster := kip == "goster" and not oku
	var io := 1.0 / maxf(olc, 0.0001)
	var py: float = kart_parmak_yari(bilgi, olc) * io
	var f0: Vector3 = bilgi["f0"]
	var n0: Vector3 = bilgi["n0"]
	var tk: int = bas["Thumb"][0]
	var tn: int = bas["Thumb"][1]
	var ik: int = bas["Index"][0]
	var inn: int = bas["Index"][1]
	var ok: int = bas["Middle"][0]
	var onn: int = bas["Middle"][1]
	if not _kh_zin.has(bilgi["id"]):
		var zin: Array = []
		for ti in range(-10, 17):
			var ta: Array = GUC_BAS.map(func(a: float) -> float: return a * ti / 10.0)
			for ka in range(-30, 121, 5):
				zin.append([ti, float(ka), _parmak_zincir(bilgi, tk, tn, ta, float(ka))])
		var zk: Array = []
		for kv: float in KART_KIVIR:
			var zl: Array = []
			for pn: String in ["Ring", "Pinky"]:
				if bas.has(pn):
					var A: Array = (KART_YUZUK if pn == "Ring" else KART_SERCE).map(func(a: float) -> float: return a * kv)
					zl.append(_parmak_zincir(bilgi, int(bas[pn][0]), int(bas[pn][1]), A, 0.0))
			zk.append([kv, zl])
		_kh_zin[bilgi["id"]] = [zin, zk]
	var zin2: Array = _kh_zin[bilgi["id"]][0]
	var uclar := PackedVector3Array()
	for c: Array in zin2:
		uclar.append((c[2] as PackedVector3Array)[tn])
	var egimler: Array = KART_EGIMLER
	if oku:
		egimler = KART_OKU_EGIM.map(func(e: float) -> float: return e - bukum)
	var cs := PackedFloat32Array()
	var sn := PackedFloat32Array()
	for fi in range(0, 360, 10):
		cs.append(cos(deg_to_rad(fi)))
		sn.append(sin(deg_to_rad(fi)))
	var aci_h: float = GOSTER_ACI if goster else KART_ACI
	var tak: Array = []
	for pt: Array in (KART_OKU_PARMAK if oku else (GOSTER_PARMAK if goster else KART_PARMAK)):
		for E: float in egimler:
			var n := (n0 * cos(deg_to_rad(E)) + f0 * sin(deg_to_rad(E))).normalized()
			var ia: Array = (pt[0] as Array).duplicate()
			var oa: Array = (pt[1] as Array).duplicate()
			if oku:
				for j in 3:
					ia[j] = float(ia[j]) + bukum * float(KART_OKU_BUKUM_PAY[j])
					oa[j] = float(oa[j]) + bukum * float(KART_OKU_BUKUM_PAY[j])
			var hI: float = _parmak_zincir(bilgi, ik, inn, ia, 0.0)[inn].dot(n)
			var hM: float = _parmak_zincir(bilgi, ok, onn, oa, 0.0)[onn].dot(n)
			var geri: Array = ia if hI < hM else oa
			var gk := ik if hI < hM else ok
			var gn := inn if hI < hM else onn
			for _x in 31:
				if _parmak_zincir(bilgi, gk, gn, geri, 0.0)[gn].dot(n) >= maxf(hI, hM) - 0.0003 * io:
					break
				geri[0] = float(geri[0]) + 1.0
			var I: PackedVector3Array = _parmak_zincir(bilgi, ik, inn, ia, 0.0)
			var Mi: PackedVector3Array = _parmak_zincir(bilgi, ok, onn, oa, 0.0)
			var hb := -INF
			for j in range(1, I.size()):
				hb = maxf(hb, I[j].dot(n))
			for j in range(1, Mi.size()):
				hb = maxf(hb, Mi[j].dot(n))
			var rp: Array = _oku_yuzuk_serce(bilgi, bas, oa, n, hb, io) if oku else []
			for r: Array in rp:
				var Z: PackedVector3Array = r[2]
				for j in range(1, Z.size()):
					hb = maxf(hb, Z[j].dot(n))
			hb += py
			var e1 := (f0 - n * f0.dot(n)).normalized()
			var e2 := n.cross(e1)
			# Düzlemdeki yönler (10° adım) ve parmak yönü cezaları: başparmaktan ve kalınlıktan bağımsız
			var ml := PackedVector3Array()
			var ca := PackedFloat64Array()
			var cb := PackedFloat64Array()
			for i in cs.size():
				var mm := e1 * cs[i] + e2 * sn[i]
				var th := rad_to_deg(atan2(e1.dot(mm), e1.dot(mm.cross(n))))
				ml.append(mm)
				ca.append(absf(th - aci_h) * 0.1)
				cb.append(maxf(0.0, aci_h - th) * KART_ACI_CEZA)
			# Başparmakların uç yüksekliği (n boyunca), sıralı: x yükseklik, y zincirin sırası
			var h3 := Transform3D(Basis(n, n, n).transposed(), Vector3.ZERO) * uclar
			var uy := PackedVector2Array()
			uy.resize(h3.size())
			for i in h3.size():
				uy[i] = Vector2(h3[i].x, i)
			uy.sort()
			tak.append({"n": n, "ia": ia, "oa": oa, "I": I, "Mi": Mi, "rp": rp, "hb": hb, "E": E, "pt2": float(pt[2]),
				"yastik": I[inn - 1].lerp(I[inn], 0.6), "ml": ml, "ca": ca, "cb": cb, "uy": uy})
	return {"tak": tak, "zin": zin2, "zk": _kh_zin[bilgi["id"]][1], "py": py, "tn": tn, "son": []}


## Adayları eski sırayla puanlar; puanı sinir'dan küçük en iyi aday. tak_no/z_no >= 0: yalnız o takım ve o başparmak
static func _kh_tara(t: Dictionary, olc: float, kal: float, oku: bool, bukum: float, sinir: float,
		tak_no: int, z_no: int) -> Array:
	var io := 1.0 / maxf(olc, 0.0001)
	var py: float = t["py"]
	var kl := kal * io
	var tn: int = t["tn"]
	var zin: Array = t["zin"]
	var zk: Array = t["zk"]
	var yan: float = (KART_YAN + KART_PAY) * io
	var derin: float = (KART_DERIN + KART_PAY) * io
	var uc_k: float = KART_OKU_UC_CEZA if oku else 2.0
	var en: Array = []
	var en_p := sinir
	var tak: Array = t["tak"]
	for tj in tak.size():
		if tak_no >= 0 and tj != tak_no:
			continue
		var T_: Dictionary = tak[tj]
		var n: Vector3 = T_["n"]
		var I: PackedVector3Array = T_["I"]
		var Mi: PackedVector3Array = T_["Mi"]
		var hb: float = T_["hb"]
		var E: float = T_["E"]
		var pt2: float = T_["pt2"]
		var yastik: Vector3 = T_["yastik"]
		var hm := hb + kl * 0.5
		var hT := hb + kl + py
		var arka: float = hm - kl * 0.5 - py + 0.001 * io
		var ml: PackedVector3Array = T_["ml"]
		var ca: PackedFloat64Array = T_["ca"]
		var cb: PackedFloat64Array = T_["cb"]
		# Ucu yaprağın ön yüzünden, tek başına sınırı aşacak kadar uzak olan başparmaklar denenmez
		var sec := PackedInt32Array()
		if z_no >= 0:
			sec.append(z_no)
		else:
			var uy: PackedVector2Array = T_["uy"]
			var i0 := 0
			var i1 := uy.size()
			if en_p < INF:
				var ac := en_p / (uc_k * olc * 1000.0) * 1.0001 + 1e-6
				i0 = uy.bsearch(Vector2(hT - ac, -1.0))
				i1 = uy.bsearch(Vector2(hT + ac, 1e9))
			for i in range(i0, i1):
				sec.append(int(uy[i].y))
			sec.sort()
		for zi in sec:
			var c: Array = zin[zi]
			var T: PackedVector3Array = c[2]
			# Kesişimden önce puanın alt sınırı (kalan terimler eksi olamaz)
			var uc := absf(T[tn].dot(n) - hT) * olc * 1000.0
			var duz := (T[tn - 1].dot(n) - hT) * olc * 1000.0
			var karsi_cm := 0.0
			var cez: float
			if oku:
				var dy := T[tn] - yastik
				karsi_cm = (dy - n * dy.dot(n)).length() * olc * 100.0
				cez = (uc * KART_OKU_UC_CEZA + maxf(0.0, -2.0 - duz) * 2.0 + maxf(0.0, duz - 12.0) + 0.02 * absf(float(c[1]))
					+ KART_OKU_BUKUM_CEZA * absf(float(c[0]) - KART_OKU_BUKUM) + KART_EGIM_CEZA * absf(E + bukum)
					+ pt2 + KART_OKU_KARSI_CEZA * maxf(0.0, karsi_cm - KART_OKU_KARSI * 100.0))
			else:
				cez = (uc * 2.0 + maxf(0.0, -2.0 - duz) * 2.0 + maxf(0.0, duz - 12.0) + 0.02 * absf(float(c[1]))
					+ 0.05 * absf(float(c[0])) + KART_EGIM_CEZA * (float(KART_EGIMLER[0]) - E) + pt2)
			if cez >= en_p:
				continue
			var X := Vector3.INF
			for j in tn:
				var h0 := T[j].dot(n) - hm
				var h1 := T[j + 1].dot(n) - hm
				if h0 * h1 < 0.0:
					X = T[j] + (T[j + 1] - T[j]) * (h0 / (h0 - h1))
			if X == Vector3.INF:
				continue
			for i in ml.size():
				if (cez + ca[i] + cb[i]) * 0.999999 > en_p:
					continue
				var mm := ml[i]
				var marj := minf((T[tn] - X).dot(mm) - yan, minf((I[I.size() - 1] - X).dot(mm) - derin,
					(Mi[Mi.size() - 1] - X).dot(mm) - derin)) * olc * 100.0
				var pp: float = cez + maxf(0.0, -marj) * 20.0 + ca[i] + cb[i]
				if pp >= en_p:
					continue
				var m_k: float = T[tn].dot(mm) - KART_YAN * io
				var dl: float = _kenar_delme(T, tn, n, mm, hm, m_k, kl * 0.5 + py) * olc * 1000.0
				pp += maxf(0.0, dl - KART_KENAR_PAY) * KART_KENAR
				if pp >= en_p:
					continue
				var kk := 0.0
				if not oku:
					for z: Array in zk:
						if _kivrik_uygun(z[1], n, mm, m_k - py, arka):
							kk = z[0]
							break
					pp += KART_KIVIR_CEZA * (1.0 if kk <= 0.0 else (0.5 if kk < 1.0 else 0.0))
				if pp < en_p:
					en_p = pp
					en = [c[0], c[1], mm, T, n, hm, (T_["ia"] as Array).duplicate(), (T_["oa"] as Array).duplicate(),
						I[I.size() - 1], kk, T_["rp"], karsi_cm, pp, tj, zi]
	return en


# ---------------------------------------------------------------- elin derisi

static var _kh_deri_ag := {}      # [kimlik, ağ, kılıf, yüzey] -> elin köşeleri (bir kez taranır)
static var _kh_yakin := {}        # [kimlik, tur] -> son poz ve o pozda yaprağa yakın köşeler

## Ağın elde kalan köşeleri ve ağırlıkları (poz bağımsız): {"n", "bas": köşe başına ilk ağırlık, "kb": bağ, "w", "V": köşeler,
## "tur", "tri"}. bel: bağ -> el kemiği türü (_el_derisi'ndeki)
static func _kh_ag_tara(mi: MeshInstance3D, yuzey: int, bel: PackedByteArray) -> Dictionary:
	var ar := mi.mesh.surface_get_arrays(yuzey)
	var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var B = ar[Mesh.ARRAY_BONES]
	var W = ar[Mesh.ARRAY_WEIGHTS]
	var c := {"V": PackedVector3Array()}
	if V.is_empty() or B == null or W == null:
		return c
	var kem: PackedInt32Array = B
	var ag: PackedFloat32Array = W
	var bpv: int = kem.size() / V.size()
	var es := {}
	var bas := PackedInt32Array()
	var kb := PackedInt32Array()
	var ws := PackedFloat32Array()
	var tur := PackedByteArray()
	var tri := PackedInt32Array()
	var V2 := PackedVector3Array()
	var bag := {}
	for i in V.size():
		var ew := 0.0
		var bw := 0.0
		var bt := 0
		for j in bpv:
			var bj := kem[i * bpv + j]
			if bj < bel.size() and bel[bj] > 0:
				var w0 := ag[i * bpv + j]
				ew += w0
				if w0 > bw:
					bw = w0
					bt = bel[bj]
		if ew < 0.05:
			continue
		es[i] = V2.size()
		V2.append(V[i])
		bas.append(kb.size())
		for j in bpv:
			var w0 := ag[i * bpv + j]
			if w0 > 0.0:
				kb.append(kem[i * bpv + j])
				ws.append(w0)
				bag[kem[i * bpv + j]] = true
		tur.append(1 if bt == 2 else (2 if bt == 3 else 0))
	bas.append(kb.size())
	var ix = ar[Mesh.ARRAY_INDEX]
	var it: PackedInt32Array = ix if ix != null else PackedInt32Array(range(V.size()))
	for t in range(0, it.size() - 2, 3):
		if es.has(it[t]) and es.has(it[t + 1]) and es.has(it[t + 2]):
			tri.append(es[it[t]])
			tri.append(es[it[t + 1]])
			tri.append(es[it[t + 2]])
	return {"V": V2, "bas": bas, "kb": kb, "w": ws, "tur": tur, "tri": tri, "bag": bag.keys()}


## GDeri._el_derisi'nin aynısı; ağ bir kez taranır, her çağrıda yalnız elin köşeleri kılıflanır. sec doluysa (birleşik köşe
## sırası) yalnız o köşeler (öbürleri INF): _kart_deri'nin yakın kümesi
static func kh_el_derisi(g: Node, b: Dictionary, sec := PackedInt32Array()) -> Dictionary:
	var skel: Skeleton3D = g.skel
	var vx := PackedVector3Array()
	var tur := PackedByteArray()
	var tri := PackedInt32Array()
	var y := str(b.get("id", "")).get_slice("|", 1)
	var hi: int = b.get("hand_i", -1)
	if hi < 0 or y == "":
		return {"v": vx, "t": tur, "u": tri}
	var el := {hi: 1}
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		if bn.begins_with(y) and (bn.contains("Thumb") or bn.contains("Index") or bn.contains("Middle") or bn.contains("Ring") \
				or bn.contains("Pinky") or bn.contains("Avuc")):
			el[i] = 2 if bn.contains("Thumb") else (3 if bn.contains("Index") else 1)
	var hbn := skel.get_bone_name(hi)
	el[hi] = 2 if hbn.contains("Thumb") else (3 if hbn.contains("Index") else 1)
	var donus: Transform3D = (b["hg"] as Transform3D) * skel.get_bone_global_pose(hi).affine_inverse()
	var dinlen: Transform3D = (b["hg"] as Transform3D) * skel.get_bone_global_rest(hi).affine_inverse()
	var sk := 0
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh or not mi.visible:
			continue
		var kem := PackedInt32Array()
		var bel := PackedByteArray()
		for j in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(j)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(j))
			kem.append(bi)
			bel.append(el.get(bi, 0))
		if bel.count(0) == bel.size():
			continue
		for s in mi.mesh.get_surface_count():
			var ak := [b["id"], mi.mesh.get_instance_id(), mi.skin.get_instance_id(), s]
			if not _kh_deri_ag.has(ak):
				_kh_deri_ag[ak] = _kh_ag_tara(mi, s, bel)
			var c: Dictionary = _kh_deri_ag[ak]
			var V: PackedVector3Array = c["V"]
			if V.is_empty():
				continue
			var bas: PackedInt32Array = c["bas"]
			var kb: PackedInt32Array = c["kb"]
			var ws: PackedFloat32Array = c["w"]
			var yer: Array = []           # bağ -> köşelerin o kemikle yeri (yalnız kullanılan bağlar)
			yer.resize(kem.size())
			for j: int in c["bag"]:
				var bi := kem[j] if j < kem.size() else -1
				var x := Transform3D()
				if bi >= 0:
					x = (donus * skel.get_bone_global_pose(bi) if el.has(bi) else dinlen * skel.get_bone_global_rest(bi)) * mi.skin.get_bind_pose(j)
				yer[j] = x * V
			var taban := vx.size()
			if sec.is_empty():
				vx.resize(taban + V.size())
				for i in V.size():
					var p := Vector3.ZERO
					for k in range(bas[i], bas[i + 1]):
						p += (yer[kb[k]] as PackedVector3Array)[i] * ws[k]
					vx[taban + i] = p
			else:
				vx.resize(taban + V.size())
				while sk < sec.size() and sec[sk] < taban + V.size():
					var i := sec[sk] - taban
					var p := Vector3.ZERO
					for k in range(bas[i], bas[i + 1]):
						p += (yer[kb[k]] as PackedVector3Array)[i] * ws[k]
					vx[taban + i] = p
					sk += 1
			tur.append_array(c["tur"])
			if taban == 0:
				tri = c["tri"]
			else:
				for t: int in c["tri"]:
					tri.append(taban + t)
	return {"v": vx, "t": tur, "u": tri}


## GDeri._kart_deri'nin hesabı (önbelleksiz kısmı). Aynı parmak pozunda (yaprağın kalınlığı 0,1 mm değişti) yalnız bir önceki
## seferde düzleme yakın çıkan köşeler (payı KH_YAKIN_PAY) kılıflanır: uzak köşe bu kadar yaklaşamaz
const KH_YAKIN_PAY := 0.003
static func kh_kart_deri(g: Node, b: Dictionary, kp: Dictionary, olc: float, tur: String, kayma: float, orta_pay: float, uzak_m: float) -> Array:
	var io := 1.0 / maxf(olc, 0.0001)
	var kn: Vector3 = kp["n"]
	var P: Vector3 = kp["nokta"]
	var sinir := (kayma + orta_pay) * io
	var uzak := uzak_m * io
	var pay := KH_YAKIN_PAY * io
	var ya := [b["id"], tur.get_slice("|", 0), g.skel.get_instance_id()]
	var y: Dictionary = _kh_yakin.get(ya, {})
	var ayni: bool = not y.is_empty() and is_equal_approx(float(y["olc"]), olc) and y["acilar"] == kp["acilar"] and y["karsi"] == kp["karsi"] \
			and y["yan"] == kp["yan"] and (y["n"] as Vector3).distance_to(kn) < 0.0001 and (y["P"] as Vector3).distance_to(P) < pay * 0.5
	var ki: PackedInt32Array
	var ti: PackedInt32Array
	var deri := kh_el_derisi(g, b, y["hep"] if ayni else PackedInt32Array())
	var dv: PackedVector3Array = deri["v"]
	var dt: PackedByteArray = deri["t"]
	var tri: PackedInt32Array = deri["u"]
	var hz := PackedFloat32Array()
	hz.resize(dv.size())
	if ayni and int(y["say"]) == dv.size():
		ki = y["ki"]
		ti = y["ti"]
		for i: int in y["hep"]:
			hz[i] = (dv[i] - P).dot(kn)
	else:
		var hep := {}
		for i in dv.size():
			var z := (dv[i] - P).dot(kn)
			hz[i] = z
			var bas := dt[i] == 1
			if absf(z) > uzak + pay or (bas and z > sinir + pay) or (not bas and z < -sinir - pay):
				continue
			ki.append(i)
			hep[i] = true
		for t in range(0, tri.size(), 3):
			var z0 := hz[tri[t]]
			var z1 := hz[tri[t + 1]]
			var z2 := hz[tri[t + 2]]
			var mn := minf(z0, minf(z1, z2))
			var mx := maxf(z0, maxf(z1, z2))
			if maxf(-mn, mx) > uzak + pay or mn > sinir + pay or mx < -sinir - pay:
				continue
			ti.append(t)
			hep[tri[t]] = true
			hep[tri[t + 1]] = true
			hep[tri[t + 2]] = true
		var hl := PackedInt32Array(hep.keys())
		hl.sort()
		_kh_yakin[ya] = {"olc": olc, "acilar": kp["acilar"], "karsi": kp["karsi"], "yan": kp["yan"], "n": kn, "P": P, "ki": ki, "ti": ti,
			"hep": hl, "say": dv.size()}
	var r := PackedVector3Array()
	var zs := PackedFloat32Array()
	var bs := PackedByteArray()
	for i in ki:
		var q := dv[i] - P
		var z := q.dot(kn)
		var bas := dt[i] == 1
		if absf(z) > uzak or (bas and z > sinir) or (not bas and z < -sinir):
			continue
		r.append(q)
		zs.append(z)
		bs.append(1 if bas else 0)
	var tr := PackedVector3Array()
	var tz := PackedFloat32Array()
	var tmn := PackedFloat32Array()
	var tmx := PackedFloat32Array()
	for t in ti:
		var a0 := tri[t]
		var a1 := tri[t + 1]
		var a2 := tri[t + 2]
		var z0 := hz[a0]
		var z1 := hz[a1]
		var z2 := hz[a2]
		var mn := minf(z0, minf(z1, z2))
		var mx := maxf(z0, maxf(z1, z2))
		if maxf(-mn, mx) > uzak or mn > sinir or mx < -sinir:
			continue
		tr.append(dv[a0] - P)
		tr.append(dv[a1] - P)
		tr.append(dv[a2] - P)
		tz.append(z0)
		tz.append(z1)
		tz.append(z2)
		tmn.append(mn)
		tmx.append(mx)
	return [r, zs, bs, tr, tz, tmn, tmx]


# ---------------------------------------------------------------- okunan yaprağın yerleşim araması

static var _kh_son_aday := {}      # el kimliği -> [bükülme, köşe, iniş] sıraları (son kazanan)

## GDeri._oku_kart_ara'nın aday döngüsü. o: el ve yaprak (çağıranın yerelleri). Önce son kazanan puanlanır; puanın eksi
## olmayan terimlerinin bir kısmı (avucun yukarı bakması, karşıtlık, taşma, uçlar, derinin yanlış yanda kalması) o puanı
## aşınca adayın gerisi hesaplanmaz. Sıra ve ifadeler eskisi: kazanan ve değerleri bit bit aynı. Döner: "en" (sonda puanı)
static func kh_oku_ara(g: Node, z: Dictionary, b: Dictionary, o: Dictionary) -> Array:
	var bk_l: Array = g.OKU_BUKUM_ADAY
	var olc: float = o["olc"]
	var kal: float = o["kal"]
	var veri: Array = []
	for bk: float in bk_l:
		var kp := kart_poz(b, olc, kal, true, bk)
		if kp.is_empty():
			veri.append({})
			continue
		var tur := "kart_oku%.0f|%.4f" % [bk, kal]
		if not g.kart_deri_var(b, olc, tur):
			parmak_yaz(g.skel, b, "kart_oku", kal, olc, bk)
		var kn: Vector3 = kp["n"]
		var km: Vector3 = kp["m"]
		veri.append({"kp": kp, "dk": g._kart_deri(b, kp, olc, tur), "Bh": Basis(kn, km, kn.cross(km)).inverse(), "th": {},
			"avuc": (b["avuc_g"] as Vector3) - (kp["nokta"] as Vector3),
			"p_karsi": maxf(0.0, float(kp.get("karsi_cm", 0.0)) - g.OKU_KARSI * 100.0) * g.OKU_P_KARSI})
	var son: Array = _kh_son_aday.get(b["id"], [])
	var sinir := INF
	if not son.is_empty() and not (veri[son[0]] as Dictionary).is_empty():
		var e := _kh_oku_tara(g, z, o, veri, INF, son)
		if not e.is_empty():
			sinir = float(e[14]) * (1.0 + 1e-9) + 1e-9
	var en := _kh_oku_tara(g, z, o, veri, sinir, [])
	if not en.is_empty():
		_kh_son_aday[b["id"]] = en[15]
	return en


static func _kh_oku_tara(g: Node, z: Dictionary, o: Dictionary, veri: Array, en_p0: float, tek: Array) -> Array:
	var bk_l: Array = g.OKU_BUKUM_ADAY
	var OKU_KART_KAYMA: float = g.OKU_KART_KAYMA
	var OKU_UC_IC: float = g.OKU_UC_IC
	var OKU_P_KESIT: float = g.OKU_P_KESIT
	var OKU_P_UC: float = g.OKU_P_UC
	var OKU_P_UC_DIS: float = g.OKU_P_UC_DIS
	var OKU_P_ALT_TASMA: float = g.OKU_P_ALT_TASMA
	var OKU_P_AVUC: float = g.OKU_P_AVUC
	var OKU_P_DELME: float = g.OKU_P_DELME
	var OKU_P_BILEK: float = g.OKU_P_BILEK
	var OKU_BILEK_AVUC: float = g.OKU_BILEK_AVUC
	var OKU_BILEK_GERI: float = g.OKU_BILEK_GERI
	var OKU_BILEK_YAN: float = g.OKU_BILEK_YAN
	var OKU_P_ERIM: float = g.OKU_P_ERIM
	var olc: float = o["olc"]
	var yari_h: float = o["yari_h"]
	var N: Vector3 = o["N"]
	var KM: Vector3 = o["KM"]
	var Us: Vector3 = o["Us"]
	var s_y: float = o["s_y"]
	var P0: Vector3 = o["P0"]
	var dKM: Vector3 = o["dKM"]
	var dU: Vector3 = o["dU"]
	var kutup: Vector3 = o["kutup"]
	var yuk: Vector3 = o["yuk"]
	var hg: Transform3D = o["hg"]
	var h0: Vector3 = o["h0"]
	var y0: Vector3 = o["y0"]
	var v0: Vector3 = o["v0"]
	var aw: float = o["aw"]
	var buk0: float = o["buk0"]
	var sap0: float = o["sap0"]
	var erim: float = o["erim"]
	var s: Vector3 = o["s"]
	var ayri: float = o["ayri"]
	var pay: float = o["pay"]
	var pm: float = o["pm"]
	var k_cok: float = o["k_cok"]
	var g_l: float = o["g_l"]
	var sinir: PackedFloat32Array = o["sinir"]
	var uzun: bool = o["uzun"]
	var oran_l: Array = o["oran_l"]
	var io := 1.0 / maxf(olc, 0.0001)
	var nb := sinir.size()
	var ba := PackedFloat32Array()
	var bb := PackedFloat32Array()
	ba.resize(nb)
	bb.resize(nb)
	var kes_x := PackedFloat32Array()
	var kes_y := PackedFloat32Array()
	var en: Array = []
	var en_p := en_p0
	for bi in bk_l.size():
		if not tek.is_empty() and bi != int(tek[0]):
			continue
		var v: Dictionary = veri[bi]
		if v.is_empty():
			continue
		var kp: Dictionary = v["kp"]
		var dk: Array = v["dk"]
		var dz: PackedFloat32Array = dk[1]
		var db: PackedByteArray = dk[2]
		var tz: PackedFloat32Array = dk[4]
		var tmn: PackedFloat32Array = dk[5]
		var tmx: PackedFloat32Array = dk[6]
		var kn: Vector3 = kp["n"]
		var nokta: Vector3 = kp["nokta"]
		var uclar: PackedVector3Array = kp.get("uclar", PackedVector3Array())
		var avuc: Vector3 = v["avuc"]
		var p_karsi: float = v["p_karsi"]
		if p_karsi > en_p:
			continue
		var tn := -1
		var th_d: float = g.OKU_KOSE_EN
		while th_d <= g.OKU_KOSE_COK + 0.001:
			tn += 1
			if not tek.is_empty() and tn != int(tek[1]):
				th_d += g.OKU_KOSE_ADIM
				continue
			var th := deg_to_rad(th_d + g.OKU_AYRI_KOSE * ayri)
			th_d += g.OKU_KOSE_ADIM
			var KMf := (KM * cos(th) + Us * sin(th)).normalized()
			var R := (Basis(N, KMf, N.cross(KMf)) * (v["Bh"] as Basis)).orthonormalized()
			var h := R * h0
			var nv := R * v0
			var yv := R * y0
			var a_yuk := rad_to_deg(asin(clampf(nv.normalized().dot(yuk), -1.0, 1.0)))
			var p_yuk: float = maxf(0.0, a_yuk - g.OKU_AVUC_YUKARI) * g.OKU_P_AVUC_YUKARI
			if p_yuk + p_karsi > en_p:
				continue
			# Bu bükülme ve köşede deri yaprağın eksenlerinde (yaprağın yerinden bağımsız): kenar basamağı, y, yükseklik
			if not (v["th"] as Dictionary).has(tn):
				var eh: Array = g._goster_eksen_el(kp, th, s_y)
				var M0: Vector3 = eh[0]
				var U0: Vector3 = eh[1]
				var X3 := Transform3D(Basis(M0, U0, kn).transposed(), Vector3.ZERO)
				var dx := X3 * (dk[0] as PackedVector3Array)
				var kj := PackedInt32Array()
				var ky := PackedFloat32Array()
				var kz := PackedFloat32Array()
				var kd := PackedByteArray()
				for i in dx.size():
					if dx[i].x > g_l:
						continue
					var x := -dx[i].x - pay
					if x >= sinir[0]:
						continue
					var j := 0
					while j + 1 < nb and x < sinir[j + 1]:
						j += 1
					kj.append(j)
					ky.append(dx[i].y)
					kz.append(dz[i])
					kd.append(db[i])
				var w_alt := (hg.origin - nokta).dot(U0)
				if uzun:
					for q: Vector3 in (kp["parmak"] as PackedVector3Array):
						w_alt = minf(w_alt, (q - nokta).dot(U0))
				v["th"][tn] = [M0, U0, X3 * (dk[3] as PackedVector3Array), kj, ky, kz, kd, w_alt]
			var tv: Array = v["th"][tn]
			var Mh: Vector3 = tv[0]
			var Uh: Vector3 = tv[1]
			var txy: PackedVector3Array = tv[2]
			var kj_: PackedInt32Array = tv[3]
			var ky_: PackedFloat32Array = tv[4]
			var kz_: PackedFloat32Array = tv[5]
			var kd_: PackedByteArray = tv[6]
			var w_alt: float = tv[7]
			for oi in oran_l.size():
				if not tek.is_empty() and oi != int(tek[2]):
					continue
				var oran: float = oran_l[oi]
				var asa: float = (oran + g.OKU_AYRI_INIS * ayri) * yari_h
				var a_l := (yari_h - asa) * io
				var u_l := (yari_h + asa) * io
				# Alt sınır: kenar içeriliğinden bağımsız terimler (uçların alt/üst kenara yakınlığı, alttan taşma)
				var tasma := maxf(0.0, w_alt + a_l) if uzun else 0.0
				var uc_en := 0.0
				var ud_en := 0.0
				for u: Vector3 in uclar:
					var uy := (u - nokta).dot(Uh)
					var kn_ := minf(uy + a_l, u_l - uy)
					uc_en += maxf(0.0, OKU_UC_IC * io - kn_)
					if uzun:
						ud_en += maxf(0.0, -kn_)
				var p_en := (uc_en * OKU_P_UC + ud_en * OKU_P_UC_DIS + tasma * OKU_P_ALT_TASMA) * olc * 100.0 + p_yuk + p_karsi
				if p_en * 0.999999 > en_p:
					continue
				for j in nb:
					ba[j] = INF
					bb[j] = -INF
				var y_a := -a_l - pay
				var y_u := u_l + pay
				for i in ky_.size():
					var yy := ky_[i]
					if yy < y_a or yy > y_u:
						continue
					var j := kj_[i]
					if kd_[i] == 1:
						ba[j] = minf(ba[j], kz_[i])
					else:
						bb[j] = maxf(bb[j], kz_[i])
				for j in range(nb - 2, -1, -1):
					ba[j] = minf(ba[j], ba[j + 1])
					bb[j] = maxf(bb[j], bb[j + 1])
				var ic := sinir[nb - 1]
				var dd := 0.0
				var delme := 0.0
				for j in nb:
					var A := ba[j] - pm
					var Bm := bb[j] + pm
					if Bm <= A and A >= -k_cok and Bm <= k_cok:
						ic = sinir[j]
						dd = clampf(clampf(0.0, Bm, A), -k_cok, k_cok)
						delme = 0.0
						break
					if j == nb - 1:
						dd = clampf((A + Bm) * 0.5 if Bm > A else clampf(0.0, Bm, A), -k_cok, k_cok)
						delme = maxf(0.0, Bm - A) + maxf(0.0, -k_cok - A) + maxf(0.0, Bm - k_cok)
				if (p_en + delme * olc * 1000.0 * OKU_P_DELME) * 0.999999 > en_p:
					continue
				var ic_k := ic
				var kes := 0.0
				for ti in tmn.size():
					if tmn[ti] >= dd or tmx[ti] < dd:
						continue
					var t := ti * 3
					for e in 3:
						var i0 := t + e
						var i1 := t + (e + 1) % 3
						if (tz[i0] < dd) == (tz[i1] < dd):
							continue
						var f := (tz[i0] - dd) / (tz[i0] - tz[i1])
						var qx := lerpf(txy[i0].x, txy[i1].x, f)
						var qy := lerpf(txy[i0].y, txy[i1].y, f)
						if qy < -a_l - pay or qy > u_l + pay:
							continue
						if qx < 0.0:
							ic_k = minf(ic_k, -qx - pay)
						kes_x.append(qx)
						kes_y.append(qy)
				ic = maxf(ic_k, sinir[nb - 1])
				for i in kes_x.size():
					kes = maxf(kes, minf(minf(kes_x[i] + ic, g_l - ic - kes_x[i]), minf(kes_y[i] + a_l, u_l - kes_y[i])) + pay)
				kes_x.clear()
				kes_y.clear()
				var uc := 0.0
				var uc_dis := 0.0
				for u: Vector3 in uclar:
					var ux := (u - nokta).dot(Mh) + ic
					var uy := (u - nokta).dot(Uh)
					var kenar := minf(minf(ux, g_l - ux), minf(uy + a_l, u_l - uy))
					uc += maxf(0.0, OKU_UC_IC * io - kenar)
					if uzun:
						uc_dis += maxf(0.0, -kenar)
				var av := maxf(0.0, minf(avuc.dot(Mh) + ic + aw, avuc.dot(Uh) + a_l + aw))
				var H := P0 + dU * asa + dKM * (ic * olc) - R * (nokta + kn * dd - hg.origin)
				var d: Vector3 = (H - g._oku_dirsek(z, H, kutup)).normalized()
				var buk := rad_to_deg(atan2(-d.dot(nv), d.dot(h))) - buk0
				var sap := rad_to_deg(atan2(-d.dot(yv), d.dot(h))) - sap0
				var bil := maxf(0.0, buk - OKU_BILEK_AVUC) + maxf(0.0, -buk - OKU_BILEK_GERI) + maxf(0.0, absf(sap) - OKU_BILEK_YAN)
				var p := (delme * olc * 1000.0 * OKU_P_DELME + (kes * OKU_P_KESIT + uc * OKU_P_UC + uc_dis * OKU_P_UC_DIS + tasma * OKU_P_ALT_TASMA + av * OKU_P_AVUC) * olc * 100.0 + bil * OKU_P_BILEK
					+ p_yuk + p_karsi + (OKU_P_ERIM if (H - s).length() > erim else 0.0))
				if p < en_p:
					en_p = p
					en = [float(bk_l[bi]), th, asa, Mh, Uh, delme * olc, uc * olc, av * olc, buk, sap, ic * olc, kp, dd * olc, kes * olc, p, [bi, tn, oi]]
	return en
