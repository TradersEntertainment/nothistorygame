extends RefCounted
## SEMT profil satırları. Yazan: S1 Kol B, B öbeği (Lykos vadisi, Deuteron ve sur dibi). Alanlar: semt_profil.gd başlığı ve
## docs/_kanit_semt/s1/kanca.md. Romanos kapısı içinin IstGeo.mahalle'de kendi adı yok: hub dairesi Lykos'un bostan, bağ ve
## köy alt adlarına düşer; oranın kimliğini ozel_romanos_ici.gd taşır.

const P := {
	"Lykos": {
		"ton": ["b8ac8e", "c0b494", "aea286", "bcae94", "b2a88a"],
		"cati_ton": ["93604c", "8a5a48", "9c6a54", "84584a"],
		"zemin": {"toprak": 5, "camur": 4},
		"agac": ["incir", "incir", "dut", "nar", "zeytin", "badem"],
		"esya": {"sepet": 3, "odun_yigini": 3, "saman_balyasi": 3, "kazma_kurek": 3, "el_arabasi": 2, "tavuk": 3, "yalak": 2, "tas_yigini": 2, "fici": 1},
		"kisi": {"worker": 5, "porter": 3, "woman": 3, "man": 2, "child": 2, "monk": 1},
		"alt": {
			"bostan": {"zemin": {"camur": 6, "toprak": 3}, "esya": {"sepet": 5, "kazma_kurek": 4, "el_arabasi": 3, "yalak": 2, "saman_balyasi": 1}},
			"bag": {"zemin": {"toprak": 6, "camur": 2}, "esya": {"sepet": 5, "fici": 3, "kazma_kurek": 3, "odun_yigini": 2}},
			"harabe": {"zemin": {"toprak": 5, "camur": 2, "kirik_plak": 2}, "esya": {"tas_yigini": 6, "odun_yigini": 2, "el_arabasi": 2, "kazma_kurek": 2}},
			"manastir": {"zemin": {"toprak": 5, "kirik_plak": 3}, "agac": ["servi", "zeytin", "zeytin", "incir"], "kisi": {"monk": 5, "worker": 2, "man": 1}},
			"mezarlik": {"zemin": {"toprak": 6}, "agac": ["servi", "servi", "defne"], "esya": {"tas_yigini": 3, "kazma_kurek": 2}, "kisi": {"monk": 2, "woman": 3, "man": 1}},
			"sur_dibi": {"zemin": {"toprak": 6, "camur": 2}, "esya": {"tas_yigini": 4, "harc_teknesi": 2, "gulle_yigini": 2, "ok_sandigi": 2, "gabyon": 2, "odun_yigini": 2}}}},
	"Deuteron": {
		"ton": ["c2b698", "b8ac90", "c8bca0", "b2a68a", "bcac92"],
		"cati_ton": ["98644e", "8e5c4a", "a26c56", "88584a"],
		"zemin": {"toprak": 7, "camur": 2},
		"agac": ["badem", "badem", "badem", "zeytin", "incir"],
		"esya": {"saman_balyasi": 5, "sepet": 3, "el_arabasi": 3, "odun_yigini": 3, "tavuk": 2, "yalak": 2, "tas_yigini": 2},
		"kisi": {"woman": 4, "child": 3, "man": 3, "guard": 2, "porter": 3, "worker": 2},
		"alt": {
			"bostan": {"zemin": {"camur": 5, "toprak": 4}},
			"harabe": {"zemin": {"toprak": 5, "kirik_plak": 2}, "esya": {"tas_yigini": 6, "odun_yigini": 2}},
			"sur_dibi": {"zemin": {"toprak": 6, "camur": 1}, "esya": {"tas_yigini": 4, "ok_sandigi": 3, "harc_teknesi": 2, "gulle_yigini": 2, "fici": 2, "mizraklik": 1},
				"kisi": {"guard": 5, "worker": 3, "porter": 3, "woman": 1}}}}}
