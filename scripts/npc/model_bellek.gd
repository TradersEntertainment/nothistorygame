extends RefCounted
## MODEL BELLEĞİ: bir kişi modelinin AĞINDAN ve kliplerinden bir kez ölçülen, sonucu hep aynı olan sayıları (boy ve oranlar, el ve parmak
## kalınlığı, ayak tabanı, klip hızları, gövde ortalaması…) diskte tutar. Ölçüler GDScript'te bütün köşeleri dolaşır: model başına
## 60-130 ms; her açılışta, o modelin ilk kişisi göründüğü karede yeniden yapılıyor, sokakta yürürken takılma oluyordu.
##   ModelBellek.bagla(ad)      # GDeri._kur ve on_yukle: modelin ilk kişisinden önce; kaydı okur, betiklerin önbelleklerine dağıtır
## Ölçen işlevler DEĞİŞMEZ: yine kendi durağan sözlüklerine bakar, orada bulunca ölçmezler. Yeni önbellek eklemek için _tablo'ya bir satır yeter
## (anahtarı "ad" ya da "ad|…" olan, yalnız modele bağlı, düz değerli sözlük; ölçeğe, kişiye ya da poza bağlı olan KONMAZ).
## Kayıt adı kodun ve modelin izini taşır (GDeriPisir.tuz_kod, GDeri._glb_imza): ikisinden biri değişince eski kayıt okunmaz.
## MODELBELLEK0=1 ya da GDERI_AG0=1: kapalı.

const SURUM := 1
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const DIZIN := "user://gderi_ag"
## tuz_kod'un kapsamadığı ortam anahtarları: biri açıksa disk kullanılmaz (deneme koşusunun ölçüsü oyuna karışmasın)
const ENV := ["KAVRAMA_CIK0", "KAVRAMA_BASACI0", "KAVRAMA_RAHATYAN0", "GDERI_TARAK0", "GDERI_FX3E0", "GDERI_FX3EOLCPOZ0", "GDERI_FXB0", "GDERI_ORAN0",
	"GDERI_EL0", "GDERI_DONGU0", "GDERI_DIKIS0", "GDERI_KOKDON0", "GDERI_KIRPHEP0", "GDERI_ETEK0", "GDERI_AGIMZA0"]
const BAK := [2.0, 15.0, 90.0]      # sn: yeni modelin ölçüleri bu aralıklarla toplanır (el ve tutuş ölçüsü ilk kullanışta yapılır)

static var acik := _acik_mi()
static var okunan := 0
static var yazilan := 0
static var _bagli := {}             # ad → diskteki kaydın giriş sayısı (-1: kayıt yok)
static var _sira: Array = []        # [zaman (ms), ad, BAK sırası]
static var _saat_acik := false
static var _tuz := ""


static func _acik_mi() -> bool:
	if OS.has_environment("MODELBELLEK0") or OS.has_environment("GDERI_AG0"):
		return false
	for e: String in ENV:
		if OS.has_environment(e):
			return false
	return true


static func _gd() -> GDScript:
	return load("res://scripts/npc/g_deri.gd")


static func _tablo() -> Dictionary:
	var g = _gd()
	var a = load("res://scripts/npc/g_ayak.gd")
	var k = load("res://scripts/npc/kavrama.gd")
	return {"olcu": g._olcu, "oran": g._oran, "hiz": g._hiz, "poz_iz": g._poz_iz, "avuc": g._avuc_o, "gobek": g._gobek, "diz": g._diz_din,
		"klip_tab": g._klip_tab, "taban": a._taban_onb, "boy": a._boy_onbellek, "el": k._el, "klip": load("res://scripts/npc/klip_duzelt.gd")._olcu}


static func _yol(ad: String) -> String:
	if _tuz == "":
		_tuz = "MB%d%s%s" % [SURUM, load("res://scripts/npc/g_deri_pisir.gd").tuz_kod(), Engine.get_version_info()["string"]]
	return DIZIN.path_join(("olcu|" + ad + "|" + _gd()._glb_imza(ad) + _tuz).md5_text() + ".olc")


static func bagla(ad: String) -> void:
	if not acik or ad == "" or _bagli.has(ad):
		return
	_bagli[ad] = -1
	var yol := KodImza.oku_yolu(_yol(ad))
	if FileAccess.file_exists(yol):
		var f := FileAccess.open(yol, FileAccess.READ)
		var v: Variant = f.get_var() if f else null
		if v is Dictionary and str((v as Dictionary).get("ad", "")) == ad:
			var t := _tablo()
			var n := 0
			for k: String in v["veri"]:
				if not t.has(k):
					continue
				var hedef: Dictionary = t[k]
				var kay: Dictionary = v["veri"][k]
				for a in kay:
					if not hedef.has(a):
						hedef[a] = kay[a]
					n += 1
			_bagli[ad] = int(v["say"])
			okunan += n
	if load("res://scripts/npc/ice_iz.gd").yeni("res://assets/models/g/kadro/%s.glb" % ad):
		return      # model oyun açıkken yenilendi: ölçüsü eski ağdan olabilir, yazılmaz
	_sira.append([Time.get_ticks_msec() + int(BAK[0] * 1000.0), ad, 0])
	_saat()


static func _saat() -> void:
	if _saat_acik or _sira.is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_saat_acik = true
	tree.create_timer(0.25, true, false, true).timeout.connect(_bak)


## Çeyrek saniyede en çok bir model toplanır (ana iş parçacığında ~0,2 ms); dosyayı iş parçacığı yazar
static func _bak() -> void:
	_saat_acik = false
	var simdi := Time.get_ticks_msec()
	for i in _sira.size():
		var e: Array = _sira[i]
		if simdi < int(e[0]):
			continue
		_sira.remove_at(i)
		_topla(e[1])
		if int(e[2]) + 1 < BAK.size():
			_sira.append([simdi + int(BAK[int(e[2]) + 1] * 1000.0), e[1], int(e[2]) + 1])
		break
	_saat()


static func _topla(ad: String) -> void:
	var t := _tablo()
	var veri := {}
	var say := 0
	var on := ad + "|"
	for k: String in t:
		var h: Dictionary = t[k]
		var o := {}
		if h.has(ad):
			o[ad] = h[ad]
		for y: String in (["L_", "R_"] if k in ["el", "avuc"] else (["idle", "walk", "run", "standing_relax", "look_around"] if k == "klip_tab" else [])):
			if h.has(on + y):
				o[on + y] = h[on + y]
		for a in o.keys():
			var d: Variant = o[a]
			if k == "el":      # anlık alanlar ("_jest_yan") modele bağlı değil
				d = {}
				for b in o[a]:
					if not str(b).begins_with("_"):
						d[b] = o[a][b]
				o[a] = d
				say += (d as Dictionary).size()
			if not _duz(d):
				o.erase(a)
				continue
			say += 1
		if not o.is_empty():
			veri[k] = o
	if say <= int(_bagli[ad]) or say == 0:
		return
	_bagli[ad] = say
	yazilan += 1
	var b := var_to_bytes({"ad": ad, "say": say, "veri": veri})
	WorkerThreadPool.add_task(_yaz.bind(_yol(ad), b), false, "model bellegi")


## Önce geçici ada: koşular aynı dosyayı bağla paylaşır (arac/tohum.py), yarım dosya okunmasın
static func _yaz(yol: String, b: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var gec := "%s.%d.gec" % [yol, OS.get_process_id()]
	var f := FileAccess.open(gec, FileAccess.WRITE)
	if f == null:
		return
	f.store_32(b.size())
	f.store_buffer(b)
	f.close()
	DirAccess.rename_absolute(gec, yol)


static func _duz(v: Variant) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			for e in v:
				if not _duz(e):
					return false
		TYPE_DICTIONARY:
			for k in v:
				if not _duz(k) or not _duz(v[k]):
					return false
	return true


# ---------------------------------------------------------------- düzeltilmiş klipler
## GDeri modelin ilk kişisinde boşta/yürüme/koşu kliplerini anahtar anahtar düzeltir (döngü, kök kayması, dikiş, dik gövde): model başına
## 20-40 ms. Düzeltilmiş klipler de diske yazılır; sonraki açılışta modelin paylaşılan kitaplığına takılır, düzeltme yapılmaz (işaretleri
## "gderi_dongu", "gderi_dik", "gderi_dikis" üst veride gelir).
static func _klip_yol(ad: String) -> String:
	return _yol(ad).get_basename() + "_klip.res"


static var _klip_istek := {}

## Model iş parçacığında istenirken (GDeri.iste) klipleri de
static func klip_iste(ad: String) -> void:
	if not acik:
		return
	var yol := KodImza.oku_yolu(_klip_yol(ad))
	if not _klip_istek.has(yol) and FileAccess.file_exists(yol) \
			and ResourceLoader.load_threaded_request(yol, "", true, ResourceLoader.CACHE_MODE_IGNORE) == OK:
		_klip_istek[yol] = true


## Yerine yenisi konan eski klip bırakılmaz. Motor (4.4.1) iş parçacığında istenen her dosya için kliplerinin yalın adresini tutar ve dosya
## HER alındığında (load, sonra load_threaded_get) onlara yeniden bağlanır; klip arada bırakıldıysa boş belleğe erişir, oyun çöker
## (28 Aralık, 30o: aynı modeli OndenDosya da istemişti). Sınama: tests/_cevre/onden_cokme_dene.gd
static var _eski_klip: Array[Animation] = []

static func tut(a: Animation) -> void:
	_eski_klip.append(a)


static func klip_al(ad: String, ap: AnimationPlayer) -> void:
	var lib := _kitaplik(ap)
	if not acik or lib == null or lib.has_meta("mb_klip"):
		return
	lib.set_meta("mb_klip", 0)
	var yol := KodImza.oku_yolu(_klip_yol(ad))
	if not FileAccess.file_exists(yol):
		return
	var k: AnimationLibrary
	if _klip_istek.has(yol):
		_klip_istek.erase(yol)
		k = ResourceLoader.load_threaded_get(yol) as AnimationLibrary
	else:
		k = ResourceLoader.load(yol, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	if k == null or not k.has_meta("dik"):
		return
	var dik: Dictionary = k.get_meta("dik")
	for an: String in dik:
		if not lib.has_animation(an):
			return
	for an in k.get_animation_list():
		if lib.has_animation(an):
			tut(lib.get_animation(an))
		lib.add_animation(an, k.get_animation(an))
	for an: String in dik:
		lib.get_animation(an).set_meta("gderi_dik", dik[an])
	lib.set_meta("mb_klip", 1)


static func klip_yaz(ad: String, ap: AnimationPlayer) -> void:
	var lib := _kitaplik(ap)
	if not acik or lib == null or int(lib.get_meta("mb_klip", 1)) != 0:
		return
	lib.set_meta("mb_klip", 1)
	if load("res://scripts/npc/ice_iz.gd").yeni("res://assets/models/g/kadro/%s.glb" % ad):
		return
	var k := AnimationLibrary.new()
	var dik := {}
	for an in lib.get_animation_list():
		var a := lib.get_animation(an)
		if not a.has_meta("gderi_dik"):
			return
		dik[String(an)] = a.get_meta("gderi_dik")
		if a.has_meta("gderi_dongu") or a.has_meta("gderi_degisti"):
			k.add_animation(an, a)
	k.set_meta("dik", dik)
	var yol := _klip_yol(ad)
	WorkerThreadPool.add_task(func() -> void:
		DirAccess.make_dir_recursive_absolute(DIZIN)
		var gec := "%s.%d.gec.res" % [yol.get_basename(), OS.get_process_id()]
		if ResourceSaver.save(k, gec, ResourceSaver.FLAG_COMPRESS) == OK:
			DirAccess.rename_absolute(gec, yol), false, "klip bellegi")


static func _kitaplik(ap: AnimationPlayer) -> AnimationLibrary:
	return ap.get_animation_library(&"") if ap != null and ap.has_animation_library(&"") else null
