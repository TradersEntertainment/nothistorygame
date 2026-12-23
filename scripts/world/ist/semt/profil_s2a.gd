extends RefCounted
## S2 Kol A profilleri: eski dünyada oynanan Haliç yerleri, Galata ve kuzey yaka. Sözleşme ve alanlar profil_s2b.gd ile aynı.

const BLAKHERNAI := {                   # bakımsız büyük saray, taş-tuğla şerit, Venedikli arbaletçi, servi
	"duvar": {"tas_tugla": 7, "moloz": 2, "siva": 1},
	"ton": [Color("c0a486"), Color("ae9074"), Color("cdb698")], "cati_ton": [Color("955e48"), Color("84533f")],
	"zemin": {"plak": 6, "kirik_plak": 3, "doseme": 1}, "agac": ["servi", "servi", "servi", "sarmasik"],
	"esya": {"mizraklik": 4, "sancak_diregi": 3, "ok_sandigi": 4, "kalkan_askisi": 3, "mermer_parca": 2, "sutun_govdesi": 1, "mangal": 1},
	"meydan": ["set_sur_onarim_santiyesi", "agac_kumesi", "cesme"], "kilise": {"yikik": 1, "sapel": 1},
	"kir": 0.3, "is": 0.2, "kandil": 0.3, "kisi": {"guard": 8, "porter": 2, "man": 2, "priest": 1},
	"yogunluk": 0.35, "kat": [1, 2]}

const AYVANSARAY := {                   # saray iskelesi: çamur düzlüğü, sur taşı, kayık, saz
	"duvar": {"moloz": 6, "ahsap": 3, "badana": 1},
	"ton": [Color("a69c86"), Color("948a74")], "cati_ton": [Color("885848"), Color("784e40")],
	"zemin": {"camur": 7, "kirik_plak": 2}, "agac": [],
	"esya": {"balik_agi": 3, "baglama_kazigi": 4, "kurek": 3, "halat_rulo": 3, "kayik": 2, "marti": 2, "tas_yigini": 1},
	"meydan": ["set_balikci_iskelesi"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.1, "kandil": 0.15, "kisi": {"fisher": 5, "guard": 3, "porter": 2},
	"yogunluk": 0.35, "kat": [1, 1]}

const PETRION := {                      # iç hisar: bitişik sağlam taş-tuğla ev, düz cadde, asmalı avlu; kimse yok, pencere kapalı
	"duvar": {"tas_tugla": 7, "siva": 3},
	"ton": [Color("c8a88a"), Color("b8947a"), Color("d6bea0")], "cati_ton": [Color("9c5f49"), Color("8b5440")],
	"zemin": {"plak": 8, "doseme": 1}, "agac": ["asma", "asma", "asma"],
	"esya": {"pithos": 4, "ikona_nisi": 4, "saksi": 2, "asma_cardagi": 3, "testi": 2, "bank": 1},
	"meydan": ["kuyu"], "kilise": {"hac": 1},
	"kir": 0.15, "is": 0.05, "kandil": 0.12, "kisi": {"man": 1, "woman": 1},
	"yogunluk": 0.95, "kat": [2, 2]}

const NEORION := {                      # yarı gömülü mermer rıhtım, kum, kalafat, kamış
	"duvar": {"moloz": 6, "tas_tugla": 3, "ahsap": 1},
	"ton": [Color("bcb6a4"), Color("aaa492"), Color("cac4b2")], "cati_ton": [Color("8c5c48"), Color("7c5040")],
	"zemin": {"camur": 4, "kirik_plak": 4, "toprak": 2}, "agac": [],
	"esya": {"kazan": 4, "capa": 4, "tahta_yigini": 5, "halat_rulo": 3, "mermer_parca": 3, "yelken_bezi": 2, "kutuk": 2},
	"meydan": ["tahta_yigini", "kazan"], "kilise": {"sapel": 1},
	"kir": 0.55, "is": 0.35, "kandil": 0.2, "kisi": {"man": 5, "porter": 4, "fisher": 2},
	"yogunluk": 0.3, "kat": [1, 1]}

const PROSPHORION := {                  # otlu eski liman çukuru, iri sur taşı, zincir nöbeti, yaban zeytini
	"duvar": {"moloz": 7, "tas_tugla": 2},
	"ton": [Color("b2a894"), Color("a0967f")], "cati_ton": [Color("8d5b47"), Color("7d5040")],
	"zemin": {"toprak": 6, "kirik_plak": 3}, "agac": ["zeytin", "zeytin", "defne"],
	"esya": {"halat_rulo": 3, "capa": 2, "cikrik_vinc": 2, "ok_sandigi": 3, "mizraklik": 3, "kutuk": 2, "kuru_ot_yigini": 2},
	"meydan": ["mizraklik", "yalak"], "kilise": {"sapel": 1},
	"kir": 0.4, "is": 0.1, "kandil": 0.15, "kisi": {"guard": 7, "man": 2, "porter": 1},
	"yogunluk": 0.2, "kat": [1, 1]}

const GALATA := {                       # dar yüksek İtalyan evi, sivri kemer, bakımlı taş; incir, dut
	"duvar": {"tas_tugla": 5, "siva": 5},
	"ton": [Color("d8c4a4"), Color("c9ad8c"), Color("e4d6bc"), Color("bf9c80")], "cati_ton": [Color("a45f48"), Color("944f3c")],
	"zemin": {"plak": 6, "basamak": 3, "doseme": 1}, "agac": ["incir", "dut", "asma", "servi"],
	"esya": {"camasir_ipi": 3, "sandik": 3, "yun_balyasi": 3, "sarap_fici": 3, "amfora": 2, "saksi": 2, "bank": 1, "kedi": 1},
	"meydan": ["cesme", "tezgah", "terazi"], "kilise": {"tek": 1},
	"kir": 0.12, "is": 0.05, "kandil": 0.6, "kisi": {"man": 6, "woman": 3, "porter": 3, "vendor": 2, "monk": 1},
	"yogunluk": 0.9, "kat": [2, 4]}

const GALATA_ISKELE := {                # ıslak taş rıhtım, halat, balya, hamal, gümrükçü; bitki yok
	"duvar": {"tas_tugla": 6, "moloz": 3, "siva": 1},
	"ton": [Color("c4b496"), Color("b2a084")], "cati_ton": [Color("9a5c46"), Color("8a503d")],
	"zemin": {"plak": 8, "camur": 1}, "agac": [],
	"esya": {"halat_rulo": 5, "yun_balyasi": 5, "sandik_yigini": 4, "fici": 4, "terazi": 2, "palamar_babasi": 2, "marti": 1},
	"meydan": ["sandik_yigini", "cikrik_vinc", "terazi"], "kilise": {"sapel": 1},
	"kir": 0.3, "is": 0.08, "kandil": 0.45, "kisi": {"porter": 7, "man": 4, "vendor": 1},
	"yogunluk": 0.85, "kat": [2, 3]}

const GALATA_SURDIBI := {               # düz gri taş, hendek, nöbetçi, keçi; kapari
	"duvar": {"moloz": 6, "tas_tugla": 3, "siva": 1},
	"ton": [Color("b4ab9a"), Color("a49b8a")], "cati_ton": [Color("92584a"), Color("824c3e")],
	"zemin": {"toprak": 5, "kirik_plak": 3, "plak": 2}, "agac": ["kapari", "incir"],
	"esya": {"keci": 3, "tas_yigini": 3, "mizraklik": 2, "saman_yigini": 2, "ok_sandigi": 2, "fici": 1},
	"meydan": ["mizraklik", "yalak"], "kilise": {"sapel": 1},
	"kir": 0.35, "is": 0.08, "kandil": 0.25, "kisi": {"guard": 5, "man": 2, "woman": 1},
	"yogunluk": 0.5, "kat": [1, 2]}

const PERA_BAG := {                     # taraçalı bağ, kuru taş duvar, kızıl sürülmüş toprak; asma, badem
	"duvar": {"moloz": 8, "siva": 1},
	"ton": [Color("b8a588"), Color("a89478")], "cati_ton": [Color("9a5e46")],
	"zemin": {"toprak": 9}, "agac": ["asma", "asma", "badem", "zeytin"],
	"esya": {"uzum_teknesi": 3, "sepet": 4, "asma_cardagi": 3, "kazma_kurek": 2, "tas_yigini": 3, "esek": 1},
	"meydan": ["kuyu"], "kilise": {"sapel": 1},
	"kir": 0.3, "is": 0.0, "kandil": 0.08, "kisi": {"man": 4, "woman": 2, "child": 1},
	"yogunluk": 0.08, "kat": [1, 1]}

const KASIMPASA := {                    # karada kadırga ormanı, krem çadır, talaş ve yağ; söğüt, kesik kütük
	"duvar": {"moloz": 5, "ahsap": 4},
	"ton": [Color("b0a288"), Color("9c8e74")], "cati_ton": [Color("8c5844"), Color("7c4e3c")],
	"zemin": {"camur": 6, "toprak": 3}, "agac": ["kutuk", "kutuk", "dut"],
	"esya": {"tahta_yigini": 6, "kutuk": 5, "kazan_yag": 3, "halat_rulo": 3, "okuz": 3, "kagni": 2, "ordu_cadiri": 2, "gulle_yigini": 2},
	"meydan": ["tahta_yigini", "kagni"], "kilise": {"sapel": 1},
	"kir": 0.7, "is": 0.2, "kandil": 0.15, "kisi": {"man": 5, "porter": 5, "guard": 3},
	"yogunluk": 0.25, "kat": [1, 1]}

const HASKOY := {                       # fıçı dağları, köprü başı, alçak kerpiç-taş ev; dut, kamış
	"duvar": {"moloz": 5, "siva": 4, "ahsap": 1},
	"ton": [Color("c2a884"), Color("b0946f"), Color("d0ba98")], "cati_ton": [Color("965c46"), Color("86513d")],
	"zemin": {"camur": 5, "toprak": 4}, "agac": ["dut", "incir", "dut"],
	"esya": {"fici": 8, "halat_rulo": 4, "tahta_yigini": 4, "balik_agi": 2, "kayik": 1, "kutuk_kutugu": 2},
	"meydan": ["fici", "tahta_yigini", "yalak"], "kilise": {"tek": 1},
	"kir": 0.45, "is": 0.08, "kandil": 0.15, "kisi": {"porter": 5, "fisher": 3, "man": 3},
	"yogunluk": 0.3, "kat": [1, 1]}

const EYUP := {                         # yıkık surlu manastır, otlu mezarlık, pınar; yaşlı çınar, servi; Osmanlı mezar taşı yok
	"duvar": {"tas_tugla": 5, "moloz": 5},
	"ton": [Color("b89c80"), Color("a78a70")], "cati_ton": [Color("8f5a46"), Color("7e4f3e")],
	"zemin": {"toprak": 7, "kirik_plak": 2}, "agac": ["cinar", "servi", "servi", "asma"],
	"esya": {"yikik_duvar": 5, "hacli_tas": 3, "sutun_govdesi": 3, "mermer_parca": 3, "tas_yigini": 2, "yalak": 1},
	"meydan": ["cesme", "agac_kumesi"], "kilise": {"yikik": 1},
	"kir": 0.45, "is": 0.1, "kandil": 0.05, "kisi": {"man": 1},
	"yogunluk": 0.08, "kat": [1, 1]}

const HALIC_UCU := {                    # iki derenin sazlığı, değirmen, çoban; kamış, söğüt
	"duvar": {"moloz": 6, "ahsap": 3},
	"ton": [Color("ae9f84")], "cati_ton": [Color("8c5844")],
	"zemin": {"camur": 6, "toprak": 3}, "agac": ["dut", "cinar"],
	"esya": {"koyun": 5, "at": 2, "balik_agi": 2, "ot_demeti": 3, "degirmen_tasi": 1},
	"meydan": ["yalak"], "kilise": {"sapel": 1},
	"kir": 0.5, "is": 0.0, "kandil": 0.05, "kisi": {"man": 2, "child": 1},
	"yogunluk": 0.04, "kat": [1, 1]}

const P := {
	"Blakhernai": BLAKHERNAI, "Blakherna": BLAKHERNAI, "Ayvansaray": AYVANSARAY, "Petrion": PETRION, "Petra (Fener)": PETRION,
	"Neorion": NEORION, "Amalfi/Pisa iskeleleri": NEORION, "Prosphorion": PROSPHORION,
	"Galata": GALATA, "Galata (Pera)": GALATA, "Galata iskelesi": GALATA_ISKELE, "Galata sur dibi": GALATA_SURDIBI,
	"Pera bağları": PERA_BAG, "Pera tarlaları": PERA_BAG, "Kasımpaşa": KASIMPASA, "Hasköy": HASKOY,
	"Kosmidion (Eyüp)": EYUP, "Eyüp bağları": HALIC_UCU,
}
