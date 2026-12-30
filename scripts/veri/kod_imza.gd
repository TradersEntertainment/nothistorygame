extends RefCounted
## KOD İMZASI ve HAZIR KLASÖR (ortak parça): diske bir kez yazılan pahalı verinin (kişi ağı, gövde profili, pişmiş kalabalık, ev, ölçüm) adı.
## Eskiden ada betik DOSYASININ özeti giriyordu: 20 bin satırlık g_deri.gd'de alakasız bir satır, her güncellemede bütün kişileri baştan
## pişirtiyordu (model başına 130-750 ms). İmza yalnız o veriyi ÜRETEN kodun özetidir; arac/kod_imza.py çıkarır (kökleri orada: TANIM).
##   const KodImza := preload("res://scripts/veri/kod_imza.gd")
##   var tuz := KodImza.al("gderi_ag", ["res://scripts/npc/g_deri.gd"])      # dosyalar: imza yoksa eskisi gibi tam özetleri
##   var yol := KodImza.oku_yolu("user://gderi_ag/x.res")                     # paketle gelen hazır dosya varsa onun yolu, yoksa aynısı
## Tablo (kod_imza_tablo.gd) depoda yoktur: sağlam kopyada ve pakette o ağacın betiklerinden üretilir (ayna.py, ara_yenile.sh, ara_aday.sh).
## Güvenli taraf: tablo yoksa ya da betiklerden biri tablodakiyle tutmuyorsa imza KULLANILMAZ. KODIMZA0=1: hep eski yol. KODIMZA_PAKET=1:
## paketteymiş gibi (hazır klasör üretimi: arac/isit.sh --hazir).

const TABLO := "res://scripts/veri/kod_imza_tablo.gd"
const KOK := "res://scripts/"
const HAZIR := "res://assets/onbellek/"      # paketle gelen veriler; user:// ile aynı klasör adları

static var _tablo := {}            # {"DOSYA": [[yol, md5]], "IMZA": {ad: [imza, [dosya sırası], [kapanışın okuduğu ortam değişkenleri]]}}
static var _imza := {}             # ad → "imza:…"; boş: tam özet
static var _md5 := {}
static var _hazir := {}            # klasör → {dosya: true}
static var _kilit := Mutex.new()      # iş parçacıklarından da sorulur
static var _hazir_kok := OS.get_environment("ONBELLEK_HAZIR") if OS.has_environment("ONBELLEK_HAZIR") else HAZIR      # deneme: başka klasör


## Paketteymiş gibi: dosya zamanları anahtara girmez (ice_iz.gd, g_deri_pisir.gd model_izi)
static func paket_gibi() -> bool:
	return OS.has_environment("KODIMZA_PAKET")


## ad'ın kod imzası; yoksa `dosyalar`ın tam özetleri (dışa aktarılmış oyunda ikili .gdc'ninki)
static func al(ad: String, dosyalar: Array) -> String:
	if not _imza.has(ad):
		_imza[ad] = _bul(ad)
	if _imza[ad] != "":
		return _imza[ad]
	var s := ""
	for f: String in dosyalar:
		s += _ozet(f)
	return s


static func _bul(ad: String) -> String:
	if OS.has_environment("KODIMZA0"):
		return ""
	if _tablo.is_empty() and ResourceLoader.exists(TABLO):
		_tablo = (load(TABLO) as GDScript).get_script_constant_map()
	var e: Array = (_tablo.get("IMZA", {}) as Dictionary).get(ad, [])
	if e.is_empty():
		return ""
	if FileAccess.file_exists(KOK + "veri/kod_imza.gd"):      # betikler metin olarak duruyor (paket değil): tablo onlarla tutmalı
		for i: int in e[1]:
			var d: Array = _tablo["DOSYA"][i]
			if _ozet(KOK + String(d[0])) != d[1]:
				print("KODIMZA tablo eski (%s: %s), tam özet kullanılıyor" % [ad, d[0]])
				return ""
	var s := "imza:" + String(e[0])
	for o: String in (e[2] if e.size() > 2 else []):      # açık deneme anahtarı veriyi değiştirebilir: adı ayrı olur, ortak havuzdaki doğru veriye karışmaz
		if OS.has_environment(o):
			s += "|%s=%s" % [o, OS.get_environment(o)]
	return s


static func _ozet(f: String) -> String:
	if not _md5.has(f):
		_md5[f] = FileAccess.get_md5(f if FileAccess.file_exists(f) else f + "c")      # dağıtılan sürümde betik ikili (.gdc)
	return _md5[f]


## Oyunun yanındaki onbellek.pck: bütün bölümlerin önceden pişmiş verisi (arac/hazir_veri.sh, o paketin kendi exe'siyle üretilir). Kurulu
## oyun her bölümü ilk açılışta baştan pişiriyordu: açık dünyalı 12B 4,5 dakikada açıldı (30 Aralık). GameState en başta bağlar
static func paketi_bagla() -> void:
	if OS.has_feature("editor") or OS.has_environment("ONBELLEKPCK0"):
		return
	var y := OS.get_executable_path().get_base_dir().path_join("onbellek.pck")
	if FileAccess.file_exists(y):
		print("ONBELLEKPCK bagli=%s" % ProjectSettings.load_resource_pack(y, false))


## user:// yolundaki dosyanın paketle gelen hazırı varsa onun yolu (klasör bir kez listelenir)
static func oku_yolu(yol: String) -> String:
	if yol == "":
		return yol
	var k := yol.get_base_dir().trim_prefix("user://")
	_kilit.lock()
	if not _hazir.has(k):
		var l := {}
		var d := _hazir_kok.path_join(k)
		if DirAccess.dir_exists_absolute(d):
			for f in DirAccess.get_files_at(d):
				l[f.trim_suffix(".remap").trim_suffix(".import")] = true
		_hazir[k] = l
	_kilit.unlock()
	return _hazir_kok.path_join(k).path_join(yol.get_file()) if (_hazir[k] as Dictionary).has(yol.get_file()) else yol
