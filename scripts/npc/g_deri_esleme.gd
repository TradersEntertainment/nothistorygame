extends RefCounted
## G25 eşleme: kişi (Person / Soldier / Hikmet) → kadro modeli (assets/models/g/kadro/<ad>.glb).
## Sıra (G25b): "gderi_tip" metası (kuran dosya kişinin tarafını/dönemini/rolünü bilir) > konuşan metası ("spk") >
## tasarlanmış yüz (Person.face_id) > başlık/kaftan/taraf (genel tip).
## Boş dönüş: model yok, kişi bugünkü yordamsal bebekle kalır (GDeri uyarı satırı yazar; neden "model bekleniyor",
## "model iste" ya da "bilerek"). Tablo elle, karelere bakılarak kuruldu (docs/_kanit_karakter25b/rapor.md). Yanlış
## tarafa/döneme düşen model HATA sayılır: belirsiz kişi kuran dosyada tip metası almadıkça eski bebekte kalır.

const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const KATALOG := "res://assets/models/g/kadro/kadro_katalog.json"

## Adlı konuşanlar: spk → model. Modeli henüz gelmemiş adlılar "" (eski bebek; genel tipe DÜŞMEZ: Hasan sıradan
## yeniçeriyle aynı Soldier.new(...,"bork") ile kurulur, yeniçeri modeli giymemeli).
const SPK_AD := {
	"SPK_EMPEROR": "imparator", "SPK_GIUST": "giustiniani", "SPK_PASHA": "halil", "SPK_HALIL": "halil",
	"SPK_ISIDORE": "isidoros", "SPK_LUTFI": "lutfi", "SPK_NIHAT": "nihat", "SPK_MUFIDE": "saniye",
	"SPK_NOTARAS": "notaras", "SPK_THEODOROS": "theodoros", "SPK_TOLGA": "tolga", "SPK_URBAN": "urban",
	"SPK_ZAGANOS": "zaganos", "SPK_LEON": "leon", "SPK_COWORKER_B": "ece", "SPK_BALTA": "baltaoglu",
	"SPK_BAILO": "minotto", "SPK_AKSEMSEDDIN": "aksemseddin", "SPK_SARUCA": "topcubasi",
	# G25b: ikinci dalga adlılar
	"SPK_FIRUZ": "firuz", "SPK_MANAGER": "mudur", "SPK_AGENCY": "s1977_ferit", "SPK_NEWSAGENT": "s1977_gazeteci", "SPK_KAHVECI": "s1977_kahveci", "SPK_CEMIL": "cemil", "SPK_NECMI": "cayci", "SPK_ZEKI": "kurye",
	"SPK_COWORKER_A": "deniz", "SPK_SEHZADE": "sehzade", "SPK_RADU": "radu",
	# Büro konukları (bureau.gd _FG)
	"SPK_NAPOLEON": "napolyon", "SPK_CLEOPATRA": "kleopatra", "SPK_CAESAR": "sezar", "SPK_LEONARDO": "leonardo",
	"SPK_EINSTEIN": "einstein", "SPK_GENGHIS": "cengiz", "SPK_COLUMBUS": "kolomb", "SPK_SULEYMAN": "kanuni",
	"SPK_GUIDE": "rehber_2187", "SPK_ROBOT": "robot_stajyer", "SPK_ARCHAEOLOGIST": "arkeolog_3024",
	"SPK_MARCOPOLO": "marcopolo", "SPK_GALILEO": "galileo", "SPK_CURIE": "curie", "SPK_MOZART": "mozart",
	"SPK_NASREDDIN": "nasreddin", "SPK_SHAKESPEARE": "shakespeare", "SPK_TESLA": "tesla", "SPK_EDISON": "edison",
	"SPK_NEWTON": "newton", "SPK_SOCRATES": "sokrates", "SPK_DIOGENES": "diyojen", "SPK_EVLIYA": "evliya",
	# Kukuletalı adam (Çandarlı kılık değiştirmiş): kendi modeli (kukuletali; Halil modeli kocaman sarıklı, kılıkla çelişirdi)
	"SPK_CANDARLI": "kukuletali",
	# 0.99.135: "bekleniyor" adlıların modelleri pakette (yeniden çizilenler + yeni dalga)
	"SPK_FATIH": "fatih", "SPK_HASAN": "hasan", "SPK_HUSEYIN": "huseyin", "SPK_NIKO": "niko", "SPK_KADRI": "kadri",
	"SPK_GAGARIN": "gagarin", "SPK_SINAN": "mimarsinan", "SPK_VLAD": "vlad", "SPK_GURANI": "gurani", "SPK_CAVUS": "cavus",
	"SPK_DRIVER": "servis_soforu", "SPK_HUNGARIAN": "macar_elci", "SPK_ENVOY": "vezir",
	# G27: paketin ilk dalgası (wip/gkadro-paket d56a2754; modeller portrait_looks.gd'deki görünüşlerinden çizildi).
	# Galata (10g, 27): balıkçı, şarapçı Spinola, noter, toptancı (ikiz), kaptan Morosini (lacivert, sorguçlu, sakallı:
	# Cenevizli kaptan modeli); brigantin kaptanı ve Trevisano Venedik kaptanı (aynı sahnede iki kaptan ayrı görünsün)
	"SPK_FISHMONGER": "galata_balikci", "SPK_WINE": "galata_sarapci", "SPK_NOTARY": "galata_noter",
	"SPK_DOUBLE": "galata_ikiz", "SPK_CAPTAIN": "latin_kaptan_c", "SPK_BRIG": "latin_kaptan_v", "SPK_TREVISANO": "latin_kaptan_v",
	# Büro (1977) memurları
	"SPK_RIZA": "buro_riza", "SPK_CEMAL": "buro_cemal", "SPK_SABRI": "buro_sabri", "SPK_HATICE": "buro_hatice",
	"SPK_NURAN": "buro_nuran",
	# Hikmet Amca (Person olarak kurulduğu yerlerde de; genç Hikmet "hikmet_genc" tipi metasıyla önce çözülür)
	"SPK_HIKMET": "hikmet",
	# Bizans memuru (kamelaukionlu, sakallı kâtip): saray kâtibi
	"SPK_CLERK": "biz_saray_1",
	# kadro7 (0.99.136): Osmanlı komutanları ve Urban'ın yanındakiler, Büro'nun konukları
	"SPK_KARACA": "karaca_bey", "SPK_GRANT": "grant", "SPK_KASIM": "kasim", "SPK_ISMAIL": "ismail_hamza",
	# kadro8 (0.99.137): Lağımcı Dragan (9, 10l, 21o) ve Novo Brdo'lu madenci (21) kendi modelleriyle
	"SPK_MINER": "dragan", "SPK_NOVOMINER": "novo_madenci",
	# Latin kaptanlar (kadro6): Giacomo Coco Venedikli, Cattaneo Cenevizli
	"SPK_COCO": "latin_kaptan_v", "SPK_CATTANEO": "latin_kaptan_c",
	# 0.99.137: Usta Mahmud (18, 32o), Sorucu Ağa ve Venedikli terzi (10), Ulak (10b), Kaptan Rizzo (33o): kadro9
	"SPK_USTA": "usta_mahmud", "SPK_AGA": "sorucu_aga", "SPK_TAILOR": "venedik_terzi", "SPK_RIDER": "ulak",
	"SPK_RIZZO": "rizzo",
	"SPK_YAKOVOS": "yakovos",
	# 6 ordugâh pazarının tüccarı (keçi, yüzük, mektup işleri; kaftanı o verir): ordu pazarcısı modeli (sahne bütün
	# eski bebeğe dönüyordu: ya hep ya hiç)
	"SPK_MERCHANT": "ordu_pazarci",
	# Büro'nun düşünme köşesi: sade sivil takımlı yetişkin (sahibi 26 Aralık: eski bebek kalmasın, sembol olmasın)
	"SPK_HITLER": "buro_kose",
}
## Modeli olmayan adlıların nedeni (GDERI yok satırı ve rapor). "bekleniyor": sahibi üretiyor; "iste": rapordaki
## "model iste" listesinde; "bilerek": hiç olmayacak.
const SPK_NEDEN := {
}
## Adı olan ama kendi modeli olmayan yan kişiler: giysisi bir genel tipe birebir uyuyorsa o tip (karelerle seçildi).
## Uymayanlar SPK_NEDEN'de "iste" (Latin kaptanlar, kalpaklılar, Büro memurları, 1977 esnafı).
const SPK_TIPI := {
	"SPK_TOWNSMAN": "biz_sivil", "SPK_HERALD": "osm_asker", "SPK_KID": "biz_cocuk", "SPK_CHILD_BYZ": "biz_cocuk", "SPK_EUDOKIA": "biz_kadin", "SPK_WOMAN_BYZ": "biz_kadin",
	"SPK_PODESTA": "ceneviz_tuccar", "SPK_GENOESE": "ceneviz_asker", "SPK_DERVISH": "osm_dervis",
	"SPK_CAMELEER": "osm_deveci", "SPK_DROVER": "osm_deveci", "SPK_PRIEST": "biz_papaz", "SPK_MONK": "biz_kesis",
	"SPK_STREET_MONK": "biz_kesis", "SPK_DULGER": "osm_isci", "SPK_PORTER": "hamal", "SPK_AGENT1": "buro_ajan",
	"SPK_AGENT2": "buro_ajan",
	# Yol karşılaşmasının hattatı ve ikona ressamı eski bebekti
	"SPK_CALLIGRAPHER": "osm_ulema", "SPK_PAINTER": "biz_saray",
}
## Genel konuşanlar: adı olmayan figüran; model tip metasından, SPK_TIPI'nden ya da başlık/taraftan çözülür.
const SPK_GENEL := ["SPK_SOLDIER", "SPK_AZAP", "SPK_AZAPBASI", "SPK_HIZIR_TAG", "SPK_CAVUS", "SPK_JANISSARY",
	"SPK_DEFENDER", "SPK_CITY_GUARD", "SPK_PATROL", "SPK_LOOKOUT", "SPK_GENOESE", "SPK_HERALD", "SPK_VOLUNTEER",
	"SPK_TOWNSMAN", "SPK_WOMAN_BYZ", "SPK_PORTER", "SPK_WORKER", "SPK_SUTLER",
	"SPK_ROWER", "SPK_SAILOR", "SPK_SAILOR2", "SPK_MASON", "SPK_TOPCU", "SPK_PRIEST", "SPK_MONK",
	"SPK_STREET_MONK", "SPK_DERVISH", "SPK_CAMELEER", "SPK_DROVER", "SPK_WITNESS", "SPK_GUARDS",
	"SPK_WOMAN", "SPK_KID", "SPK_CHILD_BYZ"]

## G25b FİGÜRAN TİPLERİ: kuran dosya kişiye set_meta("gderi_tip", "<tip>") yazar (add_child'dan ÖNCE). Değer tip
## anahtarıdır; aday modeller kişinin tohumuyla seçilir. Boş liste: bu tipte model yok ("model iste" listesi; kişi eski
## bebekte kalır ve GDERI yok satırında "tip=<tip> model iste" yazar).
const TIP := {
	# 1453 Bizans
	# kadro8: Bizans sivillerinde çeşit (aynı karede özdeş kopya olmasın: 26 esir kafilesi, 31o kuyruğu, 44b komşular)
	"biz_erkek": ["biz_erkek", "biz_erkek3", "biz_erkek4"], "biz_kadin": ["biz_kadin", "biz_kadin2", "biz_kadin3"],
	"biz_kukuleta": ["biz_erkek2"], "biz_cocuk": ["biz_cocuk"], "madenci": ["novo_madenci"],
	"biz_asker": ["biz_mizrakci", "biz_mizrakci2", "biz_mizrakci", "biz_mizrakci2", "biz_muhafiz", "biz_muhafiz2"],
	"biz_mizrakci": ["biz_mizrakci", "biz_mizrakci2"],
	"biz_okcu": ["biz_okcu", "biz_okcu2"], "biz_muhafiz": ["biz_muhafiz2", "biz_muhafiz"], "biz_papaz": ["biz_papaz"], "biz_kesis": ["biz_kesis"],
	"biz_balikci": ["balikci"], "hamal": ["hamal"], "biz_isci": ["hamal", "biz_erkek"],
	# 1453 Latin
	"ceneviz_asker": ["ceneviz_asker"], "ceneviz_tuccar": ["ceneviz_tuccar"], "venedik_denizci": ["venedik_denizci"],
	# 1453 Osmanlı
	"osm_yeniceri": ["asker_yeniceri", "asker_yeniceri", "asker_yeniceri_mavi", "asker_yeniceri_yesil"], "osm_azap": ["azap3a", "azap3b", "azap3c", "osm_sarikli_er"], "osm_sipahi": ["sipahi"], "osm_isci": ["osmanli_isci"],
	"osm_deveci": ["deveci"], "osm_dervis": ["dervis"], "osm_kadin": ["edirneli_kadin"],
	# Model yok: rapordaki "model iste" listesi
	"osm_vezir": ["vezir", "vezir2"], "osm_ulema": ["osm_ulema"], "osm_esnaf": ["osm_sarikli_sivil"], "osm_cocuk": ["osm_cocuk"],
	"osm_kalpak": ["osm_kalpak"], "biz_saray": ["biz_saray_1", "biz_saray_2"], "latin_kaptan": ["latin_kaptan_c", "latin_kaptan_v"], "kukuletali": ["kukuletali"], "s1977_erkek": ["s1977_erkek", "s1977_genc", "s1977_dayi", "s1977_erkek_b"], "s1977_kadin": ["s1977_kadin", "s1977_teyze", "s1977_kadin_b"], "s1977_cocuk": ["s1977_cocuk"],
	"s2026_erkek": ["s2026_erkek", "s2026_erkek_b", "s2026_erkek_c"], "s2026_kadin": ["s2026_kadin", "s2026_kadin_b"], "buro_memur": ["buro_memur"], "buro_memure": ["buro_memure"], "latin_halk": ["latin_halk_1", "latin_halk_2"], "osm_esir": ["osm_esir"], "hikmet_genc": ["hikmet_genc"],
	# Büro'nun çağ hayaletleri (Romalı, lejyoner, 1920 memuru, astronot...): dönemlerinin modeli yok; Bizans miğferi
	# kuralına düşmesinler (lejyoner "helm" → biz_mizrakci yanlış dönem)
	"cag_hayaleti": [],
	# Büro ajanı (1960'lar takım elbise, fötr; Büro'nun "ajan"ları)
	"buro_ajan": ["ajan"],
}
## Tasarlanmış yüz (CharKit.FACES) → model; koşul: o kişinin bu modelin giysisiyle göründüğü başlıklar ([] = hepsi)
const YUZ := {
	"emperor": ["imparator", ["kamelaukion", "stemma"]],
	"giustiniani": ["giustiniani", []],
	"urban": ["urban", []],
	"lutfi": ["lutfi", []],
	"cardinal": ["isidoros", ["galero"]],
	"candarli": ["halil", ["vizier", "turban"]],
	"nihat": ["nihat", ["fedora"]],
	# Tolga modeli 1453 kılığıdır (fes + redingot): yalnız fesli, pijamasız, koyu ceketli Tolga
	"tolga": ["tolga", ["fez"]],
	# Model sahibinin isteğiyle yeniden çiziliyor: eski bebek
	"fatih": ["fatih", []], "kadri": ["kadri", []], "niko": ["niko", []],
}
## Genel tipler: başlık → aday modeller (kişinin tohumuyla deterministik seçim). Yalnız 1453 askerî/din başlıkları:
## başlıksız ya da sarıklı sivil hangi dönemden/taraftan olduğu kişinin kendisinden okunamadığı için tip metası ister.
const SOLDIER_SAPKA := {
	"bork": ["asker_yeniceri"], "azap": ["azap3a", "azap3b", "azap3c", "osm_sarikli_er"], "turban": ["azap3b", "osm_sarikli_er", "azap3a"], "helmet": ["sipahi"], "helm": ["biz_mizrakci", "biz_mizrakci2"],
}
const PERSON_SAPKA := {
	"bork": ["asker_yeniceri"], "azap": ["azap3a", "azap3b", "azap3c", "osm_sarikli_er"], "helmet": ["sipahi"], "cicak": ["sipahi"], "kalpak": ["osm_kalpak"],
	"helm": ["biz_mizrakci", "biz_mizrakci2", "biz_mizrakci", "biz_mizrakci2", "biz_muhafiz", "biz_muhafiz2"], "priest": ["biz_papaz"],
}
## Çocuk boyunda kurulan kişiye yalnız bu modeller giyer (çocuk modelleri; genel "çocuk → model yok" kuralının istisnası)
const COCUK_MODEL := ["biz_cocuk", "sehzade", "radu", "sehzade2", "osm_cocuk", "vlad_cocuk", "s1977_cocuk", "s1977_cocuk_b"]
## Adlının çocukluğu (17E Edirne'de 12 yaşındaki Vlad): çocuk boyunda kurulunca yetişkin modelin yerine
const COCUK_AD := {"vlad": "vlad_cocuk"}
## G27 (G25b görsel denetimi 5, 9, 12, 14): sahibinin yeniden ürettiği modeller. Eskisi kullanılmaz; yenisi pakette
## yoksa kişi eski bebekte kalır ("model bekleniyor"): rehber (kimlik değiştirmişti), 12 yaşındaki Mehmed (yetişkin
## boyunda ve sivri kürklü başlıklı), azap (çizgi film çocuğu gibi). 31o'daki "Noel Baba başlıklı" çocuk: osm_cocuk
## tipi (chapter31o.gd).
## G31 (sahibi: "bu adam hep sırıtıyor, herkesin ortama göre surat ifadesi olmalı"): dokusunda sırıtma boyalı modellerin
## nötr yüzlü yenisi (ağız kapalı, düz dudak, rahat kaş; yüz kemikleri ifadeyi kendisi verir)
const YENISI := {"rehber_2187": "rehber_2187b", "sehzade": "sehzade2", "azap": "azap2",
	"giustiniani": "giustiniani2", "niko": "niko2", "tolga": "tolga2",
	# Sahibi 7 Ara: "nihat çok korkunç, çok ince" → yeni çizim (dolgun, sevimli, bıyıklı, fötr)
	"nihat": "nihat2",
	# Fable 7 Ara (oran denetimi): Halil'in elleri uzun, düz, tahta gibi ve açık renkti (parmak nakli tutmamıştı) → yeni üretim
	"halil": "halil2",
	# F2 (sahibi, 24 Aralık: "eksik kötü olduğun herkesi yeniden üretebilirsin"): kırmızı yeniçeri koca burunlu çizgi filmdi, mavi ve yeşil
	# yoldaşlarının yanında sırıtıyordu → aynı gerçekçi gövde, kırmızı dolama ve sarı kuşak; hamalın sırtında 1453'te olmayan cepli,
	# çerçeveli sırt çantası vardı → deri hamal arkalığı
	"asker_yeniceri": "asker_yeniceri_kirmizi", "hamal": "hamal2"}


## F2 (sahibi, 24 Aralık: "mızraklı okçu vs direkt hazır üret"): Tripo'dan dört yeni asker. Yüz kemikleri yok, ağızları oynamaz:
## konuşan kişiye (spk) giydirilmez (_sec süzer).
## ASCI 44 (sahibi, 24 Aralık: "insanlar çok kötü"): tek azap modeli çıplak göğüslü, deri gibi parlak kaftanlı, fesliydi ve bütün ordu oydu
## → yün ve keten giyen üç ayrı azap (genç, orta yaşlı, yaşlı); konuşan azap yüz kemikli sarıklı eri giyer
const YUZSUZ := ["biz_mizrakci2", "biz_okcu2", "biz_muhafiz2", "osm_okcu", "azap3a", "azap3b", "azap3c", "s1977_genc", "s1977_dayi", "s1977_teyze", "s1977_kiz", "s1977_gelin"]
## Eline yay verilen figüran okçu modelini giyer (sadaklı); eskiden mızraklı ya da azap gövdesiyle ok atıyordu
const OKCU := {"biz_mizrakci": ["biz_okcu", "biz_okcu2"], "biz_mizrakci2": ["biz_okcu", "biz_okcu2"], "azap": ["osm_okcu"],
	"azap2": ["osm_okcu"], "azap3a": ["osm_okcu"], "azap3b": ["osm_okcu"], "azap3c": ["osm_okcu"], "osm_sarikli_er": ["osm_okcu"]}


## Yeniden üretilen modelin yenisi (yoksa "")
static func guncel(ad: String) -> String:
	if not YENISI.has(ad):
		return ad
	var y := str(YENISI[ad])
	return y if var_mi(y) else ""

static var _katalog: Dictionary = {}


static func katalog() -> Dictionary:
	if _katalog.is_empty() and FileAccess.file_exists(KATALOG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(KATALOG))
		if d is Dictionary:
			_katalog = d
	return _katalog


static func var_mi(ad: String) -> bool:
	return ad != "" and katalog().has(ad) and Cesit.hazir("res://assets/models/g/kadro/%s.glb" % ad)


## Kişinin modeli ("" yok), gerekçesi ve figüran mı (figürana kod tarafında ton çeşidi verilir): [ad, neden, figuran]
static func coz(n: Node3D) -> Array:
	son_aday = []
	var c := _coz(n)
	if YENISI.has(str(c[0])):
		var y := guncel(str(c[0]))
		c[1] = "%s → %s" % [c[1], y if y != "" else str(YENISI[c[0]]) + " model bekleniyor"]
		c[0] = y
	var p: Dictionary = n.get("gderi_p") if n is Person and n.get("gderi_p") is Dictionary else {}
	if bool(p.get("child", false)) and COCUK_AD.has(str(c[0])) and var_mi(str(COCUK_AD[c[0]])):
		c[1] = "%s → çocukluğu" % c[1]
		c[0] = str(COCUK_AD[c[0]])
	if bool(p.get("child", false)) and str(c[0]) != "" and not str(c[0]) in COCUK_MODEL:
		return ["", "child (%s)" % c[1], false]
	if c.size() < 3:
		c.append(false)
	if bool(c[2]) and OKCU.has(str(c[0])) and not n.has_meta("gderi_model") and n.find_child("Bow", true, false):
		var ok := _sec(n, OKCU[c[0]])
		if ok != "" and not (ok in YUZSUZ and _konusan(n)):
			c = [ok, "%s, yaylı" % c[1], true]
	return c


## Yeniçerinin modeli dolamasının renginden: sahne kırmızı, mavi, yeşil dolama veriyordu ama hepsi kırmızı modeli giyip aynı adam oluyordu
static func yeniceri(c: Color) -> String:
	if c.s < 0.15:
		return "asker_yeniceri"
	if c.h > 0.47 and c.h < 0.78:
		return "asker_yeniceri_mavi"
	return "asker_yeniceri_yesil" if c.h > 0.2 and c.h <= 0.47 else "asker_yeniceri"


static func _konusan(n: Node3D) -> bool:
	return n.has_meta("spk") and str(n.get_meta("spk")) != ""


static func _coz(n: Node3D) -> Array:
	var spk := str(n.get_meta("spk", "")) if n.has_meta("spk") else ""
	var p: Dictionary = n.get("gderi_p") if n is Person and n.get("gderi_p") is Dictionary else {}
	var tip := str(n.get_meta("gderi_tip", "")) if n.has_meta("gderi_tip") else ""
	# Kalabalık pişirme (Crowd): model spec'ten (silah/başlık/taraf) seçilmiş
	if n.has_meta("gderi_model"):
		var zm := str(n.get_meta("gderi_model"))
		return [zm if var_mi(zm) else "", "model=" + zm, true]
	# Adlı konuşan önce: tip metası figüran içindir (adlıyı genel tipe düşürmez)
	if spk != "" and not spk in SPK_GENEL and not SPK_TIPI.has(spk):
		var ad := str(SPK_AD.get(spk, ""))
		if ad == "tolga":
			ad = _tolga_ad(n)
			if ad == "":
				return ["", "spk=%s kılık" % spk]
		if ad == "":
			return ["", "spk=%s %s" % [spk, SPK_NEDEN.get(spk, "iste")]]
		return [ad if var_mi(ad) else "", "spk=" + spk]
	if tip == "" and SPK_TIPI.has(spk):
		tip = str(SPK_TIPI[spk])
	tip = _gorunus_tipi(n, tip)
	if tip != "":
		if not TIP.has(tip):
			# tip yerine doğrudan model adı yazılmış (mehter takımı "osm_sarikli_er" eski bebekte kalıyordu)
			if var_mi(tip):
				return [tip, "tip=" + tip, true]
			push_warning("GDeri: bilinmeyen gderi_tip " + tip)
			return ["", "tip=%s bilinmiyor" % tip]
		var adaylar: Array = TIP[tip]
		if adaylar.is_empty():
			return ["", "tip=%s model iste" % tip]
		return [_sec(n, adaylar), "tip=" + tip, true]
	if n is Person:
		var fid := str((n as Person).face_id)
		var hat := str((n as Person).hat)
		if fid == "tolga":
			var ta := _tolga_ad(n)
			if ta == "":
				return ["", "face=tolga kılık hat=%s" % hat]
			return [ta if var_mi(ta) else "", "face=tolga"]
		if fid != "" and YUZ.has(fid):
			var y: Array = YUZ[fid]
			var sapkalar: Array = y[1]
			if not sapkalar.is_empty() and not hat in sapkalar:
				return ["", "face=%s hat=%s" % [fid, hat]]
			if str(y[0]) == "":
				return ["", "face=%s bekleniyor" % fid]
			return [str(y[0]) if var_mi(str(y[0])) else "", "face=" + fid]
		if fid != "":
			return ["", "face=" + fid]
		# Kamelaukion çok kişide (saray memuru, ressam, rahip): yalnız siyah cüppeli olan Ortodoks rahip
		if hat == "kamelaukion" and (n as Person).robe.a > 0.0 and (n as Person).robe.v < 0.2:
			return [_sec(n, ["biz_papaz"]), "hat=kamelaukion+kara cüppe", true]
		if PERSON_SAPKA.has(hat):
			return [_sec(n, PERSON_SAPKA[hat]), "hat=" + hat, true]
		# ASCI 44: 1453'te tipsiz sarıklı eski bebekte kalıyordu (41o azapları, 19 ve 38o devriyesi); cüppeli olan esnaf
		if hat == "turban" and GameState.current_chapter >= 8:
			return [_sec(n, TIP["osm_esnaf"] if (n as Person).robe.a > 0.0 else TIP["osm_azap"]), "hat=turban", true]
		# Türü yazılmamış, 1453 başlıklı son kişiler: kimse eski bebeğe düşmesin (çağdaş sahnelerde bu başlıklar yok)
		var son_tip := str({"hood": "biz_kesis", "plume": "ceneviz_tuccar", "berretta": "ceneviz_tuccar",
			"scarf": "biz_kadin" if (n as Person).skirt else "osm_isci", "bun": "biz_kadin"}.get(hat, ""))
		if son_tip != "" and GameState.current_chapter >= 8 and TIP.has(son_tip) and not (TIP[son_tip] as Array).is_empty():
			return [_sec(n, TIP[son_tip]), "hat=" + hat, true]
		return ["", "hat=" + hat]
	if n is Soldier:
		var sh := str((n as Soldier).hat)
		if sh == "bork":
			return [_sec(n, [yeniceri((n as Soldier).coat)]), "soldier hat=bork", true]
		if SOLDIER_SAPKA.has(sh):
			return [_sec(n, SOLDIER_SAPKA[sh]), "soldier hat=" + sh, true]
		if sh in ["", "none"]:      # başı açık er (siperde soyunmuş kazıcı): ordugâh işçisi
			return [_sec(n, TIP["osm_isci"]), "soldier başı açık", true]
		return ["", "soldier hat=" + sh]
	if n is Hikmet:
		# G27: Hikmet'in modeli (pijama, hırka, gözlük; yüzü sözlük olduğundan YUZ tablosuna düşmez)
		return [_sec(n, ["hikmet"]) if var_mi("hikmet") else "", "hikmet"]
	return ["", n.get_class()]


## Görünüşten çözülen tipler (kuran dosya yalnız tarafı/dönemi söyler, kişinin rolünü görünüşü söyler):
##   "biz_sivil": 1453 Bizans şehir halkı (etek → kadın, çocuk → çocuk, kukuleta → keşiş, miğfer/kamelaukion → başlık
##                kuralı, öbürü erkek)
##   "latin_sivil": Galata (Ceneviz) halkı (etek → kadın, tüylü/berretta → Cenevizli tüccar, sarık → Osmanlı esnafı)
##   "osm_asker": 1453 Osmanlı ordugâhı (börk → yeniçeri, kızıl börk → azap, sipahi miğferi → sipahi, sarık → azap,
##                başı açık → işçi)
static func _gorunus_tipi(n: Node3D, tip: String) -> String:
	if tip != "biz_sivil" and tip != "osm_asker" and tip != "latin_sivil":
		return tip
	var hat := str(n.get("hat"))
	if tip == "latin_sivil":
		if n is Person and (n as Person).skirt:
			return "biz_kadin"
		return {"plume": "ceneviz_tuccar", "berretta": "ceneviz_tuccar", "turban": "osm_esnaf", "helm": "ceneviz_asker"}.get(hat, "latin_halk")
	if tip == "biz_sivil":
		var pr := n as Person
		if pr == null:
			return ""
		if pr.child:
			return "biz_cocuk"
		if pr.skirt:
			return "biz_kadin"
		if hat in ["helm", "kamelaukion", "priest"]:
			return ""
		if hat == "hood":
			# kukuletalı keşiş cüppelidir; cüppesiz kukuletalı kentli (44b komşusu) kukuletalı Bizans erkeği
			return "biz_kesis" if pr.robe.a > 0.0 else "biz_kukuleta"
		return "biz_erkek"
	match hat:
		"bork":
			return "osm_yeniceri"
		"azap", "turban":
			return "osm_azap"
		"helmet", "cicak":
			return "osm_sipahi"
		"none", "":
			return "osm_isci"
	return ""


## Tolga yüzlü kişinin kılığına göre modeli (oyuncunun Player._me_model'iyle aynı aile): pijama, kaftan (cüppe), fesli ya
## da fessiz takım. Önlüğün modeli yok: takımı giyer. Eskiden yalnız fesli takım tutuyordu; 6 → 7'de fessiz hologram
## modelsiz kalıp "ya hep ya hiç" kuralıyla bütün sahneyi (22 kişi) eski bebeğe çeviriyordu. "" = tutmayan kılık.
static func _tolga_ad(n: Node3D) -> String:
	if not n is Person:
		return ""
	var pr := n as Person
	# 15'in pijamalı kurtarışı Tolga'yı pijama mavisiyle kurar (pyjama bayrağı olmadan)
	if pr.pyjama or (pr.coat.is_equal_approx(Color("7fa7d6")) and pr.pants.is_equal_approx(Color("7fa7d6"))):
		return "tolga_pijama"
	if pr.robe.a > 0.0:
		return "tolga_kaftan"
	if not pr.coat.is_equal_approx(Color("23262d")):
		return ""
	if pr.hat == "fez":
		return "tolga"
	return "tolga_fessiz" if pr.hat in ["none", ""] else ""


## Kişinin kararlı tohumu: "gderi_tohum" metası > Person görünüş tohumu (aynı görünüşteki figüranlar sırayla farklı;
## havuz gövdesinde de konumdan bağımsız) > doğduğu konum (aynı sahne her açılışta aynı)
static func tohum(n: Node3D) -> int:
	if n.has_meta("gderi_tohum"):
		return absi(int(n.get_meta("gderi_tohum")))
	if n is Person:
		return absi((n as Person)._kit)
	var gp := n.global_position if n.is_inside_tree() else n.position
	var h := hash(Vector3i(roundi(gp.x * 10.0), roundi(gp.y * 10.0), roundi(gp.z * 10.0)))
	if n is Soldier:
		h = hash([h, (n as Soldier).coat.to_html()])
	return absi(h)


## Aynı tipte birden çok aday: kişinin tohumundan seçim. son_aday: bu seçimin öbür adayları (g_deri_cesit.gd komşusuna bakıp değiştirir)
static var son_aday: Array = []

static func _sec(n: Node3D, adaylar: Array) -> String:
	var var_olan: Array = []
	for a in adaylar:
		var g := guncel(str(a))
		if var_mi(g):
			var_olan.append(g)
	if _konusan(n):
		var yuzlu := var_olan.filter(func(a): return not a in YUZSUZ)
		if not yuzlu.is_empty():
			var_olan = yuzlu
	son_aday = var_olan
	if var_olan.is_empty():
		return ""
	return var_olan[tohum(n) % var_olan.size()]


## Figüran ton çeşidi (aynı modelin kopyaları yan yana tıpatıp durmasın): dokunun üstüne hafif renk çarpanı.
## 0 her zaman nötr; kalabalıkta da aynı tablo kullanılır.
const TONLAR := [Color(1, 1, 1), Color(0.9, 0.88, 0.86), Color(1.0, 0.94, 0.88), Color(0.88, 0.91, 0.96),
	Color(0.95, 0.95, 0.9), Color(0.82, 0.8, 0.78)]


static func ton(sayi: int) -> int:
	return absi(sayi / 7) % TONLAR.size()
