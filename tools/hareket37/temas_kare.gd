extends Node
## G38 temas kareleri: deneme projesine autoload olarak takılır, ÜRÜNE GİRMEZ (TEMASKARE=<jpg> yoksa kendini siler). Eli bir şeye
## değen herkesi (Rig.temas: Stage.grip, OarGrip) ve TEMASKARE_KIM (virgüllü alt dizeler: model adı, düğüm adı) verilenleri
## dört yandan bir kez çeker; sayfa: kişi başına bir satır.
var _cik := ""
var _kim: PackedStringArray = []
var _t := {}
var _bitti := {}
var _satir: Array[Image] = []
var _sv: SubViewport
var _kam: Camera3D
var _is: Array = []      # [kişi, açı sırası, bekleme, satır]
var YON := [0.55, -0.55, 1.45, 3.0]
var BOY := 420
## TEMASKARE_GOZ=<m>: oyuncunun gördüğü gibi (göz 1,62 m, görüş 72 derece, kişiye <m> uzaktan; iki yön; kare 900)
var _goz := float(OS.get_environment("TEMASKARE_GOZ")) if OS.has_environment("TEMASKARE_GOZ") else 0.0
var _en_cok := 12
var _tekrar := 0.0       # > 0: aynı kişi bu kadar sonra yeniden çekilir (TEMASKARE_TEKRAR)
var _bekle := 0.7        # el değdikten bu kadar sonra çekilir (TEMASKARE_BEKLE)
var _yuk_iste := OS.has_environment("TEMASKARE_YUK")
var _yuk_t := {}
var _hiz := 1.0          # dört açı aynı anı göstersin diye çekim boyunca zaman durur; eski hız burada

func _ready() -> void:
	_cik = OS.get_environment("TEMASKARE")
	if _cik == "":
		queue_free()
		return
	_kim = OS.get_environment("TEMASKARE_KIM").to_lower().split(",", false)
	if OS.has_environment("TEMASKARE_N"):
		_en_cok = int(OS.get_environment("TEMASKARE_N"))
	if OS.has_environment("TEMASKARE_BEKLE"):
		_bekle = float(OS.get_environment("TEMASKARE_BEKLE"))
	if OS.has_environment("TEMASKARE_TEKRAR"):
		_tekrar = float(OS.get_environment("TEMASKARE_TEKRAR"))
	process_priority = 1000000
	if _goz > 0.0:
		YON = [0.5, -0.75]
		BOY = 900
	_sv = SubViewport.new()
	_sv.size = Vector2i(BOY, BOY)
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sv)
	_kam = Camera3D.new()
	_kam.fov = 72.0 if _goz > 0.0 else 38.0
	_kam.near = 0.05
	_kam.far = 60.0
	_sv.add_child(_kam)
	_kam.current = true

func _process(dt: float) -> void:
	if not _is.is_empty():
		_cek()
		return
	if _satir.size() >= _en_cok:
		return
	var ana := get_viewport().get_camera_3d()
	for gd: Node in get_tree().root.find_children("GDeri", "", true, false):
		var rig = gd.get("rig")
		var kisi = gd.get("kisi")
		var sk = gd.get("skel")
		if rig == null or kisi == null or sk == null or not is_instance_valid(sk) or not (sk as Skeleton3D).is_visible_in_tree():
			continue
		var id: int = kisi.get_instance_id()
		if _bitti.has(id):
			continue
		var var_mi := false
		if _kim.is_empty():
			for t: Array in rig.temas:
				var_mi = var_mi or (not t.is_empty() and Engine.get_process_frames() - int(t[5]) <= 2)
		else:
			for k in _kim:
				var_mi = var_mi or str(gd.get("ad")).to_lower().contains(k) or str(kisi.name).to_lower().contains(k)
		if _yuk_iste:      # yalnız yük taşırken ve bıraktıktan 3 sn sonrasına dek
			var y = kisi.get("_carried")
			if y != null and is_instance_valid(y) and (OS.get_environment("TEMASKARE_YUK") != "koy" or y.has_meta("sini_koy")):
				_yuk_t[id] = 3.0      # "koy": yalnız yerine bırakırken (Person.put_carry) ve sonrası
			_yuk_t[id] = float(_yuk_t.get(id, 0.0)) - dt
			var_mi = var_mi and _yuk_t[id] > 0.0
		if not var_mi or ana == null or ana.global_position.distance_to(kisi.global_position) > 45.0:
			continue
		_t[id] = float(_t.get(id, 0.0)) + dt
		if _t[id] < _bekle:
			continue
		if _tekrar > 0.0:
			_t[id] = _bekle - _tekrar
		else:
			_bitti[id] = true
		_is = [kisi, 0, 0, Image.create(BOY * YON.size(), BOY, false, Image.FORMAT_RGB8), str(gd.get("ad"))]
		_hiz = Engine.time_scale
		Engine.time_scale = 0.0005      # tam sıfırda Tween işlemez: Stage.grip_hold tutuşu düşüyor, el havada görünüyordu
		return

func _cek() -> void:
	var k = _is[0]
	if not is_instance_valid(k) or not (k as Node3D).is_inside_tree():
		_is = []
		Engine.time_scale = _hiz
		return
	var n := k as Node3D
	var p := n.global_position + Vector3.UP * 1.0 + n.global_basis.z.normalized() * 0.25
	var uz := 2.6
	if OS.has_environment("TEMASKARE_EL"):      # iki elin değdiği yerin yakını
		var top := Vector3.ZERO
		var say := 0
		for t: Array in n.get("rig").temas:
			if not t.is_empty():
				top += ((t[0] as Node3D).global_transform * (t[1] as Vector3)) if t[0] != null else (t[1] as Vector3)
				say += 1
		if say > 0:
			p = top / say
			uz = float(OS.get_environment("TEMASKARE_EL"))
	_kam.global_position = p + n.global_basis.z.normalized().rotated(Vector3.UP, YON[_is[1]]) * uz + Vector3.UP * 0.13 * uz
	if _goz > 0.0:
		_kam.global_position = n.global_position + n.global_basis.z.normalized().rotated(Vector3.UP, YON[_is[1]]) * _goz + Vector3.UP * 1.62
	_kam.look_at(p)
	var ana := get_viewport().get_camera_3d()
	if ana:
		_kam.environment = ana.environment
		_kam.attributes = ana.attributes
	_is[2] += 1
	if _is[2] < 4:
		return
	var im := _sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	(_is[3] as Image).blit_rect(im, Rect2i(0, 0, BOY, BOY), Vector2i(int(_is[1]) * BOY, 0))
	_is[1] += 1
	_is[2] = 0
	if _is[1] < YON.size():
		return
	_satir.append(_is[3])
	print("TEMASKARE %d %s %s" % [_satir.size(), _is[4], n.get_path()])
	_is = []
	Engine.time_scale = _hiz
	var at := Image.create(BOY * YON.size(), BOY * _satir.size(), false, Image.FORMAT_RGB8)
	for i in _satir.size():
		at.blit_rect(_satir[i], Rect2i(0, 0, BOY * YON.size(), BOY), Vector2i(0, i * BOY))
	at.save_jpg(_cik, 0.88)
