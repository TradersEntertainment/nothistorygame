extends RefCounted
## SEMT profil satırları. Yazan: S1 kol B-c (Ayasofya, Augustaion, Akropolis, Mangana, Arkadianai, Chalkoprateia). Alanlar: semt_profil.gd başlığı ve docs/_kanit_semt/s1/kanca.md

const P := {
	# kireçli açık sıva, kiliseye yapışık barakalar; mumcu, ikonacı, dilenci, keşiş; servi
	"Ayasofya çevresi": {
		"duvar": {"badana": 4, "siva": 4, "tas_tugla": 2, "moloz": 1},
		"ton": ["e6dcc6", "ddd0b6", "e9e2d2", "d3c4a8", "dccbb0"],
		"cati_ton": ["9a5a42", "8a5140", "a4664a", "7d5648"],
		"zemin": {"plak": 5, "kirik_plak": 3, "doseme": 2},
		"agac": ["servi", "servi", "servi", "incir"],
		"esya": {"dini_ikon_nisi": 4, "dini_adak_diregi": 4, "dini_mezar_a": 2, "dini_mezar_d": 1, "esya_tabure_a": 3, "esya_temel_c": 2, "esya_bank_kalas": 2, "tezgah": 2, "saray_kandil": 2, "esya_sepet_a": 1, "esya_testi_a": 1, "esya_kedi_a": 1},
		"kisi": {"monk": 5, "priest": 3, "beggar": 4, "woman": 4, "man": 3, "child": 1, "porter": 1},
		"kalabalik": 1.2, "kir": 0.3, "is": 0.12, "kandil": 0.75,
		"kilise": {"tek": 2, "sapel": 2}},
	# narteks cephesi, geniş mermer; ayin alayı; bitki yok
	"Ayasofya meydanı": {
		"duvar": {"tas_tugla": 4, "siva": 2, "badana": 1},
		"ton": ["cfae8e", "d9c4a2", "c9a384", "e0d2b8"],
		"cati_ton": ["9a5a42", "8a5140"],
		"zemin": {"plak": 8, "kirik_plak": 1},
		"agac": [],
		"esya": {"dini_adak_diregi": 4, "esya_tabure_b": 2, "esya_bank_kalas": 3, "saray_kandil": 3, "dini_ikon_nisi": 2, "dini_mezar_c": 1},
		"kisi": {"priest": 4, "monk": 4, "woman": 5, "man": 4, "beggar": 3, "child": 2, "guard": 1},
		"kalabalik": 1.5, "kir": 0.22, "is": 0.08, "kandil": 0.6},
	# sökülmüş mermer, çıplak tuğla, yarısı bostan
	"Augustaion": {
		"duvar": {"moloz": 4, "tas_tugla": 5, "siva": 1},
		"ton": ["b98e6c", "a97c5e", "c4a07c", "b3957a", "9f8a72"],
		"cati_ton": ["8a5140", "7b4a3c", "8f6552", "6e564c"],
		"zemin": {"kirik_plak": 5, "toprak": 3, "plak": 2},
		"agac": ["incir", "incir", "badem"],
		"esya": {"esya_temel_c": 5, "esya_temel_a": 2, "esya_dokuntu_a": 4, "esya_dokuntu_b": 3, "el_arabasi": 2, "esya_testi_b": 2, "esya_kufe": 3, "esya_tas_a": 2, "esya_cali_b": 2},
		"kisi": {"porter": 4, "worker": 4, "man": 3, "woman": 2, "beggar": 2, "child": 1},
		"kalabalik": 0.55, "kir": 0.45, "is": 0.15, "kandil": 0.25},
	# ev yok sayılır: çayır, taş set, zeytin, servi; nöbetçi ve çoban
	"Akropolis bahçeleri": {
		"duvar": {"moloz": 6, "tas_tugla": 2},
		"ton": ["b7aa8c", "a89a7c", "c2b698", "9d9378"],
		"cati_ton": ["8d6248", "7f5c48", "95765c"],
		"zemin": {"toprak": 5, "kirik_plak": 1},
		"agac": ["zeytin", "zeytin", "zeytin", "servi", "servi"],
		"esya": {"esya_temel_c": 4, "esya_dokuntu_a": 4, "esya_tas_a": 3, "esya_kutuk_a": 3, "esya_cali_a": 2, "mizraklik": 1, "esya_tabure_a": 2},
		"kisi": {"guard": 5, "man": 3, "worker": 2, "child": 1},
		"kalabalik": 0.35, "kir": 0.4, "is": 0.1, "kandil": 0.12},
	# isli silah deposu, manastır; nöbetçi ve İtalyan asker
	"Mangana": {
		"duvar": {"moloz": 6, "tas_tugla": 4},
		"ton": ["ada087", "a09479", "b8aa8c", "a8977c", "beb194"],
		"cati_ton": ["80523f", "764c3b", "8a5846", "7c5040"],
		"zemin": {"toprak": 4, "kirik_plak": 3, "camur": 1},
		"agac": ["defne", "defne", "defne", "incir"],
		"esya": {"mizraklik": 4, "ok_sandigi": 4, "esya_dokuntu_b": 4, "esya_temel_a": 2, "esya_kiris_a": 2, "esya_komur_b": 2, "esya_sandik": 2, "esya_kufe": 1, "esya_ok_a": 2},
		"kisi": {"guard": 7, "monk": 2, "worker": 2, "porter": 1, "man": 1},
		"kalabalik": 0.6, "kir": 0.62, "is": 0.6, "kandil": 0.25},
	# denize inen basamaklar, ayazma kuyruğu, seyis
	"Arkadianai": {
		"duvar": {"tas_tugla": 3, "moloz": 5, "siva": 2},
		"ton": ["c0ae90", "ab9c84", "cbbca0", "b59f86", "d3c6ae"],
		"cati_ton": ["a05c40", "8f5440", "a96e50"],
		"zemin": {"basamak": 6, "doseme": 3, "plak": 1},
		"agac": ["incir", "incir", "nar"],
		"esya": {"testi": 5, "esya_kufe": 3, "yalak": 3, "esya_cali_b": 2, "esya_temel_c": 2, "esya_tabure_a": 3, "esya_amfora_a": 3, "esya_sepet_b": 2, "dini_ikon_nisi": 2, "esya_saksi_b": 2, "esya_kup_dik": 2},
		"kisi": {"woman": 6, "porter": 3, "child": 3, "man": 3, "monk": 2, "fisher": 1},
		"kalabalik": 0.9, "kir": 0.38, "is": 0.15, "kandil": 0.4,
		"alt": {"deniz_dibi": {"agac": ["incir"], "kir": 0.45}}},
	# isli duvar, geniş dükkân ağzı, ocak, bakırcı; bitki yok
	"Chalkoprateia": {
		"duvar": {"tas_tugla": 5, "moloz": 3, "siva": 1},
		"ton": ["a8997c", "9a8a6e", "b2a386", "908066", "bbab8c"],
		"cati_ton": ["855544", "7a4e3e", "8d5b48", "80523f"],
		"zemin": {"doseme": 6, "kirik_plak": 2, "camur": 1},
		"agac": [],
		"esya": {"esya_komur_d": 4, "esya_komur_c": 3, "mangal": 3, "esya_kutuk_a": 3, "tezgah": 3, "esya_tabure_b": 2, "esya_sandik": 2, "esya_cuval_b": 1, "esya_kasa_a": 2, "esya_kufe": 2, "esya_testi_b": 1},
		"kisi": {"worker": 7, "man": 4, "porter": 3, "woman": 1, "child": 1},
		"kalabalik": 1.1, "kir": 0.68, "is": 0.75, "kandil": 0.65}}
