extends RefCounted
## AÇIK DÜNYA · 9. bölümün ordugâhta kalan sonuçları: Kadri'nin ziyafeti (9.1 → 10z), Urban'ın büyük atışı (9.2 → 10b) ve otağ
## kapısındaki sıra (9.6 → 10). Aynı gün,
## aynı ordugâh (emanet "camp"): oyuncu teklifi sabah kabul eder, ateş başında birkaç saat dinlenir, işin başına kendisi yürür.
## Ateşler CampDay._ates_baslari'nın ilk ikisi; oturduğu yan kütüklerin açık yanı. Alanlar: yol_tablo.gd.
## 9.4 (10h) konmadı: Hikmet'in çadırı ordugâhın dışında kuruluyor.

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
]
