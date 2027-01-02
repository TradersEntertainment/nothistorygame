extends RefCounted
## BÖLÜMÜN DOSYALARINI ÖNDEN OKU (ortak parça): bir bölüm açılırken 400'e yakın model, doku ve ses tek tek, sırayla okunuyordu (~2 sn).
## Perde iner inmez hepsi iş parçacıklarında birlikte istenir; kurucu aynı dosyayı `load` ile isteyince hazır bulur (~0,7 sn, arkada).
##   OndenDosya.iste("res://scenes/chapter5.tscn")  →  bölüm kurulur  →  OndenDosya.birak()          (GameState._change_with_loader)
## Ne okunacağını tablo söyler: onden_dosya.json (C:/oyun/arac/onden_dosya.sh <bölüm…> oyunu açıp yazar). Tabloda olmayan bölüm ya da
## artık bulunmayan dosya sorun değil: tabloda "varsayilan" listesi (her bölümde geçenler: çanta, harita, ana kişiler) okunur, gerisi eskisi
## gibi sırası gelince. ONDEN0=1: kapalı. Ekransız koşuda çalışmaz (GModel.on_yukle notu).

const TABLO := "res://scripts/veri/onden_dosya.json"      # {"dosya": [yol, …], "bolum": {"chapter5": [dosyadaki sıra, …]}}
const BOS_EN_AZ := 2500 << 20       # boş RAM bundan azsa önden okunmaz
const KART_EN_COK := 2500 << 20     # ekran belleği bundan doluysa da
const DosyaVar := preload("res://scripts/veri/dosya_var.gd")

static var _tablo := {}
static var _istenen := PackedStringArray()
# Menüdeyken sessizce okunanlar
static var _tut := {}                          # yol → kaynak (bölüm kurulana dek bellekte kalsın)
static var _sira := PackedStringArray()        # daha istenmemiş olanlar (sondan alınır)
static var _yolda := PackedStringArray()       # şu an iş parçacığında okunanlar
static var _say := 0
static var _son := 0
const YOLDA_EN := 2                            # menüde aynı anda en çok bu kadar: dokunun ekran kartına geçişi ana işe düşer, menü takılmasın


static func acik() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_environment("ONDEN0") != "1"


## Bölümün listesindeki, bulunan ve daha okunmamış dosyalar
static func _liste(sahne: String) -> PackedStringArray:
	if _tablo.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLO)) if FileAccess.file_exists(TABLO) else null
		_tablo = d if d is Dictionary else {"dosya": [], "bolum": {}}
	var dosya: Array = _tablo["dosya"]
	var ad := sahne.get_file().get_basename()
	var bolum: Dictionary = _tablo["bolum"]
	var r := PackedStringArray()
	for i: float in bolum.get(ad, bolum.get("varsayilan", []) if ad.begins_with("chapter") else []):
		var y := String(dosya[int(i)])
		if DosyaVar.var_mi(y) and not _tut.has(y) and not ResourceLoader.has_cached(y):
			r.append(y)
	return r


static func iste(sahne: String) -> void:
	_menu_dur()
	if not acik():
		return
	for y in _liste(sahne):
		if not _istenen.has(y) and ResourceLoader.load_threaded_request(y, "", true) == OK:
			_istenen.append(y)


## Bölüm kuruldu: istek kapatılır; bölümün kullandıkları onda kalır, kullanmadıkları bellekten çıkar
static func birak() -> void:
	_menu_dur()
	for y in _istenen:
		ResourceLoader.load_threaded_get(y)
	_istenen.clear()
	_tut.clear()


## SAKİN ANDA (menü beklerken: hazirlik.gd · bölüm sonu şeması okunurken: hud.show_flowchart · sıradaki göreve yürürken: ortu_yukle.gd):
## oyuncunun büyük olasılıkla açacağı bölümün dosyaları ikişer ikişer okunur; "Devam" deyince hazır olur. Başka bölüm seçilirse zararı yok:
## ortak dosyalar (ana kişiler, eller, çanta, kumaşlar) işe yarar, gerisi bölüm kurulunca bırakılır. Boş bellek azsa durur.
## Ölçüm (2 Ocak, menü 45 sn): ardından "varsayilan" listesini de okumak 18 dosya ekledi, kazancı ölçülemedi: eklenmedi
static func sessizce(sahne: String) -> void:
	if not acik() or mesgul() or sahne == "":
		return
	_sira = _liste(sahne)
	_sira.reverse()
	if not _sira.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_damla)


static func mesgul() -> bool:
	return not _sira.is_empty() or not _yolda.is_empty()


## Önden okumaya yer var mı: boş RAM (sayfa dosyası değil, gerçek bellek) ve ekran belleği
static func yer_var() -> bool:
	return int(OS.get_memory_info().get("free", 0)) > BOS_EN_AZ and int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) < KART_EN_COK


static func _damla() -> void:
	for y in _yolda.duplicate():
		if ResourceLoader.load_threaded_get_status(y) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_tut[y] = ResourceLoader.load_threaded_get(y)
			_yolda.remove_at(_yolda.find(y))
			return                             # bir karede en çok bir dosya alınır
	_say += 1
	if _say % 30 == 1 and not _sira.is_empty() and not yer_var():
		_sira.clear()
	# Oyun sürerken de çalışır (örtülü geçişe yürürken): kare uzadıysa o karede iş alınmaz, yavaş makinede yine de ilerler
	var t := Time.get_ticks_msec()
	var uzun := t - _son > 33
	_son = t
	if uzun and _say % 8 != 0:
		return
	while _yolda.size() < YOLDA_EN and not _sira.is_empty():
		var y := _sira[-1]
		_sira.remove_at(_sira.size() - 1)
		if not ResourceLoader.has_cached(y) and ResourceLoader.load_threaded_request(y) == OK:
			_yolda.append(y)
	if _yolda.is_empty() and _sira.is_empty():
		_menu_dur()


## Menüdeki okuma kesilir; yarıda olanlar bölümün istek listesine geçer (bir dosya iki kez istenmez)
static func _menu_dur() -> void:
	var agac := Engine.get_main_loop() as SceneTree
	if agac and agac.process_frame.is_connected(_damla):
		agac.process_frame.disconnect(_damla)
	_sira.clear()
	_istenen.append_array(_yolda)
	_yolda.clear()
