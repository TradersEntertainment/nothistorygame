extends RefCounted
## ÇEŞİT (kör eleştiri: "yan yana duran aynı adamlar"): figüranın modelini, kumaş rengini ve boyunu yakınındakilere bakarak seçer.
## Kumaş rengi: model başına en çok iki ek doku (kadro/<ad>_c1.jpg, _c2.jpg; C:/oyun/arac/kadro/cesit_boya.py): yüz, el ve deri
## aynı, dolama, kuşak, şalvar ve sarık başka kök boyada. Konuşan kişi (spk) hep kendi modeli, dokusu ve boyuyla durur.
## Seçim doğuş sırasına bağlı, rastgele sayı çekmez: aynı sahne her açılışta aynı. GDERI_CESIT=0: eskisi.

const Bekle := preload("res://scripts/veri/bekle.gd")
const Evre := preload("res://scripts/veri/evre.gd")
const DIZIN := "res://assets/models/g/kadro/"
## Komşu yarıçapı (m): bu uzaklıkta aynı görünen iki kişi ceza yazar, yakın olan daha çok
const YARICAP := 16.0
## Figüranın boy çarpanı (1,79–1,88 m'lik kadroda ± birkaç santim)
const BOYLAR := [1.0, 0.965, 1.018, 0.982, 0.95]
static var ACIK := OS.get_environment("GDERI_CESIT") != "0"

static var _say := {}          # ad → ek doku sayısı
static var _doku := {}         # "ad|n" → Texture2D (yalnız bu sahneninkiler)
static var _kayit: Array = []  # [kisi (weakref), konum, ad, doku no, boy no]
static var _sid := 0


static func _yol(ad: String, n: int) -> String:
	return "%s%s_c%d.jpg" % [DIZIN, ad, n]


## Kaynak gerçekten yüklenebilir mi. ResourceLoader.exists, içe aktarması yarım dosyaya (.import'unda path= yok) da "var" diyor:
## load null dönüyor, o çeşidi alan herkes dokusuz bembeyaz çıkıyordu (25 Aralık, 15 koşu). Burada .import'un gösterdiği dosya aranır.
static var _haz := {}

static func hazir(yol: String) -> bool:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():      # iş parçacığı sözlüğe dokunmaz
		return _hazir_mi(yol)
	if not _haz.has(yol):
		_haz[yol] = _hazir_mi(yol)
	return _haz[yol]


static func _hazir_mi(yol: String) -> bool:
	if not ResourceLoader.exists(yol):
		return false
	var cf := ConfigFile.new()
	if cf.load(yol + ".import") != OK:
		return true      # içe aktarılmayan tür (.res, .tres)
	if not cf.has_section("remap"):
		return false
	for k: String in cf.get_section_keys("remap"):
		if k == "path" or k.begins_with("path."):
			if FileAccess.file_exists(str(cf.get_value("remap", k, ""))):
				return true
	return false


static func doku_say(ad: String) -> int:
	if not _say.has(ad):
		var n := 0
		while n < 2 and hazir(_yol(ad, n + 1)):
			n += 1
		_say[ad] = n
	return _say[ad]


## Yüklenemezse null döner ve o modelin renk çeşidi kapanır; çağıran kişinin kendi dokusunu bırakır
static func doku(ad: String, n: int) -> Texture2D:
	var k := "%s|%d" % [ad, n]
	if not _doku.has(k):
		var t := Bekle.yukle(_yol(ad, n)) as Texture2D
		if t == null:
			_say[ad] = 0
			return null
		_doku[k] = t
	return _doku[k]


## Oyun sırasında doğan kişinin istediği ama yüklenmemiş renk: arka planda istenir, gelince sonraki kişiler giyer
static var _istek := {}        # "ad|n" → [yol, sahne]

static func _iste(ad: String, n: int) -> void:
	var k := "%s|%d" % [ad, n]
	if _istek.size() < 4 and not _istek.has(k) and ResourceLoader.load_threaded_request(_yol(ad, n)) == OK:
		_istek[k] = [_yol(ad, n), _sid]


static func _gelen() -> void:
	for k: String in _istek.keys():
		var e: Array = _istek[k]
		var d := ResourceLoader.load_threaded_get_status(e[0])
		if d == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_istek.erase(k)
		var t := ResourceLoader.load_threaded_get(e[0]) as Texture2D if d == ResourceLoader.THREAD_LOAD_LOADED else null
		if t != null and int(e[1]) == _sid:
			_doku[k] = t


static func _sahne(kisi: Node3D) -> void:
	var t := kisi.get_tree()
	var id := t.current_scene.get_instance_id() if t and t.current_scene else 0
	if id != _sid:
		_sid = id
		_kayit.clear()
		_doku.clear()


## Kör tur 3 ("Cenevizlilerin hepsi aynı burun", "iki kareli sarıklı usta aynı yüz", "iki kürekçi aynı sarık"): tipin tek modeli varsa ya
## da sahne modeli elle yazdıysa (gderi_model, gderi_tohum) yan yana iki aynı adam kalıyordu, yalnız kumaş rengi değişiyordu.
## Yakında (≈ 6 m) aynı adam varsa buradan başka yüz, sakal ve başlık seçilir. Yalnız adsız 1453 figüranları. Kişi "gderi_sabit" imiyle
## dışarıda kalır (aynı kişinin sahneden sahneye süren hâli)
const KARDES := {
	"ceneviz_tuccar": ["latin_kaptan_v", "latin_kaptan_c", "latin_halk_1", "latin_halk_2"],
	"latin_kaptan_c": ["latin_kaptan_v", "ceneviz_tuccar", "latin_halk_1"], "latin_kaptan_v": ["latin_kaptan_c", "ceneviz_tuccar", "latin_halk_1"],
	"latin_halk_1": ["latin_halk_2", "venedik_denizci"], "latin_halk_2": ["latin_halk_1", "venedik_denizci"],
	"venedik_denizci": ["latin_halk_1", "latin_halk_2", "balikci"], "balikci": ["venedik_denizci", "latin_halk_1"],
	"osmanli_isci": ["azap3c", "deveci", "azap3b", "azap3a"], "deveci": ["osmanli_isci", "azap3b", "azap3a", "azap3c"],
	"azap3a": ["azap3b", "azap3c", "osmanli_isci", "deveci"], "azap3b": ["azap3a", "azap3c", "deveci", "osmanli_isci"],
	"azap3c": ["azap3a", "azap3b", "osmanli_isci", "deveci"], "osm_sarikli_sivil": ["azap3b", "osm_kalpak"], "osm_kalpak": ["osm_sarikli_sivil", "azap3b"],
	"asker_yeniceri_kirmizi": ["asker_yeniceri_yesil"], "asker_yeniceri_mavi": ["asker_yeniceri_yesil"], "asker_yeniceri_yesil": ["asker_yeniceri_kirmizi"],
}
const KARDES_CEZA := 0.13
static var KARDES_AC := not OS.has_environment("GDERI_KARDES0")

## [model adı, doku no (0 kendi dokusu), boy çarpanı]. adaylar: aynı tipin öbür modelleri; hazir: yüklü modeller (oyun
## sırasında doğan kişi yalnız yüklü model ve dokudan seçer: takılma olmasın)
static func sec(kisi: Node3D, ad: String, adaylar: Array, tohum: int, figuran: bool, hazir: Dictionary) -> Array:
	if not ACIK or ad == "":
		return [ad, 0, 1.0]
	_sahne(kisi)
	_gelen()
	var p := kisi.global_position
	var pisen := Evre.pisiyor()      # diske pişen figür: o an doğuş noktasında kimin durduğu, hangi dokunun yüklü olduğu ağı değiştirmesin
	var yukleniyor := pisen or (LoadingScreen.current != null and not LoadingScreen.yerlesiyor) or Engine.get_process_frames() < 4 or OS.has_environment("GDERI_CESIT_HEP")
	if not figuran:
		_kayit.append([weakref(kisi), p, ad, 0, 0])
		return [ad, 0, 1.0]
	var komsu: Array = []
	var i := -1 if pisen else _kayit.size() - 1
	while i >= 0:
		var o = (_kayit[i][0] as WeakRef).get_ref()
		if o == null or (o as Node).is_queued_for_deletion():
			_kayit.remove_at(i)
		elif o != kisi:
			# komşu şimdi neredeyse orada sayılır: havuzdaki kişi başka sokağa alınır, yürüyen uzaklaşır
			var d: float = ((o as Node3D).global_position if (o as Node3D).is_inside_tree() else _kayit[i][1] as Vector3).distance_to(p)
			if d < YARICAP:
				komsu.append([1.0 - 0.75 * d / YARICAP, _kayit[i][2], _kayit[i][3], _kayit[i][4]])
		i -= 1
	var modeller: Array = [ad]
	if not kisi.has_meta("gderi_tohum") and not kisi.has_meta("gderi_model"):
		for a in adaylar:
			if not a in modeller and (yukleniyor or hazir.has(a)):
				modeller.append(a)
	var tip_say := modeller.size()
	if KARDES_AC and (kisi is Person or kisi is Soldier) and KARDES.has(ad) and not kisi.has_meta("gderi_sabit") and komsu.any(func(k: Array) -> bool: return k[1] == ad):
		for a: String in KARDES[ad]:
			if not a in modeller and (yukleniyor or hazir.has(a)):
				modeller.append(a)
	var en := [ad, 0]
	var en_c := INF
	for mi in modeller.size():
		var m: String = modeller[mi]
		var n := doku_say(m) + 1
		for j in n:
			var r := (tohum / 5 + j) % n      # tohum döndürür: komşusu olmayan da hep aynı dokuyu giymesin
			if r > 0 and not yukleniyor and not _doku.has("%s|%d" % [m, r]):
				_iste(m, r)
				continue
			var c := 0.02 * j + (0.12 if mi > 0 else 0.0) + (KARDES_CEZA - 0.12 + 0.01 * (mi - tip_say) if mi >= tip_say else 0.0)
			for k: Array in komsu:
				if k[1] == m:
					c += float(k[0]) * (1.0 if int(k[2]) == r else 0.3)
			if c < en_c - 0.0001:
				en_c = c
				en = [m, r]
	if int(en[1]) > 0 and doku(str(en[0]), int(en[1])) == null:      # yüklenemedi: kendi dokusuyla kalır
		en[1] = 0
	var bn := tohum % BOYLAR.size()
	var b_c := INF
	var b_en := bn
	for j in BOYLAR.size():
		var r := (bn + j) % BOYLAR.size()
		var c := 0.01 * j
		for k: Array in komsu:
			if int(k[3]) == r:
				c += float(k[0])
		if c < b_c:
			b_c = c
			b_en = r
	if not pisen:
		_kayit.append([weakref(kisi), p, en[0], en[1], b_en])
	return [en[0], en[1], BOYLAR[b_en]]
