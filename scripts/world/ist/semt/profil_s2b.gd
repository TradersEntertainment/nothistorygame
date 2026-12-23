extends RefCounted
## S2 Kol B profilleri: suru içi Haliç kıyısı ve tepeler. Sözleşme: docs/_kanit_semt/s2/GOREV_S2.md (kanca-1, profil alanları).
## Okuyan: semt_profil.gd. Anahtarlar MAH_AD'ın yeni adları; bugünkü adlar (Fener, Kariye …) aynı satıra bağlanır ki ad düzeltmesinden
## önce de sonra da aynı görünüş çıksın. Eşya adları ayrinti.gd'nin, ağaç adları bitki.gd'nin (kitteki eş adları) adlarıdır.

const KALIGARIA := {                    # ayakkabıcılar; Tekfur sokağın ucunda; lağım ağzı, toprak yığını; bitki yok
	"duvar": {"moloz": 5, "ahsap": 4, "tas_tugla": 1},
	"ton": [Color("b9a68c"), Color("a8957c"), Color("c4b298"), Color("94826c")], "cati_ton": [Color("9c6248"), Color("8a5842")],
	"zemin": {"basamak": 4, "kirik_plak": 3, "toprak": 3}, "agac": [],
	"esya": {"deri_gerdirme": 5, "kutuk_kutugu": 3, "tabure": 3, "toprak_yigini": 4, "tahta_yigini": 3, "fici_toprak": 2, "kazma_kurek": 2, "su_kovasi": 1},
	"meydan": ["set_sur_onarim_santiyesi", "kuyu"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.35, "kandil": 0.25, "kisi": {"man": 5, "porter": 3, "woman": 2, "guard": 3},
	"yogunluk": 0.55, "kat": [1, 2]}

const KHORA := {                        # kır içinde küçük kubbeli kilise; badem çiçeği, bostan, mülteci bezliği
	"duvar": {"moloz": 6, "badana": 1, "ahsap": 1},
	"ton": [Color("c2b194"), Color("b09c7e"), Color("cfc0a4")], "cati_ton": [Color("a06a4c"), Color("8f6046")],
	"zemin": {"toprak": 7, "kirik_plak": 1, "doseme": 1}, "agac": ["badem", "badem", "servi", "incir", "erik"],
	"esya": {"cit": 3, "tavuk": 3, "saman_yigini": 2, "kumes": 1, "pithos": 2, "multeci_cadiri": 3, "gulle_yigini": 1, "ikon_sehpasi": 1},
	"meydan": ["set_ayin_alayi", "set_multeci_cadirlari", "set_bostan_kosesi"], "kilise": {"sapel": 2, "tek": 1},
	"kir": 0.45, "is": 0.1, "kandil": 0.15, "kisi": {"monk": 5, "priest": 2, "woman": 3, "child": 2, "guard": 2},
	"yogunluk": 0.25, "kat": [1, 1]}

const PETRA := {                        # kaya sırt, manastırın uzun duvarı, setlerde bağ ve badem
	"duvar": {"moloz": 5, "tas_tugla": 3, "siva": 1},
	"ton": [Color("b4a994"), Color("a49a86"), Color("c0b6a0")], "cati_ton": [Color("98604a"), Color("87553f")],
	"zemin": {"basamak": 4, "plak": 1, "toprak": 4}, "agac": ["asma", "badem", "asma", "servi"],
	"esya": {"asma_cardagi": 3, "tas_yigini": 3, "sepet": 2, "tas_oturak": 2, "testi": 2, "uzum_teknesi": 1, "tas_havan": 1},
	"meydan": ["set_manastir_avlusu", "kuyu"], "kilise": {"hac": 1, "sapel": 1},
	"kir": 0.35, "is": 0.1, "kandil": 0.2, "kisi": {"monk": 5, "man": 2, "woman": 2, "porter": 1},
	"yogunluk": 0.4, "kat": [1, 2]}

const PAMMAKARISTOS := {                # işleyen kadınlar manastırı: badana hücreler, süslü tuğla, kovan, yedek askerin atları
	"duvar": {"badana": 5, "tas_tugla": 4, "siva": 1},
	"ton": [Color("ece4d2"), Color("e2d8c2"), Color("d8ccb4")], "cati_ton": [Color("a8644a"), Color("98583f")],
	"zemin": {"plak": 5, "doseme": 3, "toprak": 2}, "agac": ["asma", "erik", "asma", "servi"],
	"esya": {"ari_kovani": 5, "saksi": 3, "cicek_tarhasi": 2, "testi": 2, "at": 2, "saman_balyasi": 2, "yalak": 2, "bank": 1},
	"meydan": ["set_manastir_avlusu", "yalak", "mumcu"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.12, "is": 0.05, "kandil": 0.4, "kisi": {"woman": 6, "monk": 2, "guard": 3, "man": 1},
	"yogunluk": 0.45, "kat": [1, 2]}

const BALAT := {                        # badanalı tek kat balıkçı evi, çamur, damda ağ; bitki yok
	"duvar": {"badana": 7, "ahsap": 2, "moloz": 1},
	"ton": [Color("e6e0d0"), Color("dad2be"), Color("cfc8b6")], "cati_ton": [Color("94604a"), Color("7e5442")],
	"zemin": {"camur": 6, "kirik_plak": 2, "toprak": 1}, "agac": [],
	"esya": {"balik_agi": 5, "ag_sehpasi": 4, "fici": 4, "balik_kasasi": 3, "balik_kurutma": 3, "kurek": 2, "halat_rulo": 2, "marti": 1},
	"meydan": ["set_balikci_iskelesi", "ag_sehpasi"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.15, "kandil": 0.2, "kisi": {"fisher": 6, "porter": 2, "woman": 2, "child": 1},
	"yogunluk": 0.7, "kat": [1, 1]}

const PHANARION := {                    # ahşap çıkmalar birbirine değer, dar basamak; kayıkçı; sarmaşık
	"duvar": {"ahsap": 7, "tas_tugla": 2, "siva": 1},
	"ton": [Color("8c6e52"), Color("a08466"), Color("756050"), Color("b09a7c")], "cati_ton": [Color("8e5a46"), Color("7c4f3e")],
	"zemin": {"basamak": 6, "plak": 2, "kirik_plak": 1}, "agac": ["sarmasik", "sarmasik", "incir"],
	"esya": {"balik_agi": 3, "kurek": 4, "halat_rulo": 3, "sepet": 2, "tabure": 2, "camasir_ipi": 2, "capa": 1, "kedi": 1},
	"meydan": ["set_balikci_iskelesi", "cesme"], "kilise": {"tek": 1},
	"kir": 0.3, "is": 0.2, "kandil": 0.45, "kisi": {"fisher": 5, "man": 3, "woman": 3, "porter": 1},
	"yogunluk": 0.9, "kat": [2, 3]}

const AYAKAPI := {                      # sıvalı ev, düz yokuş, şifa bekleyenler ve mumcu; gül, çınar
	"duvar": {"siva": 7, "tas_tugla": 2, "ahsap": 1},
	"ton": [Color("d9bd9a"), Color("cfa98a"), Color("e0ccac"), Color("c79f84")], "cati_ton": [Color("a4634a"), Color("935a44")],
	"zemin": {"plak": 6, "basamak": 2, "doseme": 1}, "agac": ["gul", "cinar", "gul"],
	"esya": {"mum_sehpasi": 5, "saksi": 4, "bank": 3, "yer_yatagi": 2, "ikona_nisi": 2, "cicekli_pencere": 2, "testi": 1},
	"meydan": ["mumcu", "set_ayin_alayi", "cesme"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.2, "is": 0.12, "kandil": 0.5, "kisi": {"woman": 5, "priest": 2, "man": 3, "child": 2, "monk": 1},
	"yogunluk": 0.75, "kat": [2, 2]}

const ASPAR := {                        # kare çukur, çiçekli meyve, harap konak duvarı, koyun
	"duvar": {"moloz": 6, "tas_tugla": 2, "ahsap": 1},
	"ton": [Color("b6a78c"), Color("a6967c")], "cati_ton": [Color("94604a"), Color("84543e")],
	"zemin": {"toprak": 8, "kirik_plak": 1}, "agac": ["erik", "kiraz", "ayva", "badem", "cinar"],
	"esya": {"koyun": 4, "yikik_duvar": 3, "sepet": 3, "saman_yigini": 2, "el_arabasi": 1, "su_dolabi": 1, "kutuk": 1},
	"meydan": ["set_bostan_kosesi", "yalak"], "kilise": {"yikik": 1},
	"kir": 0.45, "is": 0.05, "kandil": 0.1, "kisi": {"man": 4, "woman": 2, "child": 1},
	"yogunluk": 0.2, "kat": [1, 1]}

const AETIOS := {                       # uzun derin çukur, almaşık duvar, kamış ve su birikintisi
	"duvar": {"tas_tugla": 6, "moloz": 3},
	"ton": [Color("b8a084"), Color("a88f74")], "cati_ton": [Color("8f5c46")],
	"zemin": {"toprak": 7, "camur": 2}, "agac": ["incir", "sarmasik", "incir"],
	"esya": {"koyun": 5, "yalak": 2, "saman_yigini": 2, "ot_demeti": 2, "cit": 2, "su_birikintisi": 1},
	"meydan": ["set_bostan_kosesi"], "kilise": {"sapel": 1},
	"kir": 0.55, "is": 0.05, "kandil": 0.08, "kisi": {"man": 4, "child": 2, "monk": 1},
	"yogunluk": 0.15, "kat": [1, 1]}

const PLATEA := {                       # düz geniş kıyı, kıyıya paralel ahşap ev, fıçıcı, dut
	"duvar": {"ahsap": 7, "siva": 2, "moloz": 1},
	"ton": [Color("a68a68"), Color("8f7658"), Color("bca384")], "cati_ton": [Color("966048"), Color("84543f")],
	"zemin": {"toprak": 7, "doseme": 1, "camur": 1}, "agac": ["dut", "dut", "incir"],
	"esya": {"fici": 6, "tahta_yigini": 4, "kutuk_kutugu": 3, "el_arabasi": 2, "mizraklik": 2, "nobetci_kulubesi": 1, "odun_yigini": 1},
	"meydan": ["fici", "tahta_yigini", "kuyu"], "kilise": {"tek": 1},
	"kir": 0.35, "is": 0.15, "kandil": 0.25, "kisi": {"man": 5, "guard": 3, "porter": 2, "woman": 1},
	"yogunluk": 0.6, "kat": [2, 2]}

const ZEUGMA := {                       # küçük koy, tomruk salı, kantar, ahır; çamur ve saman
	"duvar": {"ahsap": 5, "moloz": 3, "tas_tugla": 2},
	"ton": [Color("97805f"), Color("836c50"), Color("b0a086")], "cati_ton": [Color("8a5842"), Color("7a4e3b")],
	"zemin": {"camur": 6, "toprak": 3, "kirik_plak": 1}, "agac": [],
	"esya": {"tahta_yigini": 5, "kutuk": 4, "cuval_yigini": 3, "okuz": 2, "esek": 2, "saman_balyasi": 4, "kagni": 2, "terazi": 1, "yalak": 2},
	"meydan": ["kagni", "cuval_yigini", "yalak"], "kilise": {"sapel": 1},
	"kir": 0.65, "is": 0.15, "kandil": 0.2, "kisi": {"porter": 6, "man": 4, "woman": 1},
	"yogunluk": 0.6, "kat": [1, 2]}

const ZEYREK := {                       # koyu kırmızı tuğla, basamaklı yokuş, keşiş ve kalabalık, çınar
	"duvar": {"tas_tugla": 8, "siva": 1, "ahsap": 1},
	"ton": [Color("a2604a"), Color("8e5442"), Color("b47258")], "cati_ton": [Color("8c5440"), Color("7b4a39")],
	"zemin": {"basamak": 6, "plak": 3, "doseme": 1}, "agac": ["cinar", "cinar", "servi"],
	"esya": {"bank": 3, "testi": 2, "mum_sehpasi": 2, "tas_oturak": 2, "yer_yatagi": 1, "masa": 1, "sepet": 1},
	"meydan": ["set_manastir_avlusu", "agac_kumesi", "cesme"], "kilise": {"hac": 1, "tek": 1},
	"kir": 0.2, "is": 0.12, "kandil": 0.45, "kisi": {"monk": 7, "man": 4, "woman": 2, "priest": 2},
	"yogunluk": 0.65, "kat": [2, 3]}

const HAVARIYUN := {                    # devşirme mermer, kırık geniş döşeme, servi
	"duvar": {"tas_tugla": 5, "moloz": 3, "siva": 1},
	"ton": [Color("cfc6b2"), Color("bdb29c"), Color("dcd4c2")], "cati_ton": [Color("9a624a"), Color("88563f")],
	"zemin": {"kirik_plak": 7, "plak": 2, "toprak": 2}, "agac": ["servi", "servi", "servi", "cinar"],
	"esya": {"mermer_parca": 5, "sutun_govdesi": 4, "sutun_baslik": 3, "lahit": 3, "mizraklik": 2, "bank": 1, "at": 1},
	"meydan": ["sutun_govdesi", "agac_kumesi", "mumcu"], "kilise": {"yikik": 1, "tek": 1},
	"kir": 0.3, "is": 0.08, "kandil": 0.2, "kisi": {"guard": 5, "monk": 3, "man": 2, "woman": 2},
	"yogunluk": 0.35, "kat": [1, 2]}

const VEFA := {                         # kemer gözüne yaslanmış nemli moloz ev, yalak, çamaşırcı; incir, sarmaşık
	"duvar": {"moloz": 7, "ahsap": 2, "tas_tugla": 1},
	"ton": [Color("9c9680"), Color("8b8772"), Color("aca48c")], "cati_ton": [Color("84584a"), Color("745046")],
	"zemin": {"plak": 4, "kirik_plak": 3, "camur": 2}, "agac": ["incir", "sarmasik", "incir"],
	"esya": {"yalak": 5, "camasir_ipi": 4, "su_kovasi": 3, "mum_sehpasi": 3, "masa": 2, "tas_havuz": 1, "testi": 2},
	"meydan": ["yalak", "cesme", "mumcu"], "kilise": {"tek": 1, "sapel": 1},
	"kir": 0.5, "is": 0.2, "kandil": 0.35, "kisi": {"woman": 5, "man": 3, "monk": 1, "child": 2},
	"yogunluk": 0.8, "kat": [1, 2]}

const MESE_KUZEY := {                   # geniş boş tören yolu, bostan duvarı, devrik sütun, kapalı dükkân
	"duvar": {"tas_tugla": 4, "moloz": 4, "siva": 2},
	"ton": [Color("c4b59a"), Color("b3a388")], "cati_ton": [Color("98614a"), Color("88563f")],
	"zemin": {"plak": 5, "kirik_plak": 3, "toprak": 3}, "agac": ["servi"],
	"esya": {"sutun_govdesi": 4, "tezgah_kepengi": 3, "gulle_yigini": 3, "kagni": 3, "esek": 2, "yikik_duvar": 2, "ikona_nisi": 1},
	"meydan": ["sutun_govdesi", "kagni", "kuyu"], "kilise": {"sapel": 1},
	"kir": 0.4, "is": 0.08, "kandil": 0.15, "kisi": {"porter": 5, "guard": 4, "man": 3, "woman": 1},
	"yogunluk": 0.3, "kat": [1, 2]}

const VIGLA := {                        # isli taş, kömür karası, odun istifi, hamal
	"duvar": {"moloz": 6, "tas_tugla": 3, "ahsap": 1},
	"ton": [Color("7e746a"), Color("6e655c"), Color("8f8478")], "cati_ton": [Color("6e4a3e"), Color("604238")],
	"zemin": {"kirik_plak": 4, "camur": 3, "toprak": 2}, "agac": [],
	"esya": {"odun_yigini": 8, "kutuk": 3, "tahta_yigini": 3, "el_arabasi": 2, "esek_semeri": 2, "sepet": 2, "cuval": 2, "esek": 1},
	"meydan": ["odun_yigini", "direk_fener", "kutuk"], "kilise": {"sapel": 1},
	"kir": 0.75, "is": 0.85, "kandil": 0.25, "kisi": {"porter": 7, "guard": 3, "man": 2},
	"yogunluk": 0.65, "kat": [1, 2]}

const VENEDIK := {                      # dar kesme taş cephe, balya ve sandık, silahlı tüccar; avluda tek çınar
	"duvar": {"tas_tugla": 6, "siva": 4},
	"ton": [Color("d6b8a0"), Color("c89c84"), Color("e2d2bc")], "cati_ton": [Color("a65f48"), Color("96543f")],
	"zemin": {"plak": 7, "doseme": 2}, "agac": ["cinar"],
	"esya": {"yun_balyasi": 5, "sandik": 5, "sandik_yigini": 3, "kumas_topu": 3, "fici": 2, "terazi": 2, "kalkan_askisi": 2, "sarap_fici": 1},
	"meydan": ["sandik_yigini", "terazi", "kuyu"], "kilise": {"hac": 1},
	"kir": 0.1, "is": 0.05, "kandil": 0.55, "kisi": {"man": 6, "guard": 4, "porter": 3},
	"yogunluk": 0.85, "kat": [2, 3]}

const PERAMA := {                       # surla su arası dar rıhtım, balık tezgâhı, sarraf, martı
	"duvar": {"moloz": 5, "tas_tugla": 4, "ahsap": 1},
	"ton": [Color("a9a294"), Color("979084"), Color("b9b2a2")], "cati_ton": [Color("8a5a48"), Color("7a4f40")],
	"zemin": {"plak": 7, "camur": 2}, "agac": [],
	"esya": {"balik_kasasi": 6, "tezgah": 4, "terazi": 3, "marti": 3, "kedi": 2, "halat_rulo": 2, "sepet": 3, "su_birikintisi": 2, "kurek": 1},
	"meydan": ["set_balikci_iskelesi", "tezgah", "terazi"], "kilise": {"sapel": 1},
	"kir": 0.45, "is": 0.1, "kandil": 0.35, "kisi": {"fisher": 6, "vendor": 4, "porter": 3, "woman": 2},
	"yogunluk": 0.8, "kat": [2, 2]}

const AMALFI := {                       # beyaz badana, düz dam, dıştan merdiven, küp dizisi; incir
	"duvar": {"badana": 9, "siva": 1},
	"ton": [Color("f2ecdf"), Color("eae2d0"), Color("f6f1e6")], "cati_ton": [Color("ddd4c0"), Color("a8654c")],
	"zemin": {"plak": 5, "kirik_plak": 2, "toprak": 2}, "agac": ["incir", "incir"],
	"esya": {"pithos": 6, "amfora": 4, "testi": 3, "tas_yigini": 2, "saksi": 2, "tabure": 1, "merdiven": 1},
	"meydan": ["pithos", "kuyu"], "kilise": {"sapel": 2},
	"kir": 0.1, "is": 0.03, "kandil": 0.3, "kisi": {"man": 4, "woman": 3, "vendor": 2},
	"yogunluk": 0.5, "kat": [1, 2], "tip": {"teras": 4}}

const PISA := {                         # iki renk taş bandı, kule-ev, yün balyası, boya küpü; servi
	"duvar": {"tas_tugla": 7, "siva": 2, "moloz": 1},
	"ton": [Color("cfc8ba"), Color("b8b2a6"), Color("dcd6c8")], "cati_ton": [Color("9a5c48"), Color("8a503e")],
	"zemin": {"plak": 7, "doseme": 1}, "agac": ["servi", "servi"],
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
