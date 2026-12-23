extends RefCounted
## Semt profilleri, S3: Marmara yüzü ve batı tepeleri (okuyan: semt_profil.gd). Alanlar GOREV_S3 "Profil alanları".
## Ad, IstGeo.mahalle()'nin verdiği addır; "X bostanı", "sur dibi (X)" gibi türemiş adlar X'in satırına düşer, kendi satırı
## olan türemiş ad ("Langa bostanı …", "deniz suru dibi") önce kendi satırını bulur.
## duvar/zemin/esya/kisi ağırlıktır (toplamları 1 olmak zorunda değil); esya adları ayrinti_sokak.gd'nin öğeleri.
## yogunluk, kat, tip, yama yalnız --semt-yer ile okunur.
## Marmara deniz suru dibi: türemiş ad "deniz suru dibi (X)" → X satırının "alt"/"deniz_dibi" alanı (kanca sözleşmesi)
const DENIZ_DIBI := {
	"duvar": {"ahsap": 6, "moloz": 4},
	"ton": ["8c7a62", "a08c70", "776a58"], "cati_ton": ["85694a", "7a5a44"],
	"zemin": {"toprak": 6, "camur": 1, "kirik_plak": 1}, "agac": ["incir"],
	"esya": {"balik_agi": 5, "fici": 4, "kurek": 3, "balik_kasasi": 2, "halat_rulo": 2, "ok_sandigi": 1, "kedi": 2},
	"meydan": ["ag_sehpasi", "cekek"], "kilise": {"sapel": 1},
	"kir": 0.6, "is": 0.25, "kandil": 0.15, "kisi": {"fisher": 5, "woman": 2, "child": 1, "patrol": 1}}
## Kara suru dibinin güney parçası: sur dibi (Studios), sur dibi (Psamathia)
const SUR_DIBI := {"duvar": {"ahsap": 5, "moloz": 5}, "ton": ["9a8b6f", "857a64"], "zemin": {"toprak": 8, "camur": 1, "kirik_plak": 1},
	"esya": {"tas_yigini": 4, "gulle": 2, "ok_sandigi": 2, "saman_balyasi": 2, "fici": 1}, "meydan": [], "kilise": {}, "kir": 0.7, "is": 0.3, "kandil": 0.1,
	"kisi": {"patrol": 4, "porter": 3, "monk": 2, "woman": 1}}

const P := {
	# ortak satır: her deniz suru dibinin eşya, zemin, kişi ve meydanı (semt_profil.gd DENIZ_ALANLARI); S1 ve S2 semtlerine de uygulanır
	"deniz suru dibi": DENIZ_DIBI,
	# Hipodrom'un kavisli ucunun dibi: tuğla kemer gözlerine yerleşmiş ahır ve atölye, dik basamaklı sokak
	"Sfendone": {
		"duvar": {"tas_tugla": 5, "moloz": 3, "siva": 1, "ahsap": 1},
		"ton": ["b5866a", "a8745a", "c2a184", "9c8068"], "cati_ton": ["9c4f36", "8a4a36", "a85c40"],
		"zemin": {"basamak": 4, "kirik_plak": 3, "toprak": 2, "doseme": 1},
		"agac": ["incir", "incir", "dut"],
		"esya": {"el_arabasi": 5, "saman_balyasi": 4, "odun_yigini": 2, "tugla_yigini": 3, "fici": 2, "kutuk_kutugu": 2, "sepet": 1, "kedi": 1},
		"meydan": ["nalbant", "yalak", "kuyu"], "kilise": {"hac": 2, "tek": 1, "yikik": 1, "sapel": 1},
		"kir": 0.55, "is": 0.5, "kandil": 0.4, "kisi": {"man": 4, "porter": 4, "woman": 2, "child": 1},
		"yogunluk": 0.75, "yama": {"harabe": 1}},
	# İmparator kıyısı: soluk mermer, yıkık; ev yok denecek kadar az
	"Bukoleon": {
		"duvar": {"moloz": 4, "tas_tugla": 4, "badana": 1},
		"ton": ["d6cebc", "c9bfaa", "b8ad98"], "cati_ton": ["8f5a44", "7d5344"],
		"zemin": {"kirik_plak": 6, "plak": 2, "toprak": 2},
		"agac": ["incir", "defne"],
		"esya": {"tas_yigini": 5, "balik_agi": 1, "kurek": 1, "fici": 1, "kedi": 1},
		"meydan": ["devrik_sutun", "kuyu"], "kilise": {"yikik": 3, "sapel": 1},
		"kir": 0.6, "is": 0.2, "kandil": 0.08, "kisi": {"patrol": 2, "fisher": 2, "man": 1},
		"yogunluk": 0.1, "yama": {"harabe": 3}},
	# Yarı dolmuş havuz, alçak evler, küçük deniz kapısı
	"Hormisdas": {
		"alt": {"deniz_dibi": DENIZ_DIBI},
		"duvar": {"siva": 4, "moloz": 3, "ahsap": 3, "badana": 1},
		"ton": ["c7b79a", "b7a78c", "a9a08a", "bfae97"], "cati_ton": ["8d5842", "7c5a48", "94644a"],
		"zemin": {"camur": 4, "toprak": 4, "kirik_plak": 2},
		"agac": ["incir", "defne"],
		"esya": {"balik_agi": 5, "balik_kasasi": 3, "kurek": 3, "halat_rulo": 2, "sepet": 2, "yelken_bezi": 1, "kedi": 2},
		"meydan": ["ag_sehpasi", "balik_kurutma", "kuyu"], "kilise": {"tek": 2, "sapel": 2, "yikik": 1},
		"kir": 0.6, "is": 0.25, "kandil": 0.25, "kisi": {"fisher": 5, "woman": 2, "child": 2, "man": 1},
		"yogunluk": 0.55, "kat": {"1": 7, "2": 3}},
	# Kadırga limanı: kürekçi evleri, tersane sundurması, kereste ve zift. Bitki yok (agac boş = ağaç konmaz)
	"Kontoskalion": {
		"alt": {"deniz_dibi": DENIZ_DIBI},
		"duvar": {"ahsap": 5, "moloz": 3, "tas_tugla": 2, "siva": 1},
		"ton": ["8f7458", "7d6650", "a08a6c", "94826a"], "cati_ton": ["7a4a38", "6d4636", "85523c"],
		"zemin": {"toprak": 4, "camur": 3, "kirik_plak": 2, "doseme": 1},
		"agac": [],
		"esya": {"halat_rulo": 5, "kurek": 4, "odun_yigini": 4, "yelken_bezi": 3, "fici": 4, "balik_kasasi": 1, "kutuk_kutugu": 2, "sandik": 1},
		"meydan": ["kalas_istifi", "zift_kazani", "gemi_iskeleti"], "kilise": {"hac": 1, "tek": 2, "sapel": 1},
		"kir": 0.7, "is": 0.8, "kandil": 0.45, "kisi": {"porter": 5, "fisher": 3, "man": 4, "patrol": 1},
		"yogunluk": 0.85},
	"Kontoskalion limanı": {
		"duvar": {"ahsap": 6, "moloz": 3, "tas_tugla": 1},
		"ton": ["8f7458", "7d6650", "94826a"], "cati_ton": ["7a4a38", "6d4636"],
		"zemin": {"toprak": 4, "camur": 4, "kirik_plak": 2}, "agac": [],
		"esya": {"halat_rulo": 5, "kurek": 4, "odun_yigini": 4, "yelken_bezi": 3, "fici": 4, "kutuk_kutugu": 2},
		"meydan": ["kalas_istifi", "zift_kazani", "gemi_iskeleti"],
		"kir": 0.7, "is": 0.85, "kandil": 0.45, "kisi": {"porter": 5, "fisher": 3, "man": 3, "patrol": 1}},
	# Debbağ ve boyacılar: ıslak taş, renkli su izi, ipte kumaş, gergide deri; arada boş kalmış avlular
	"Vlanga": {
		"alt": {"deniz_dibi": DENIZ_DIBI},
		"duvar": {"siva": 4, "ahsap": 3, "moloz": 3, "badana": 1},
		"ton": ["b99a78", "a98c72", "c4a88a", "9d8a78"], "cati_ton": ["94523a", "a05c42", "7f4e3c"],
		"zemin": {"camur": 3, "doseme": 3, "toprak": 3, "kirik_plak": 2},
		"agac": ["dut", "dut", "incir"],
		"esya": {"kumas_topu": 5, "fici": 4, "pithos": 4, "yun_balyasi": 3, "sepet": 2, "testi": 1, "kedi": 1},
		"meydan": ["boya_kazani", "deri_gergi", "camasir_ipi", "kuyu"], "kilise": {"hac": 2, "tek": 1, "yikik": 1},
		"kir": 0.75, "is": 0.45, "kandil": 0.35, "kisi": {"man": 5, "woman": 4, "porter": 2, "child": 1},
		"yogunluk": 0.6, "yama": {"harabe": 1, "bostan": 1}},
	# Dolmuş liman: dümdüz kara toprak, tarhlar, arklar, su dolabı; tek bekçi kulübesi
	"Langa bostanı (dolmuş Eleutherios limanı)": {
		"duvar": {"ahsap": 5, "moloz": 5}, "ton": ["8a7a62", "9a8a70"], "cati_ton": ["8c7a54", "7f6e4c"],
		"zemin": {"toprak": 6, "camur": 4}, "agac": ["dut", "incir"],
		"esya": {"sepet": 5, "testi": 2, "el_arabasi": 3, "kazma_kurek": 4, "saman_balyasi": 1},
		"meydan": ["su_dolabi", "bekci_atesi"], "kilise": {},
		"kir": 0.5, "is": 0.2, "kandil": 0.1, "kisi": {"man": 5, "woman": 3, "patrol": 1},
		"yogunluk": 0.05, "yama": {"bostan": 1}},
	# Çukurda dere ve taş köprü, harap meydan, tabakhane: ıslak kara toprak
	"Aksaray (Bous)": {
		"alt": {"deniz_dibi": DENIZ_DIBI},
		"duvar": {"moloz": 4, "siva": 4, "tas_tugla": 2, "ahsap": 1},
		"ton": ["a8947a", "94836c", "b8a184", "8d7a66"], "cati_ton": ["8a4e3a", "7b4a3a", "96583e"],
		"zemin": {"camur": 4, "toprak": 4, "kirik_plak": 2},
		"agac": ["dut", "dut", "incir"],
		"esya": {"testi": 4, "fici": 4, "pithos": 3, "yun_balyasi": 2, "tas_yigini": 2, "sepet": 2, "kedi": 1},
		"meydan": ["bos_kaide", "deri_gergi", "yalak", "kuyu"], "kilise": {"tek": 2, "yikik": 2},
		"kir": 0.7, "is": 0.35, "kandil": 0.25, "kisi": {"porter": 4, "man": 4, "woman": 2, "child": 1},
		"yogunluk": 0.45, "kat": {"1": 6, "2": 4}, "yama": {"bostan": 2, "harabe": 1}},
	# Çıplak sırt, dev sütun, omca sıraları ve badem: ev bir iki bağ evidir
	"Xerolophos": {
		"alt": {"deniz_dibi": DENIZ_DIBI},
		"duvar": {"moloz": 6, "siva": 2, "badana": 2},
		"ton": ["d2c3a2", "c8b896", "ddd0b4"], "cati_ton": ["b0704c", "a56a48", "bb7e58"],
		"zemin": {"toprak": 8, "kirik_plak": 1},
		"agac": ["badem", "badem", "zeytin"],
		"esya": {"sepet": 5, "kazma_kurek": 3, "testi": 3, "saman_balyasi": 2, "pithos": 3, "tas_yigini": 2},
		"meydan": ["kuru_duvar", "kuyu"], "kilise": {"sapel": 3, "yikik": 1},
		"kir": 0.3, "is": 0.1, "kandil": 0.12, "kisi": {"man": 4, "woman": 2, "monk": 1},
		"yogunluk": 0.18, "kat": {"1": 8, "2": 2}, "yama": {"bag": 4, "bostan": 1}},
	# Gömülü kare bahçe: almaşık duvar, sebze tarhı, su dolabı
	"Mokios sarnıcı (bostan)": {
		"duvar": {"tas_tugla": 7, "moloz": 3}, "ton": ["b8876a", "c9b898", "a87a60"], "cati_ton": ["96583e", "8a5440"],
		"zemin": {"toprak": 7, "basamak": 2}, "agac": ["incir", "incir", "nar"],
		"esya": {"sepet": 5, "kazma_kurek": 4, "testi": 3, "el_arabasi": 1},
		"meydan": ["su_dolabi", "kuyu"], "kilise": {"yikik": 1},
		"kir": 0.45, "is": 0.1, "kandil": 0.08, "kisi": {"man": 4, "woman": 2},
		"yama": {"bostan": 1}},
	# Servili manastır tepeleri: servi öbeği, mezarlık, altı on evlik köy, çiçekli erik ve badem
	"Kyparission": {
		"duvar": {"moloz": 6, "badana": 2, "siva": 2},
		"ton": ["cdc2ae", "bfb49e", "d8cfbd"], "cati_ton": ["a4634a", "96604a", "8d5a46"],
		"zemin": {"toprak": 7, "kirik_plak": 1},
		"agac": ["servi", "servi", "servi", "erik", "badem"],
		"esya": {"ari_kovani": 4, "odun_yigini": 3, "saman_balyasi": 2, "tavuk": 3, "sepet": 2, "testi": 1},
		"meydan": ["mezarlik", "kuyu", "agac_kumesi"], "kilise": {"tek": 3, "sapel": 3, "hac": 1},
		"kir": 0.25, "is": 0.1, "kandil": 0.12, "kisi": {"monk": 6, "woman": 2, "man": 2},
		"yogunluk": 0.2, "kat": {"1": 8, "2": 2}, "yama": {"meyve": 3, "mezarlik": 2, "bostan": 1}},
	# Denize inen bağ yamacı, balıkçı kulübeleri, ağ ve kurutulan balık
	"Psamathia": {
		"alt": {"deniz_dibi": DENIZ_DIBI, "sur_dibi": SUR_DIBI},
		"duvar": {"ahsap": 6, "badana": 2, "moloz": 2},
		"ton": ["9a8468", "87735a", "b7a284", "7e6f5c"], "cati_ton": ["8f6a48", "9b5f42", "7f6448"],
		"zemin": {"toprak": 6, "camur": 1, "basamak": 1},
		"agac": ["nar", "asma", "incir"],
		"esya": {"balik_agi": 6, "balik_kasasi": 4, "kurek": 3, "sepet": 3, "halat_rulo": 1, "tavuk": 2, "kedi": 2},
		"meydan": ["ag_sehpasi", "balik_kurutma", "cekek"], "kilise": {"hac": 2, "tek": 1, "sapel": 1},
		"kir": 0.45, "is": 0.2, "kandil": 0.2, "kisi": {"fisher": 6, "woman": 3, "child": 2, "monk": 1},
		"yogunluk": 0.25, "kat": {"1": 8, "2": 2}, "yama": {"bag": 4}},
	# Yüksek avlu duvarı ardında uzun kiremitli bazilika, hücre dizisi, sıra sıra manastır bahçesi
	"Studios": {
		"alt": {"deniz_dibi": DENIZ_DIBI, "sur_dibi": SUR_DIBI},
		"duvar": {"tas_tugla": 5, "badana": 4, "moloz": 1},
		"ton": ["d9cdb6", "cdb79a", "c4a084"], "cati_ton": ["b4603f", "a85a3e", "bd6b48"],
		"zemin": {"doseme": 4, "toprak": 4, "kirik_plak": 2},
		"agac": ["zeytin", "zeytin", "servi"],
		"esya": {"ari_kovani": 3, "sepet": 4, "testi": 3, "saksi": 2, "kazma_kurek": 2, "odun_yigini": 1},
		"meydan": ["simandron", "manastir_bahcesi", "kuyu"], "kilise": {"hac": 1, "sapel": 2},
		"kir": 0.25, "is": 0.1, "kandil": 0.22, "kisi": {"monk": 8, "priest": 2, "man": 1},
		"yogunluk": 0.25, "yama": {"meyve": 2, "bostan": 3}},
	# Deniz surunun dibi: yaslanmış kulübe, kum, ağ kurutan aile; kara surunun gülle ve gabyonu burada yok
	# --- Mese'nin güneybatı kolu ve Altın Kapı: adlar geo.gd _mese_ad ve MAH_AD'dan (kanca-1b)
	"Mese güneybatı kolu": {
		"duvar": {"moloz": 8, "siva": 2}, "ton": ["c4b698", "b5a88c"], "cati_ton": ["9c6248", "8d5c46"],
		"zemin": {"toprak": 7, "kirik_plak": 3}, "agac": ["dut", "asma"],
		"esya": {"saman_balyasi": 2, "el_arabasi": 3, "sepet": 1, "tas_yigini": 2},
		"meydan": ["yikik_kemer", "yalak"], "kilise": {"yikik": 1, "sapel": 1},
		"kir": 0.4, "is": 0.1, "kandil": 0.1, "kisi": {"man": 3, "monk": 2, "porter": 1},
		"yogunluk": 0.12, "kat": {"1": 8, "2": 2}, "yama": {"bag": 3, "bostan": 2}},
	"Altın Kapı bostanları": {
		"duvar": {"moloz": 1}, "ton": ["d8d0c0"], "cati_ton": ["9c6248"],
		"zemin": {"toprak": 8, "kirik_plak": 2}, "agac": ["servi"],
		"esya": {"sepet": 4, "kazma_kurek": 3, "el_arabasi": 2}, "meydan": ["su_dolabi"], "kilise": {},
		"kir": 0.3, "is": 0.05, "kandil": 0.03, "kisi": {"man": 3, "monk": 1},
		"yogunluk": 0.03, "yama": {"bostan": 5}},
}
