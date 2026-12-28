extends RefCounted
## AÇIK DÜNYA · ORDUGÂHTA ÜÇ GÜN: 24o → 43o → 25, aynı ordugâh (emanet "camp"), ekran kararmadan, oyuncu yürüyerek.
## Yerler ordugâhın (CampDay) yereli; bölümün kökü ve ordugâh sıfırda olduğu için sahne konumuyla aynı. Alanlar: yol_tablo.gd.
## Ateş: mutfağın ateşi (CampDay._ates_baslari'nın ilki). Açık yanında, sırtı tezgâha dönük oturur; ateşin ardında ordugâh ve
## doğudaki surlar (ikinci ateşte TERCÜMAN tabelasının direği gözün önündeydi).
## Çadır: Tolga'nın çadırı, mutfağın 14 m arkasında; CampDay._build_tents'in sabit tohumlu çadırlarından (merkezi −21,808, 6,561;
## kapısı 0,7644 yönünde), bütün bölümlerde aynı yerde. "yer" kapının 2,55 m önü (yol_durak.gd'nin ölçüsü).

const CADIR := Vector3(-20.043, 0.0, 8.402)
const CADIR_YON := -2.3772
## 25 → 32o: sur seti örtünün arkasında 33 sn sürüyor (sınır 30), o yüzden "perde": uyku görünür, ardından yükleme ekranı gelir.
const SATIR := [
	# 25 Mayıs sabahı (fırtına dindi) → aynı gün öğleden sonra. Ateş başında oturur, telsizle kalkar; bölümün kendi yürüyüşü oynanır
	{"id": "24o>43o", "m": "chapter24o", "sonuc": [], "n": "chapter43o", "bitis": [25, 5, 7.5],
		"durak": {"tur": "ates", "yer": Vector3(-12.0, 0.0, -2.0), "yon": 2.7925, "r": 2.4, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": Vector3(-11.446, 0.0, -3.522), "yon": 2.7925},
		"varis": {"yer": Vector3(1.0, 0.0, -44.4), "r": 2.4, "kart": "cikis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_43O|UI_YOL_REST", "yazi_n": "UI_OBJ43O_OTAG", "yazi_bas": "UI_YOL_RADIO"},
	# 25 Mayıs akşamüstü → 27 Mayıs gecesi: iki gece çadırında uyur, Kadri'nin mutfağına yürür; tepsi orada eline verilir
	{"id": "43o>25", "m": "chapter43o", "sonuc": ["43O.1"], "n": "chapter25", "bitis": [25, 5, 17.0],
		"durak": {"tur": "cadir", "yer": CADIR, "yon": CADIR_YON, "r": 2.2, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": CADIR, "yon": CADIR_YON},
		"varis": {"yer": Vector3(-11.0, 0.0, -3.0), "r": 3.0, "kart": "varis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_25|UI_YOL_REST", "yazi_n": "UI_YOL_KITCHEN|UI_OBJ6A_GO_A"},
	# 43O.2: zincirden kaçtı, gece; aranıyor. Çadırına sızar (serbest gezi yok), iki gün saklanır, yamak kılığında mutfağa çıkar
	{"id": "43o2>25", "m": "chapter43o", "sonuc": ["43O.2"], "n": "chapter25", "bitis": [25, 5, 23.0],
		"durak": {"tur": "cadir", "yer": CADIR, "yon": CADIR_YON, "r": 2.2, "hazir": true},
		"emanet": "camp",
		"cikis": {"yer": CADIR, "yon": CADIR_YON},
		"varis": {"yer": Vector3(-11.0, 0.0, -3.0), "r": 3.0, "kart": "varis"},
		"kip": "yaya", "icerik": [], "serbest": false, "yer_kurali": {"taraf": "B", "donem": "kusatma"}, "yazi_m": "UI_YOL_HIDE|UI_YOL_REST", "yazi_n": "UI_YOL_KITCHEN|UI_OBJ6A_GO_A"},
	# 27 Mayıs gecesi → 28 Mayıs sabahı (Osmanlı yanı): ışıklı ordugâhtan sur yanındaki çadıra yürür; "sabah hendekte görüşürüz"
	{"id": "25>32o", "m": "chapter25", "sonuc": [], "n": "chapter32o", "bitis": [27, 5, 23.5], "ortu": "perde",
		"durak": {"tur": "cadir", "yer": Vector3(13.979, 0.0, 22.767), "yon": 1.2017, "r": 2.2, "hazir": true}, "emanet": "",
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": true, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_32O|UI_YOL_REST"},
]
