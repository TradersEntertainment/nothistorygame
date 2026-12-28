extends RefCounted
## ÖNDEN OKU, LİSTEYİ KENDİN ÖĞREN (ortak parça): bir bölümün user:// altındaki hazır kaynakları (pişmiş kalabalık, ölçü, ev…) bölüm açılırken
## tek tek, sırası geldikçe okunuyordu (26: 162 dosya 0,54 sn, 30o: 239 dosya 0,88 sn ana iş parçacığında). Burada bölümün GEÇEN SEFER okudukları
## perde iner inmez iş parçacıklarında istenir; okuyan hazırını alır. Liste elle yazılmaz: bölüm kurulunca, sonra bölümden çıkarken kaydedilir.
##   static var onden := Ogren.new("user://crowd_cache", _cache_path)      # klasör + anahtar → dosya yolu
##   onden.iste("res://scenes/chapter26.tscn")                             # bölüm açılırken (GameState._change_with_loader)
##   onden.okundu(anahtar); var r := onden.al(yol)                         # okuyan: boş dönerse eskisi gibi kendi okur
##   onden.kuruldu()                                                       # perde kalkarken: listenin ilk hâli yazılır
## Yol değil ANAHTAR saklanır: kod değişip dosya adları değişse de liste geçerlidir. Bulunmayan dosya atlanır. Kullanılmayan istek bir sonraki
## bölüm açılırken bırakılır. Liste paketle de gelebilir (KodImza.oku_yolu). ONDENOGREN0=1 (ya da ONDEN0=1): kapalı. Ekransız koşuda okumaz, yalnız öğrenir.

const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")
const EN_COK := 800      # liste sınırı

var say := PackedInt32Array([0, 0, 0])      # istenen, hazır alınan, listede olmadığı için burada okunan (ölçüm)
var _klasor := ""
var _yol: Callable
var _bolum := ""
var _istenen := {}          # yol → true: istendi, daha alınmadı
var _okunan := {}           # anahtar → true, okunma sırasıyla
var _eski := PackedStringArray()
var _kuruldu := false


func _init(klasor: String, yol: Callable) -> void:
	_klasor = klasor
	_yol = yol


func iste(sahne: String) -> void:
	birak()
	_bolum = sahne.get_file().get_basename()
	var y := _liste_yolu()
	if not FileAccess.file_exists(y):
		y = KodImza.oku_yolu(y)
	_eski = FileAccess.get_file_as_string(y).split("\n", false) if FileAccess.file_exists(y) else PackedStringArray()
	if DisplayServer.get_name() == "headless" or OS.get_environment("ONDEN0") == "1" or OS.has_environment("ONDENOGREN0"):
		return
	for k in _eski:
		var d := KodImza.oku_yolu(_yol.call(k))
		if not _istenen.has(d) and (d.begins_with("res://") or FileAccess.file_exists(d)) \
				and ResourceLoader.load_threaded_request(d, "", false, ResourceLoader.CACHE_MODE_IGNORE) == OK:
			_istenen[d] = true
	say[0] = _istenen.size()


## Bölüm bu anahtarı istedi (diskte olsun olmasın: yoksa şimdi üretilir, gelecek sefere hazırdır)
func okundu(anahtar: String) -> void:
	_okunan[anahtar] = true


## Önden istenen dosya (bitmediyse beklenir); istenmediyse null
func al(yol: String) -> Resource:
	if not _istenen.erase(yol):
		say[2] += 1
		return null
	say[1] += 1
	return _bitir(yol)


## Süren okuma ağını kurarken çizim sunucusunu bekleyebilir: ana iş beklerken sırayı boşaltır (veri/bekle.gd)
func _bitir(yol: String) -> Resource:
	while ResourceLoader.load_threaded_get_status(yol) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		Bekle.bosalt()
		OS.delay_usec(Bekle.ARA_HIZLI)
	return ResourceLoader.load_threaded_get(yol)


## Bölüm kuruldu. Geçen sefer ortada okunanlar (bu sefer daha sırası gelmedi) listede kalır
func kuruldu() -> void:
	_kuruldu = true
	var l := _okunan.duplicate()
	for k in _eski:
		l[k] = true
	_yaz(l.keys())


## Bölüm bitti: kullanılmayan istek bırakılır, liste bu sefer okunanlarla yenilenir
func birak() -> void:
	for y: String in _istenen:
		_bitir(y)
	_istenen.clear()
	if _kuruldu:
		_yaz(_okunan.keys())
	_kuruldu = false
	_okunan.clear()
	_eski = PackedStringArray()
	say.fill(0)


func _liste_yolu() -> String:
	return _klasor.path_join("onden_%s.txt" % _bolum)


func _yaz(l: Array) -> void:
	var yeni := "\n".join(PackedStringArray(l.slice(0, EN_COK)))
	var y := _liste_yolu()
	if _bolum == "" or (FileAccess.get_file_as_string(y) if FileAccess.file_exists(y) else "") == yeni:
		return
	DirAccess.make_dir_recursive_absolute(_klasor)
	var g := y + ".%d.tmp" % OS.get_process_id()      # aynı anda koşan iki oyun yarım liste okumasın
	var f := FileAccess.open(g, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(yeni)
	f.close()
	DirAccess.rename_absolute(g, y)
