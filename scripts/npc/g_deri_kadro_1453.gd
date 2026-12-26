extends RefCounted
## KADRO 1453: kim hangi modeli giyer (yalnız veri). Seçme kuralı g_deri_esleme.gd'dedir, bu tabloları oradan takma adla okur.
## Yeni kişi: SPK_AD'a "SPK_…": "<model>" (assets/models/g/kadro/<model>.glb); figüran tipi: TIP'e "<tip>": [aday modeller].
## Yeni oyun kendi kadrosunu ayrı dosyada yazar; aynı adlı tabloların hepsi bulunmalı (boş olabilir).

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
