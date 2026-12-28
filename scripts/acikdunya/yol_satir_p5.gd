extends RefCounted
## AÇIK DÜNYA · SURUN ÖNÜ: 41o (talim, 17 Nisan öğleden sonra) → 37o (ilk hücum, 18 Nisan gecesi), aynı ova ve aynı sur (emanet
## "sur": SurSetSahne). Talim meydanından 25 m doğuda bir çadırda uyur, ertesi gece büyük topun yanına yürür (66 m, ateşler yanar).
## Yerler sahne konumu; iki bölümün setinde ova kayması aynı: (0, −3,545, 10,6). y'yi yol.gd zeminden bulur (zemin −3,5 dolayında).
## Çadırın yeri 41o'nun field_keep'inde boş bırakılır (YOL_CADIR).
## 28o → 41o yok: "perde"yle açılabilir, ama 28o'nun ovasında çadıra ayrılmış boş yer yok (chapter28o.gd field_keep'e yer ister).
## 32o → 26o yok: 32o Hasan'ın ateşinde otururken bitiyor, beklenecek yer orası; yürünecek yol kalmıyor.
const SATIR := [
	{"id": "41o>37o", "m": "chapter41o", "sonuc": [], "n": "chapter37o", "bitis": [17, 4, 17.5],
		"durak": {"tur": "cadir", "yer": Vector3(-48.0, -3.5, 147.0), "yon": PI, "r": 2.2},
		"emanet": "sur",
		"cikis": {"yer": Vector3(-48.0, -3.5, 147.0), "yon": PI},
		"varis": {"yer": Vector3(12.2, -3.5, 136.0), "r": 3.0, "kart": "varis"},
		"hazirla": [["_bolugu_diz"]],
		"kip": "yaya", "icerik": ["karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "ilk": Vector2(5.0, 10.0)},
		"yazi_m": "UI_YOL_37O|UI_YOL_REST", "yazi_n": "UI_YOL_37ON|UI_OBJ37O_JOIN"},
]
