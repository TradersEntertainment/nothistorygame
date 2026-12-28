extends RefCounted
## KAPAK RESMİ (ortak parça): menü kartlarına resmi oyunu durdurmadan koyar. Bölümler sayfası ve Yaratıcı Menüsü 40-66 kapağı
## (1920×1080) tek karede açıyordu: ekran 3-4 sn donuyordu. Resim iş parçacığında açılır, ekranda görünen kart önce gelir, kartta
## yumuşakça belirir. Kartların kapağı küçük hâlinden (covers/kucuk, 960×540; arac/kapak_kucult.py üretir), o yoksa büyüğünden.
##   const KapakResmi := preload("res://scripts/ui/kapak_resmi.gd")
##   KapakResmi.koy(pic, "res://assets/art/covers/ch20.jpg")          oyunun resmi
##   KapakResmi.fotograf(pic, "user://selfies/a.png")                 diskteki fotoğraf (albüm)

const Bekle := preload("res://scripts/veri/bekle.gd")

const DosyaVar := preload("res://scripts/veri/dosya_var.gd")
const KUCUK := "res://assets/art/covers/kucuk/"
const AYNI_ANDA := 4        # aynı anda açılan resim
const KAREDE := 2           # bir karede karta konan (ekran kartına giden) resim
const BELIR := 0.18
const FOTO_EN := 960        # bundan geniş fotoğraf kart için yarıya iner

static var _sira: Array = []        # [düğümün kimliği, yol]
static var _suren := {}             # yol → true: açılıyor
static var _foto: Array = []        # [iş no, düğümün kimliği, {"img"}]
static var _bagli := false


static func kucuk(yol: String) -> String:
	var k := KUCUK + yol.get_file()
	return k if yol.begins_with("res://assets/art/covers/") and DosyaVar.var_mi(k) else yol


static func koy(pic: TextureRect, yol: String) -> void:
	var k := kucuk(yol)
	if ResourceLoader.has_cached(k):
		pic.texture = load(k)
		return
	pic.self_modulate.a = 0.0
	_sira.append([pic.get_instance_id(), k])
	_bagla()


static func fotograf(pic: TextureRect, yol: String) -> void:
	pic.self_modulate.a = 0.0
	var kutu := {}
	var tam := ProjectSettings.globalize_path(yol)
	_foto.append([WorkerThreadPool.add_task(func() -> void:
		var img := Image.load_from_file(tam)
		if img != null and img.get_width() > FOTO_EN:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		kutu["img"] = img), pic.get_instance_id(), kutu])
	_bagla()


static func suruyor() -> bool:
	return _bagli


static func _bagla() -> void:
	if not _bagli:
		_bagli = true
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_kare)


static func _kare() -> void:
	var konan := 0
	for yol: String in _suren.keys():
		var d := ResourceLoader.load_threaded_get_status(yol)
		if d == ResourceLoader.THREAD_LOAD_IN_PROGRESS or konan >= KAREDE:
			continue
		konan += 1
		_suren.erase(yol)
		var t := ResourceLoader.load_threaded_get(yol) as Texture2D
		for e: Array in _sira.duplicate():
			if e[1] == yol:
				_sira.erase(e)
				_goster(e[0], t)
	for f: Array in _foto.duplicate():
		if konan >= KAREDE or not WorkerThreadPool.is_task_completed(f[0]):
			continue
		konan += 1
		Bekle.gorev(f[0])
		_foto.erase(f)
		if is_instance_id_valid(f[1]) and (f[2] as Dictionary).get("img") != null:
			_goster(f[1], ImageTexture.create_from_image(f[2]["img"]))
	_sira = _sira.filter(func(e: Array) -> bool: return is_instance_id_valid(e[0]))      # sayfa kapandı
	while _suren.size() < AYNI_ANDA:
		var y := _siradaki()
		if y == "":
			break
		_suren[y] = true
		if ResourceLoader.load_threaded_request(y) != OK:
			_suren.erase(y)
			_sira = _sira.filter(func(e: Array) -> bool: return e[1] != y)
	if _sira.is_empty() and _suren.is_empty() and _foto.is_empty():
		_bagli = false
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_kare)


## Ekranda görünen ilk kart; hepsi geldiyse sıradaki
static func _siradaki() -> String:
	var ilk := ""
	for e: Array in _sira:
		if _suren.has(e[1]):
			continue
		if ilk == "":
			ilk = e[1]
		var p := instance_from_id(e[0]) as Control
		if p != null and p.is_visible_in_tree() and p.get_viewport_rect().intersects(p.get_global_rect()):
			return e[1]
	return ilk


static func _goster(kimlik: int, t: Texture2D) -> void:
	if t == null or not is_instance_id_valid(kimlik):
		return
	var p := instance_from_id(kimlik) as TextureRect
	p.texture = t
	if p.is_inside_tree():
		p.create_tween().tween_property(p, "self_modulate:a", 1.0, BELIR)
	else:
		p.self_modulate.a = 1.0
