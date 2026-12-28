extends RefCounted
## ARKADA HAZIRLIK (ortak parça): oyunun ~390 betiği birbirini adıyla anar; biri yüklenince hepsi birden derlenir (yayın motorunda ~10 sn).
## Açılışta menü bu kümeyi beklemeden açılır (boot.gd → ana_menu.gd), küme menü ekrandayken iş parçacığında derlenir.
##   const Hazirlik := preload("res://scripts/veri/hazirlik.gd")
##   Hazirlik.basla()                    menünün kendi betikleri yüklendikten SONRA (bir kez; ikinci çağrı boş döner)
##   if Hazirlik.hazir(): load(AGIR)…    otomatik yüklenen (GameState, Isik) ve menü kodu ağır betiğe yalnız böyle dokunur
##   await Hazirlik.bekle()              bölüm açmadan önce (GameState.change_scene, load_run)
## KURAL: iş sürerken ana iş parçacığında yeni betik yüklenmez. Motorun betik kilidi tektir: ana iş, küme bitene kadar donar.
## Menüden geçmeyen koşuda (--chapter, --autotest, sınama sahnesi) hiç başlamaz: her şey eskisi gibi, istenince yüklenir.

enum Durum { YOK, SURUYOR, HAZIR }
const KUME := "res://scripts/veri/hazirlik_kume.gd"
const OndenDosya := preload("res://scripts/veri/onden_dosya.gd")
const TANIK := "res://scripts/ui/hud.gd"     # bu yüklüyse küme zaten derlenmiştir (bölüm menüden geçmeden açılmış)
## Kümeden sonra yine arkada açılanlar: ayarlar sayfasında laf eden Tolga'nın modeli (yoksa sayfa açılınca 3-4 sn donuyor)
const SONRA := ["res://assets/models/g/kadro/tolga2.glb"]

static var durum := Durum.YOK
static var menude := false          # boot.gd menü yolunu seçti: basla() gelene kadar da ağır betik yüklenmez
static var _tut: Array = []         # derlenen betikler bellekte kalsın
static var _t0 := 0
static var sure_ms := -1
static var _kalan: Array = []       # kümeden sonrakilerden daha bitmeyenler
static var _sahne := ""


static func basla() -> void:
	menude = false
	if durum != Durum.YOK:
		return
	if ResourceLoader.has_cached(TANIK) or ResourceLoader.load_threaded_request(KUME) != OK:
		durum = Durum.HAZIR
		return
	durum = Durum.SURUYOR
	_t0 = Time.get_ticks_msec()
	var agac := Engine.get_main_loop() as SceneTree
	agac.process_frame.connect(_bak)


static func _bak() -> void:
	if durum == Durum.SURUYOR:
		if ResourceLoader.load_threaded_get_status(KUME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_tut.append(ResourceLoader.load_threaded_get(KUME))
		sure_ms = Time.get_ticks_msec() - _t0
		durum = Durum.HAZIR
		var hepsi_yol: Array = SONRA + ([_sahne] if _sahne != "" else [])
		_kalan = hepsi_yol.filter(func(y: String) -> bool: return ResourceLoader.exists(y) and ResourceLoader.load_threaded_request(y) == OK)
	for y: String in _kalan.duplicate():
		if ResourceLoader.load_threaded_get_status(y) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_tut.append(ResourceLoader.load_threaded_get(y))
			_kalan.erase(y)
	if _kalan.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_bak)
		if _sahne != "":
			OndenDosya.sessizce(_sahne)      # o bölümün model, doku ve sesleri de menü beklerken okunur


## Oyuncunun büyük olasılıkla açacağı bölüm ("Devam Et" ya da yeni oyun): betiği ve sahnesi kümenin ardından arkada açılır.
## Yalnız oyun açılırken bir kez; başka bölüm seçilirse zararı yok.
static func sahne(yol: String) -> void:
	if suruyor() and _sahne == "":
		_sahne = yol


static func suruyor() -> bool:
	return durum == Durum.SURUYOR or menude


## Ağır betik beklemeden yüklenebilir mi
static func hazir() -> bool:
	return not suruyor()


static func bekle() -> void:
	var agac := Engine.get_main_loop() as SceneTree
	while suruyor():
		await agac.process_frame


## Kümenin ardından gelenler de bitti mi
static func hepsi() -> bool:
	return hazir() and _kalan.is_empty()


## Hazırlığın payı (0–1): yükleme çubuğu için
static func pay() -> float:
	if durum != Durum.SURUYOR:
		return 1.0 if durum == Durum.HAZIR else 0.0
	return 1.0 - exp(-(Time.get_ticks_msec() - _t0) / 6000.0)
