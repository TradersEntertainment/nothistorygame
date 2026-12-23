extends RefCounted
## S2 Kol B profilleri: suru içi Haliç kıyısı ve tepeler. Sözleşme: docs/_kanit_semt/s2/GOREV_S2.md (kanca-1, profil alanları).
## Okuyan: semt_profil.gd. Anahtarlar MAH_AD'ın yeni adları; bugünkü adlar (Fener, Kariye …) aynı satıra bağlanır ki ad düzeltmesinden
## önce de sonra da aynı görünüş çıksın. Eşya adları ayrinti.gd'nin, ağaç adları bitki.gd'nin (kitteki eş adları) adlarıdır.

const KALIGARIA := {                    # ayakkabıcılar; Tekfur sokağın ucunda; lağım ağzı, toprak yığını; bitki yok
	"duvar": {"moloz": 5, "ahsap": 4, "tas_tugla": 1},
	"ton": [Color("beaf92"), Color("b6a68a"), Color("c4b598"), Color("ac9d82")], "cati_ton": [Color("98614a"), Color("8e5b46")],
	"zemin": {"doseme": 5, "basamak": 4, "toprak": 2}, "agac": [],
	"esya": {"deri_gerdirme": 5, "kutuk_kutugu": 3, "tabure": 3, "toprak_yigini": 4, "tahta_yigini": 3, "fici_toprak": 2, "kazma_kurek": 2, "su_kovasi": 1},
	"meydan": ["set_sur_onarim_santiyesi", "kuyu"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.35, "kandil": 0.25, "kisi": {"man": 5, "porter": 3, "woman": 2, "guard": 3},
	"yogunluk": 0.55, "kat": [1, 2]}

const KHORA := {                        # kır içinde küçük kubbeli kilise; badem çiçeği, bostan, mülteci bezliği
	"duvar": {"moloz": 6, "badana": 1, "ahsap": 1},
	"ton": [Color("c3b496"), Color("baaa8a"), Color("cabc9e")], "cati_ton": [Color("9b664c"), Color("916048")],
	"zemin": {"toprak": 6, "doseme": 3}, "agac": ["badem", "badem", "servi", "incir", "erik"],
	"esya": {"cit": 3, "tavuk": 3, "saman_yigini": 2, "kumes": 1, "pithos": 2, "multeci_cadiri": 3, "gulle_yigini": 1, "ikon_sehpasi": 1},
	"meydan": ["set_ayin_alayi", "set_multeci_cadirlari", "set_bostan_kosesi"], "kilise": {"sapel": 2, "tek": 1},
	"kir": 0.45, "is": 0.1, "kandil": 0.15, "kisi": {"monk": 5, "priest": 2, "woman": 3, "child": 2, "guard": 2},
	"yogunluk": 0.25, "kat": [1, 1]}

const PETRA := {                        # kaya sırt, manastırın uzun duvarı, setlerde bağ ve badem
	"duvar": {"moloz": 5, "tas_tugla": 3, "siva": 1},
	"ton": [Color("bcb096"), Color("b4a98e"), Color("c2b79c")], "cati_ton": [Color("96604b"), Color("8c5944")],
	"zemin": {"basamak": 4, "doseme": 3, "toprak": 3}, "agac": ["asma", "badem", "asma", "servi"],
	"esya": {"asma_cardagi": 3, "tas_yigini": 3, "sepet": 2, "tas_oturak": 2, "testi": 2, "uzum_teknesi": 1, "tas_havan": 1},
	"meydan": ["set_manastir_avlusu", "kuyu"], "kilise": {"hac": 1, "sapel": 1},
	"kir": 0.35, "is": 0.1, "kandil": 0.2, "kisi": {"monk": 5, "man": 2, "woman": 2, "porter": 1},
	"yogunluk": 0.4, "kat": [1, 2]}

const PAMMAKARISTOS := {                # işleyen kadınlar manastırı: badana hücreler, süslü tuğla, kovan, yedek askerin atları
	"duvar": {"badana": 5, "tas_tugla": 4, "siva": 1},
	"ton": [Color("d8ceb4"), Color("d3c8ac"), Color("cec2a6")], "cati_ton": [Color("a0624b"), Color("965b44")],
	"zemin": {"plak": 4, "doseme": 4, "toprak": 2}, "agac": ["asma", "erik", "asma", "servi"],
	"esya": {"ari_kovani": 5, "saksi": 3, "cicek_tarhasi": 2, "testi": 2, "at": 2, "saman_balyasi": 2, "yalak": 2, "bank": 1},
	"meydan": ["set_manastir_avlusu", "yalak", "mumcu"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.12, "is": 0.05, "kandil": 0.4, "kisi": {"woman": 6, "monk": 2, "guard": 3, "man": 1},
	"yogunluk": 0.45, "kat": [1, 2]}

const BALAT := {                        # badanalı tek kat balıkçı evi, çamur, damda ağ; bitki yok
	"duvar": {"badana": 7, "ahsap": 2, "moloz": 1},
	"ton": [Color("d5ccb4"), Color("cfc5aa"), Color("cac0a6")], "cati_ton": [Color("94604b"), Color("865946")],
	"zemin": {"camur": 7, "toprak": 2, "doseme": 1}, "agac": [],
	"esya": {"balik_agi": 5, "ag_sehpasi": 4, "fici": 4, "balik_kasasi": 3, "balik_kurutma": 3, "kurek": 2, "halat_rulo": 2, "marti": 1},
	"meydan": ["set_balikci_iskelesi", "ag_sehpasi"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.15, "kandil": 0.2, "kisi": {"fisher": 6, "porter": 2, "woman": 2, "child": 1},
	"yogunluk": 0.7, "kat": [1, 1]}

const PHANARION := {                    # ahşap çıkmalar birbirine değer, dar basamak; kayıkçı; sarmaşık
	"duvar": {"ahsap": 7, "tas_tugla": 2, "siva": 1},
	"ton": [Color("a89374"), Color("b29e7e"), Color("9c8c74"), Color("baa98a")], "cati_ton": [Color("905c48"), Color("855644")],
	"zemin": {"doseme": 5, "basamak": 5}, "agac": ["sarmasik", "sarmasik", "incir"],
	"esya": {"balik_agi": 3, "kurek": 4, "halat_rulo": 3, "sepet": 2, "tabure": 2, "camasir_ipi": 2, "capa": 1, "kedi": 1},
	"meydan": ["set_balikci_iskelesi", "cesme"], "kilise": {"tek": 1},
	"kir": 0.3, "is": 0.2, "kandil": 0.45, "kisi": {"fisher": 5, "man": 3, "woman": 3, "porter": 1},
	"yogunluk": 0.9, "kat": [2, 3]}

const AYAKAPI := {                      # sıvalı ev, düz yokuş, şifa bekleyenler ve mumcu; gül, çınar
	"duvar": {"siva": 7, "tas_tugla": 2, "ahsap": 1},
	"ton": [Color("ceba98"), Color("cab090"), Color("d2c2a2"), Color("c6ac8e")], "cati_ton": [Color("9d624b"), Color("935c47")],
	"zemin": {"plak": 5, "doseme": 4, "toprak": 1}, "agac": ["gul", "cinar", "gul"],
	"esya": {"mum_sehpasi": 5, "saksi": 4, "bank": 3, "yer_yatagi": 2, "ikona_nisi": 2, "cicekli_pencere": 2, "testi": 1},
	"meydan": ["mumcu", "set_ayin_alayi", "cesme"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.2, "is": 0.12, "kandil": 0.5, "kisi": {"woman": 5, "priest": 2, "man": 3, "child": 2, "monk": 1},
	"yogunluk": 0.75, "kat": [2, 2]}

const ASPAR := {                        # kare çukur, çiçekli meyve, harap konak duvarı, koyun
	"duvar": {"moloz": 6, "tas_tugla": 2, "ahsap": 1},
	"ton": [Color("bdb092"), Color("b5a78a")], "cati_ton": [Color("94604b"), Color("8a5944")],
	"zemin": {"toprak": 7, "doseme": 2}, "agac": ["erik", "kiraz", "ayva", "badem", "cinar"],
	"esya": {"koyun": 4, "yikik_duvar": 3, "sepet": 3, "saman_yigini": 2, "el_arabasi": 1, "su_dolabi": 1, "kutuk": 1},
	"meydan": ["set_bostan_kosesi", "yalak"], "kilise": {"yikik": 1},
	"kir": 0.45, "is": 0.05, "kandil": 0.1, "kisi": {"man": 4, "woman": 2, "child": 1},
	"yogunluk": 0.2, "kat": [1, 1]}

const AETIOS := {                       # uzun derin çukur, almaşık duvar, kamış ve su birikintisi
	"duvar": {"tas_tugla": 6, "moloz": 3},
	"ton": [Color("beac8e"), Color("b6a486")], "cati_ton": [Color("915e48")],
	"zemin": {"toprak": 6, "doseme": 2, "camur": 1}, "agac": ["incir", "sarmasik", "incir"],
	"esya": {"koyun": 5, "yalak": 2, "saman_yigini": 2, "ot_demeti": 2, "cit": 2, "su_birikintisi": 1},
	"meydan": ["set_bostan_kosesi"], "kilise": {"sapel": 1},
	"kir": 0.55, "is": 0.05, "kandil": 0.08, "kisi": {"man": 4, "child": 2, "monk": 1},
	"yogunluk": 0.15, "kat": [1, 1]}

const PLATEA := {                       # düz geniş kıyı, kıyıya paralel ahşap ev, fıçıcı, dut
	"duvar": {"ahsap": 7, "siva": 2, "moloz": 1},
	"ton": [Color("b5a180"), Color("aa9778"), Color("c0ae8e")], "cati_ton": [Color("95604a"), Color("8a5944")],
	"zemin": {"toprak": 7, "camur": 2, "doseme": 1}, "agac": ["dut", "dut", "incir"],
	"esya": {"fici": 6, "tahta_yigini": 4, "kutuk_kutugu": 3, "el_arabasi": 2, "mizraklik": 2, "nobetci_kulubesi": 1, "odun_yigini": 1},
	"meydan": ["fici", "tahta_yigini", "kuyu"], "kilise": {"tek": 1},
	"kir": 0.35, "is": 0.15, "kandil": 0.25, "kisi": {"man": 5, "guard": 3, "porter": 2, "woman": 1},
	"yogunluk": 0.6, "kat": [2, 2]}

const ZEUGMA := {                       # küçük koy, tomruk salı, kantar, ahır; çamur ve saman
	"duvar": {"ahsap": 5, "moloz": 3, "tas_tugla": 2},
	"ton": [Color("ae9c7b"), Color("a49274"), Color("baac8e")], "cati_ton": [Color("8e5b46"), Color("845542")],
	"zemin": {"camur": 6, "toprak": 3, "doseme": 1}, "agac": [],
	"esya": {"tahta_yigini": 5, "kutuk": 4, "cuval_yigini": 3, "okuz": 2, "esek": 2, "saman_balyasi": 4, "kagni": 2, "terazi": 1, "yalak": 2},
	"meydan": ["kagni", "cuval_yigini", "yalak"], "kilise": {"sapel": 1},
	"kir": 0.65, "is": 0.15, "kandil": 0.2, "kisi": {"porter": 6, "man": 4, "woman": 1},
	"yogunluk": 0.6, "kat": [1, 2]}

const ZEYREK := {                       # koyu kırmızı tuğla, basamaklı yokuş, keşiş ve kalabalık, çınar
	"duvar": {"tas_tugla": 8, "siva": 1, "ahsap": 1},
	"ton": [Color("b38c70"), Color("a9866c"), Color("bc9578")], "cati_ton": [Color("8f5945"), Color("855341")],
	"zemin": {"doseme": 5, "basamak": 4, "plak": 1}, "agac": ["cinar", "cinar", "servi"],
	"esya": {"bank": 3, "testi": 2, "mum_sehpasi": 2, "tas_oturak": 2, "yer_yatagi": 1, "masa": 1, "sepet": 1},
	"meydan": ["set_manastir_avlusu", "agac_kumesi", "cesme"], "kilise": {"hac": 1, "tek": 1},
	"kir": 0.2, "is": 0.12, "kandil": 0.45, "kisi": {"monk": 7, "man": 4, "woman": 2, "priest": 2},
	"yogunluk": 0.65, "kat": [2, 3]}

const HAVARIYUN := {                    # devşirme mermer, kırık geniş döşeme, servi
	"duvar": {"tas_tugla": 5, "moloz": 3, "siva": 1},
	"ton": [Color("cabfa4"), Color("c0b59a"), Color("d0c6ac")], "cati_ton": [Color("97614b"), Color("8c5a44")],
	"zemin": {"kirik_plak": 7, "plak": 2, "toprak": 2}, "agac": ["servi", "servi", "servi", "cinar"],
	"esya": {"mermer_parca": 5, "sutun_govdesi": 4, "sutun_baslik": 3, "lahit": 3, "mizraklik": 2, "bank": 1, "at": 1},
	"meydan": ["sutun_govdesi", "agac_kumesi", "mumcu"], "kilise": {"yikik": 1, "tek": 1},
	"kir": 0.3, "is": 0.08, "kandil": 0.2, "kisi": {"guard": 5, "monk": 3, "man": 2, "woman": 2},
	"yogunluk": 0.35, "kat": [1, 2]}

const VEFA := {                         # kemer gözüne yaslanmış nemli moloz ev, yalak, çamaşırcı; incir, sarmaşık
	"duvar": {"moloz": 7, "ahsap": 2, "tas_tugla": 1},
	"ton": [Color("b0a78c"), Color("a8a084"), Color("b8ae92")], "cati_ton": [Color("8a5b4b"), Color("805648")],
	"zemin": {"doseme": 6, "camur": 2, "toprak": 2}, "agac": ["incir", "sarmasik", "incir"],
	"esya": {"yalak": 5, "camasir_ipi": 4, "su_kovasi": 3, "mum_sehpasi": 3, "masa": 2, "tas_havuz": 1, "testi": 2},
	"meydan": ["yalak", "cesme", "mumcu"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.5, "is": 0.2, "kandil": 0.35, "kisi": {"woman": 5, "man": 3, "monk": 1, "child": 2},
	"yogunluk": 0.8, "kat": [1, 2]}

const MESE_KUZEY := {                   # geniş boş tören yolu, bostan duvarı, devrik sütun, kapalı dükkân
	"duvar": {"tas_tugla": 4, "moloz": 4, "siva": 2},
	"ton": [Color("c4b698"), Color("bcae90")], "cati_ton": [Color("96614b"), Color("8c5a44")],
	"zemin": {"kirik_plak": 5, "plak": 5, "toprak": 1}, "agac": ["servi"],
	"esya": {"sutun_govdesi": 4, "tezgah_kepengi": 3, "gulle_yigini": 3, "kagni": 3, "esek": 2, "yikik_duvar": 2, "ikona_nisi": 1},
	"meydan": ["sutun_govdesi", "kagni", "kuyu"], "kilise": {"sapel": 1},
	"kir": 0.4, "is": 0.08, "kandil": 0.15, "kisi": {"porter": 5, "guard": 4, "man": 3, "woman": 1},
	"yogunluk": 0.3, "kat": [1, 2]}

const VIGLA := {                        # isli taş, kömür karası, odun istifi, hamal
	"duvar": {"moloz": 6, "tas_tugla": 3, "ahsap": 1},
	"ton": [Color("a19680"), Color("998e7a"), Color("aa9e88")], "cati_ton": [Color("7d5344"), Color("744e40")],
	"zemin": {"camur": 5, "toprak": 3, "doseme": 2}, "agac": [],
	"esya": {"odun_yigini": 8, "kutuk": 3, "tahta_yigini": 3, "el_arabasi": 2, "esek_semeri": 2, "sepet": 2, "cuval": 2, "esek": 1},
	"meydan": ["odun_yigini", "direk_fener", "kutuk"], "kilise": {"sapel": 1},
	"kir": 0.75, "is": 0.85, "kandil": 0.25, "kisi": {"porter": 7, "guard": 3, "man": 2},
	"yogunluk": 0.65, "kat": [1, 2]}

const VENEDIK := {                      # dar kesme taş cephe, balya ve sandık, silahlı tüccar; avluda tek çınar
	"duvar": {"tas_tugla": 6, "siva": 4},
	"ton": [Color("cdb89c"), Color("c6aa8e"), Color("d3c5aa")], "cati_ton": [Color("9e5f4a"), Color("955944")],
	"zemin": {"plak": 7, "doseme": 3}, "agac": ["cinar"],
	"esya": {"yun_balyasi": 5, "sandik": 5, "sandik_yigini": 3, "kumas_topu": 3, "fici": 2, "terazi": 2, "kalkan_askisi": 2, "sarap_fici": 1},
	"meydan": ["sandik_yigini", "terazi", "kuyu"], "kilise": {"hac": 1},
	"kir": 0.1, "is": 0.05, "kandil": 0.55, "kisi": {"man": 6, "guard": 4, "porter": 3},
	"yogunluk": 0.85, "kat": [2, 3]}

const PERAMA := {                       # surla su arası dar rıhtım, balık tezgâhı, sarraf, martı
	"duvar": {"moloz": 5, "tas_tugla": 4, "ahsap": 1},
	"ton": [Color("b6ad96"), Color("aea48e"), Color("beb59c")], "cati_ton": [Color("8e5c4a"), Color("845645")],
	"zemin": {"doseme": 6, "plak": 2, "camur": 2}, "agac": [],
	"esya": {"balik_kasasi": 6, "tezgah": 4, "terazi": 3, "marti": 3, "kedi": 2, "halat_rulo": 2, "sepet": 3, "su_birikintisi": 2, "kurek": 1},
	"meydan": ["set_balikci_iskelesi", "tezgah", "terazi"], "kilise": {"sapel": 1},
	"kir": 0.45, "is": 0.1, "kandil": 0.35, "kisi": {"fisher": 6, "vendor": 4, "porter": 3, "woman": 2},
	"yogunluk": 0.8, "kat": [2, 2]}

const AMALFI := {                       # beyaz badana, düz dam, dıştan merdiven, küp dizisi; incir
	"duvar": {"badana": 9, "siva": 1},
	"ton": [Color("dbd2bb"), Color("d7cdb4"), Color("ddd4be")], "cati_ton": [Color("bfa692"), Color("a0634c")],
	"zemin": {"plak": 5, "doseme": 3, "toprak": 2}, "agac": ["incir", "incir"],
	"esya": {"pithos": 6, "amfora": 4, "testi": 3, "tas_yigini": 2, "saksi": 2, "tabure": 1, "merdiven": 1},
	"meydan": ["pithos", "kuyu"], "kilise": {"sapel": 2},
	"kir": 0.1, "is": 0.03, "kandil": 0.3, "kisi": {"man": 4, "woman": 3, "vendor": 2},
	"yogunluk": 0.5, "kat": [1, 2], "tip": {"teras": 4}}

const PISA := {                         # iki renk taş bandı, kule-ev, yün balyası, boya küpü; servi
	"duvar": {"tas_tugla": 7, "siva": 2, "moloz": 1},
	"ton": [Color("cac0a8"), Color("beb59e"), Color("d0c7b0")], "cati_ton": [Color("975e4a"), Color("8e5644")],
	"zemin": {"plak": 6, "doseme": 4}, "agac": ["servi", "servi"],
	"esya": {"yun_balyasi": 6, "boya_kazani": 3, "boya_askisi": 3, "kumas_topu": 3, "sandik": 2, "masa": 1},
	"meydan": ["set_dokumaci_boyaci", "kuyu"], "kilise": {"tek": 1},
	"kir": 0.15, "is": 0.08, "kandil": 0.4, "kisi": {"man": 5, "porter": 3, "woman": 2},
	"yogunluk": 0.6, "kat": [2, 3], "tip": {"kule": 3}}

const P := {
	"Kaligaria": KALIGARIA, "Khora": KHORA, "Kariye (Khora)": KHORA, "Petra": PETRA, "Pammakaristos": PAMMAKARISTOS, "Fener": PAMMAKARISTOS,
	"Balat": BALAT, "Phanarion": PHANARION, "Ayakapı": AYAKAPI, "Aspar çevresi": ASPAR, "Aspar sarnıcı (bostan)": ASPAR, "Aetios sarnıcı (bostan)": AETIOS,
	"Platea": PLATEA, "Zeugma": ZEUGMA, "Zeugma (Unkapanı)": ZEUGMA, "Pantokrator": ZEYREK, "Havariyun": HAVARIYUN, "Havariyun nekropolü": HAVARIYUN,
	"Havariyun manastırı": HAVARIYUN, "Vefa": VEFA, "Mese kuzey kolu": MESE_KUZEY, "Vigla": VIGLA, "Venedik": VENEDIK, "Venedik mahallesi": VENEDIK,
	"Perama": PERAMA, "Amalfi": AMALFI, "Pisa": PISA,
}
