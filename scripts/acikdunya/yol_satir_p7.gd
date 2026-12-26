extends RefCounted
## AÇIK DÜNYA · ŞEHİR: 23 → 24 (Bizans tarafı), aynı mahalle. Şehir yeniden kurulmaz (emanet "v2": IstBaglama kökü).
## Yerler iç mahallenin yereli; iki bölümde de iç mahalle sahnenin sıfırındadır (ByzCity.IC_MERKEZ). Alanlar: yol_tablo.gd.
## Ev: caddenin batı sırasında üçüncü ev, kapısının yanında kandil asılı (ByzCity._house idx 2; kapı −4,5, −4,033, "kapi" metası).
## Üç gece orada kalır; sabah aynı kapıdan caddeye çıkar, alay caddenin kuzey ucunda sıraya girmiş bekler.
const EV := Vector3(-3.45, 0.0, -4.03)
const SATIR := [
	{"id": "23>24", "m": "chapter23", "sonuc": [], "n": "chapter24", "bitis": [21, 5, 12.5],
		"durak": {"tur": "kapi", "yer": EV, "yon": 1.5708, "r": 1.8, "hazir": true},
		"emanet": "v2",
		"cikis": {"yer": EV, "yon": -0.8},      # kapıdan çıkarken caddenin kuzeyine bakar: alay ve işaret kadrajda
		"varis": {"yer": Vector3(0.9, 0.0, -25.8), "r": 1.3, "kart": "varis"},      # Tolga'nın sırığı: arka sol (chapter24._seat)
		"engel": [[Vector3(-0.39, 0.9, -24.0), Vector3(2.0, 1.8, 4.4)]],      # sedye: bot içine girince ekranı ikonanın çerçevesi kaplıyordu
		"hazirla": [["_clear_route"], ["_place_litter", 0.0]],
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "BYZ", "donem": "siege", "gece": false, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_24|UI_YOL_REST", "yazi_n": "UI_YOL_24N|UI_OBJ24_CARRY", "ek": {"gunler": 3, "baslik": 2}},
]
