extends RefCounted
## AÇIK DÜNYA · 9. bölümün ordugâhta kalan sonuçları: Kadri'nin ziyafeti (9.1 → 10z), Urban'ın büyük atışı (9.2 → 10b) ve otağ
## kapısındaki sıra (9.6 → 10). Aynı gün,
## aynı ordugâh (emanet "camp"): oyuncu teklifi sabah kabul eder, ateş başında birkaç saat dinlenir, işin başına kendisi yürür.
## Ateşler CampDay._ates_baslari'nın ilk ikisi; oturduğu yan kütüklerin açık yanı. Alanlar: yol_tablo.gd.
## 9.5 (10a) ve 9.7 (10l): kişi önden götürür, oyuncu ordugâhtan sipere yürür; bölüm kapalı yerde açıldığı için yeri kendi koyar
## ("cikis" yok). 11 → 12: aynı ordugâhta gece ateş başında sabah beklenir.
## KAPALI KALANLAR (28 Aralık; ölçüler hiz.md): 9.3 → 10g: Galata 1,9 km ötede ve suyun karşısında, ordugâhta binilecek kayık yok.
##   10O.1 → 11: 11'in ateşi (−4,6; −41,6) 10'da devenin ve kuyruğun durduğu yer. 10O.2: Tolga'nın elinde tepsi, mutfağa Kadri götürüyor.
##   10b, 10z → 11: bölüm zaten 11'in başladığı yerde bitiyor (1 m). 10a.2, 10l, 10h, 10g.2 → 11: M ordugâhta bitmiyor, dünyası kapalı yer.
##   6b → 7: Tolga kapıdan çıkmış sayılıyor, aynı kapıdan 8y'de bir daha çıkıyor (takvim, sahibine soruldu).
##   4 → 5: 4'ün son sahnesi (kart ve sahne kesmesi) oyuncuyu bırakmıyor (chapter4.gd _act_end).

const CADIR := Vector3(-20.043, 0.0, 8.402)      # Tolga'nın çadırı, bütün ordugâh bölümlerinde aynı yerde (yol_satir_p3.gd)
const CADIR_YON := -2.3772

const SATIR := [
	# 25 Nisan sabahı → öğleden sonra. Lütfi'nin masasının önündeki ateş; mutfak 24 m batıda. Oturağın yönü "Tercüman"
	# tabelasının direğinden (9,0; −3,8) kaçar: tam batıda oturunca direk ateşin önüne geliyordu
	{"id": "9>10z", "m": "chapter9", "sonuc": ["9.1"], "n": "chapter10z", "bitis": [25, 4, 8.5],
		"durak": {"tur": "ates", "yer": Vector3(11.0, 0.0, -3.0), "yon": -1.058, "r": 2.4, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": Vector3(9.59, 0.0, -2.2), "yon": -1.058},
		"varis": {"yer": Vector3(-13.0, 0.0, -5.6), "r": 2.6, "kart": "varis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_10Z|UI_YOL_REST", "yazi_n": "UI_YOL_10ZN|UI_OBJ6A_GO_A"},
	# 25 Nisan sabahı → 11.00. Mutfağın ateşi; Urban'ın topu 22 m kuzeydoğuda
	{"id": "9>10b", "m": "chapter9", "sonuc": ["9.2"], "n": "chapter10b", "bitis": [25, 4, 8.5],
		"durak": {"tur": "ates", "yer": Vector3(-12.0, 0.0, -2.0), "yon": 2.7925, "r": 2.4, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": Vector3(-11.446, 0.0, -3.522), "yon": 2.7925},
		"varis": {"yer": Vector3(5.4, 0.0, -16.0), "r": 3.0, "kart": "varis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_10B|UI_YOL_REST", "yazi_n": "UI_YOL_10BN|UI_OBJ10B_OCAK"},
	# 25 Nisan sabahı → öğleden sonra. Hasan kapıda "bekle" dedi: mutfağın ateşinde oturur, 36 m kuzeydeki sıraya kendisi girer
	{"id": "9>10", "m": "chapter9", "sonuc": ["9.6"], "n": "chapter10", "bitis": [25, 4, 8.5],
		"durak": {"tur": "ates", "yer": Vector3(-12.0, 0.0, -2.0), "yon": 2.7925, "r": 2.4, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": Vector3(-11.446, 0.0, -3.522), "yon": 2.7925},
		"varis": {"yer": Vector3(0.3, 0.0, -37.0), "r": 2.6, "kart": "varis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_10O|UI_YOL_REST", "yazi_n": "UI_YOL_10ON"},
	# 25 Nisan sabahı: Dragan önden gider, büyük topun batısındaki kuyuya. Bütün gün toprağın altında: güneş gözünün önünde atlamaz
	{"id": "9>10l", "m": "chapter9", "sonuc": ["9.7"], "n": "chapter10l", "bitis": [25, 4, 8.5],
		"durak": {"tur": "lagim", "agiz": "9>10l", "yer": Vector3(-20.0, 0.0, 296.5), "yon": 0.0, "r": 2.6},
		"emanet": "", "yoldas": {"kim": "miner"}, "varis": {"kart": "cikis"},
		"kip": "yaya", "icerik": ["iz", "yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(14.0, 22.0)},
		"yazi_m": "UI_YOL_10L|UI_YOL_REST"},
	# 25 Nisan sabahı → öğle. Theodoros beyaz bayrağıyla siperdeki geçide götürür (SiegeField.GAPS 70); surların önü dumanın ardında geçilir
	{"id": "9>10a", "m": "chapter9", "sonuc": ["9.5"], "n": "chapter10a", "bitis": [25, 4, 8.5],
		"durak": {"tur": "kisi", "yer": Vector3(-40.0, 0.0, 300.5), "yon": PI, "r": 3.0, "istem": "UI_YOL_FLAG"},
		"emanet": "", "yoldas": {"kim": "theodoros", "yan": Vector2(0.9, -1.6)}, "varis": {"kart": "cikis"},
		"kip": "yaya", "icerik": ["iz", "yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(14.0, 22.0)},
		"yazi_m": "UI_YOL_10A|UI_YOL_REST"},
	# 23 Nisan akşamı → 24 Nisan. "Sultan yarın kabul ediyor": otağın önünden kendi çadırına yürür, uyur. 7 Nihat'la açılır (kişi değişir)
	{"id": "6>7", "m": "chapter6", "sonuc": ["6a.1", "6a.2", "6a.3", "6a.4"], "n": "chapter7", "bitis": [23, 4, 18.0], "ortu": "perde",
		"durak": {"tur": "cadir", "yer": CADIR, "yon": CADIR_YON, "r": 2.2, "hazir": true}, "emanet": "",
		"kip": "yaya", "icerik": ["iz", "yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(6.0, 12.0)},
		"yazi_m": "UI_YOL_7|UI_YOL_REST"},
	# 25 Nisan sabahı → öğleden sonra. Lütfi beyaz bayrakla siperdeki geçide götürür; 10h kapının içinde açılır (yeni şehir: perde)
	{"id": "9>10h", "m": "chapter9", "sonuc": ["9.4"], "n": "chapter10h", "bitis": [25, 4, 8.5], "ortu": "perde",
		"durak": {"tur": "kisi", "yer": Vector3(-40.0, 0.0, 300.5), "yon": PI, "r": 3.0, "istem": "UI_YOL_FLAG"}, "emanet": "",
		"yoldas": {"kim": "day:lutfi", "yan": Vector2(0.9, -1.6), "bayrak": Color("f4f1ea")},
		"kip": "yaya", "icerik": ["iz", "yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(14.0, 22.0)},
		"yazi_m": "UI_YOL_10H|UI_YOL_REST"},
	# 25 Nisan gecesi → 26 Nisan akşamı, surlarda (direniş yolu): "Çağırdınız, Majeste"
	{"id": "11>12b", "m": "chapter11", "sonuc": ["11.2", "11.3"], "n": "chapter12b", "bitis": [25, 4, 23.0], "ortu": "perde",
		"durak": {"tur": "cadir", "yer": CADIR, "yon": CADIR_YON, "r": 2.2, "hazir": true}, "emanet": "",
		"kip": "yaya", "icerik": ["karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_12BS|UI_YOL_REST"},
	# 25 Nisan gecesi → 26 Nisan sabahı. Nihat bıraktı (11.2) ya da katıldı (11.3), oyuncu Tolga: çadırında uyur, sabah otağa çağrılır
	{"id": "11>12", "m": "chapter11", "sonuc": ["11.2", "11.3"], "n": "chapter12", "bitis": [25, 4, 23.0],
		"durak": {"tur": "cadir", "yer": CADIR, "yon": CADIR_YON, "r": 2.2, "hazir": true},
		"emanet": "", "varis": {"kart": "cikis"},
		"kip": "yaya", "icerik": ["karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_12S|UI_YOL_REST"},
]
