extends RefCounted
## SEMT profil satırları. Yazan: S1 kol B, yardımcı D (Mese çarşısı, Mese orta kesimi, Konstantin Forumu, Tauri, Philadelphion, Amastrianon,
## Hipodrom, Büyük Saray harabeleri). Alanlar: semt_profil.gd başlığı ve docs/_kanit_semt/s1/kanca.md

const P := {
	"Mese çarşısı": {        # düz geniş cadde, iki yanda revak ve dükkân; varlıklı esnaf
		"duvar": {"tas_tugla": 5, "badana": 2, "siva": 3, "ahsap": 1}, "ton": [Color("c9b08a"), Color("b8906a"), Color("d6c6a4"), Color("a87a5c"), Color("cdbd9c")],
		"cati_ton": [Color("b0603c"), Color("a5563a"), Color("bd7048")],
		"zemin": {"plak": 9, "kirik_plak": 1}, "agac": ["dut", "incir"],
		"esya": {"kase_tezgahi": 4, "kumas_topu": 5, "terazi": 4, "sepet": 3, "amfora": 2, "testi": 2, "sandik": 3, "cuval": 2, "tabure": 2, "bank": 2, "mum_sehpasi": 1, "tezgah": 4},
		"kilise": {"tek": 2, "sapel": 1}, "kir": 0.3, "is": 0.3, "kandil": 0.8, "kisi": {"man": 6, "woman": 4, "porter": 3, "monk": 1, "guard": 1, "child": 1}, "kalabalik": 1.3},
	"Mese orta kesimi": {    # revakın yalnız sütunları kalmış geniş yol; bostan duvarı, yıkıntı
		"duvar": {"moloz": 4, "tas_tugla": 3, "ahsap": 2, "siva": 2}, "ton": [Color("a89678"), Color("94836a"), Color("b39c7c"), Color("8c7a62")],
		"cati_ton": [Color("9a5a40"), Color("8a5a44"), Color("a8694a")],
		"zemin": {"kirik_plak": 6, "plak": 1, "toprak": 4}, "agac": ["cinar", "cinar", "dut", "incir"],
		"esya": {"el_arabasi": 4, "sepet": 3, "odun_yigini": 3, "tas_yigini": 4, "tugla_yigini": 2, "cuval": 2, "fici": 1, "saman_balyasi": 1, "tavuk": 1, "yalak": 2},
		"kilise": {"yikik": 3, "sapel": 1}, "kir": 0.55, "is": 0.35, "kandil": 0.2, "kisi": {"man": 4, "porter": 3, "woman": 2, "worker": 1, "monk": 1, "beggar": 1}, "kalabalik": 0.8,
		"alt": {"bostan": {"agac": ["incir", "dut", "nar"], "esya": {"sepet": 5, "su_kovasi": 2, "ari_kovani": 2, "tas_yigini": 2, "el_arabasi": 2}}}},
	"Konstantin Forumu": {   # yuvarlak meydan, demir çemberli kızıl sütun; mumcu, kürkçü
		"duvar": {"tas_tugla": 6, "siva": 3, "badana": 1}, "ton": [Color("bd9c78"), Color("c8ae88"), Color("a87c60"), Color("d0c0a0")],
		"cati_ton": [Color("ab5e3e"), Color("9c5238")],
		"zemin": {"plak": 8, "kirik_plak": 2}, "agac": ["dut", "servi"],
		"esya": {"mum_sehpasi": 5, "kumas_topu": 5, "tezgah": 4, "tabure": 3, "sandik": 3, "bank": 3, "terazi": 2, "sepet": 1},
		"kilise": {"hac": 1, "tek": 2}, "kir": 0.3, "is": 0.35, "kandil": 0.8, "kisi": {"man": 5, "woman": 5, "monk": 2, "priest": 1, "child": 1, "porter": 1, "beggar": 1}, "kalabalik": 1.2},
	"Tauri": {               # çayırlaşmış boş meydan, damla desenli devrik sütunlar, hayvan pazarı
		"duvar": {"tas_tugla": 4, "moloz": 3, "ahsap": 2, "siva": 2}, "ton": [Color("b09a7a"), Color("9c8a6c"), Color("c0a884")],
		"cati_ton": [Color("a05e42"), Color("94563e")],
		"zemin": {"kirik_plak": 5, "toprak": 5}, "agac": ["cinar", "dut"],
		"esya": {"saman_balyasi": 5, "yalak": 4, "cuval": 3, "el_arabasi": 2, "tavuk": 2, "sepet": 2, "kutuk": 1, "tas_yigini": 2},
		"kir": 0.45, "is": 0.2, "kandil": 0.25, "kisi": {"man": 6, "porter": 3, "child": 2, "woman": 2, "guard": 1}, "kalabalik": 0.8},
	"Philadelphion": {       # yolun çatalı: yıkık tak, boş porfir kaide, küçük han
		"duvar": {"tas_tugla": 5, "moloz": 3, "siva": 2}, "ton": [Color("b8a284"), Color("a38a6e"), Color("c4b290")],
		"cati_ton": [Color("a35a3e"), Color("b0684a")],
		"zemin": {"kirik_plak": 6, "plak": 3, "toprak": 2}, "agac": ["dut", "dut", "incir"],
		"esya": {"cuval": 4, "sandik": 3, "yalak": 3, "fici": 2, "tabure": 2, "bank": 2, "saman_balyasi": 2, "el_arabasi": 2, "tas_yigini": 1},
		"kir": 0.45, "is": 0.3, "kandil": 0.4, "kisi": {"porter": 5, "man": 5, "monk": 2, "woman": 2, "child": 1}, "kalabalik": 0.9},
	"Amastrianon": {         # çamurlu at pazarı: kırık heykel kaideleri, ahşap çit, saman
		"duvar": {"ahsap": 5, "moloz": 4, "siva": 1}, "ton": [Color("8a7258"), Color("9c866a"), Color("7a6650")],
		"cati_ton": [Color("8c5a42"), Color("7e523e")],
		"zemin": {"camur": 7, "toprak": 4, "kirik_plak": 1}, "agac": ["dut", "incir"],
		"esya": {"saman_balyasi": 8, "yalak": 5, "cuval": 3, "el_arabasi": 3, "kutuk": 2, "odun_yigini": 2, "cop": 1},
		"kir": 0.7, "is": 0.3, "kandil": 0.1, "kisi": {"man": 7, "porter": 3, "child": 2, "beggar": 1}, "kalabalik": 0.8},
	"Hipodrom": {            # boş çayır, taşı sökülmüş tribün
		"duvar": {"tas_tugla": 5, "moloz": 3}, "ton": [Color("b89c7c"), Color("a08468")], "cati_ton": [Color("a05a40")],
		"zemin": {"toprak": 8, "kirik_plak": 1}, "agac": ["incir", "dut"],
		"esya": {"tas_yigini": 5, "tugla_yigini": 2, "kutuk": 1}, "kir": 0.4, "is": 0.1, "kandil": 0.0, "kisi": {"child": 5, "man": 3, "woman": 2, "monk": 1}, "kalabalik": 0.7},
	"Büyük Saray harabeleri": {   # terk edilmiş teraslar; taş söken işçi, tek nöbetçi; incir ve sarmaşık
		"duvar": {"moloz": 6, "tas_tugla": 4}, "ton": [Color("a08c70"), Color("8e7a60"), Color("ab8466")],
		"cati_ton": [Color("8c5842"), Color("94624a")],
		"zemin": {"toprak": 7, "kirik_plak": 3}, "agac": ["incir", "incir", "incir", "servi", "defne"],
		"esya": {"tas_yigini": 7, "tugla_yigini": 4, "el_arabasi": 3, "harc_teknesi": 1, "kutuk": 1}, "kilise": {"yikik": 5},
		"kir": 0.6, "is": 0.2, "kandil": 0.0, "kisi": {"worker": 5, "man": 2, "guard": 1, "beggar": 1}, "kalabalik": 0.6},
}
