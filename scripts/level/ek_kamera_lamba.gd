extends Node
## İKİNCİ KAMERA VE LAMBALAR (ortak parça, Isik kurar): ana dünyayı aynı karede bir kamera daha çizerken (konuşma kartının arkası, ayna,
## kabinin dışı) yer yanıp sönüyordu (sahibi, 30 Aralık, ordugâh: "yerler yanıp sönüyor"; ölçüm: zemin her 2 karede bir 130 ↔ 163).
## Neden: motor (gl_compatibility) karede çizilen lambaya damga vurur ve ona bir sıra verir; damga kameraya göre ayrılmaz. Ek kameranın görüp
## oyuncunun görmediği lamba, ona bağlı büyük ağda (zemin) ana kamerada da "çizildi" sayılır, sırası ise o an dizide duran BAŞKA lambayı
## (portre stüdyosununkini) gösterir. Ek kamera her karede çizmediği için ışık bir gelir bir gider.
## Çözüm: ek kameranın gördüğü lambalar ana kameranın listesinden de düşmez (eleme dışı); kendi yerinde, kendi gücüyle kalır, görüntü
## değişmez. Listenin boyu yetmezse en uzaktakiler o süre ek kameraya görünmez. Ek kamera yokken iş yoktur. EKLAMBA0=1: eskisi

static var ACIK := not OS.has_environment("EKLAMBA0")
const YALNIZ_ANA := 1 << 18        # oyuncunun ellerinin katmanı (Player.VM_LAYER): bütün ek kameralar bunu dışarıda bırakır
const PAY := 0.5                   # m: ek kameranın sınırındaki lamba da sayılsın
const ARALIK := 6                  # kare: ek kamera dururken yoklama (taşınan fener, yeni yanan lamba)

var isik: Node                     # Isik (lambalar listesi)
var _vp: Array = []
var _isaret := {}                  # lambanın kimliği → 1 eleme dışı, 2 ek kameraya görünmez
var _kam_xf: Array = []
var _kare := 0
var _sinir := 32


func _ready() -> void:
	_sinir = int(ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights", 32))
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.connect(_cizimden_once)


func ekle(v: SubViewport) -> void:
	if not v in _vp:
		_vp.append(v)


func _cizimden_once() -> void:
	if _vp.is_empty() or not is_inside_tree():
		return
	var ana := get_viewport()
	var dunya: World3D = null
	var kam: Array = []
	for i in range(_vp.size() - 1, -1, -1):
		var v = _vp[i]
		if not is_instance_valid(v):
			_vp.remove_at(i)
			continue
		if v.render_target_update_mode == SubViewport.UPDATE_DISABLED or v.disable_3d or not v.is_inside_tree():
			continue
		var k: Camera3D = v.get_camera_3d()
		if k == null:
			continue
		if dunya == null:
			dunya = ana.find_world_3d()
		if v.find_world_3d() == dunya:
			kam.append(k)
	var ak := ana.get_camera_3d()
	if kam.is_empty() or not ACIK or ak == null or ana.disable_3d:
		if not _isaret.is_empty():
			_birak()
		_kam_xf.clear()
		return
	_kare += 1
	var xf: Array = kam.map(func(k: Camera3D) -> Transform3D: return k.global_transform)
	if xf == _kam_xf and _kare < ARALIK:
		return
	_kam_xf = xf
	_kare = 0
	_isle(ak, kam, dunya)


func _isle(ak: Camera3D, kam: Array, dunya: World3D) -> void:
	var ana_d := ak.get_frustum()
	var ek_d: Array = kam.map(func(k: Camera3D) -> Array: return k.get_frustum())
	var goz: Vector3 = (kam[0] as Camera3D).global_position
	var dolu := 0                  # ana kameranın zaten göreceği lambalar
	var yeni := {}
	var disi: Array = []           # yalnız ek kameranın gördükleri: [uzaklık, kimlik]
	for l in isik.lambalar:
		if not is_instance_valid(l) or not l.is_inside_tree() or not l.is_visible_in_tree() or l.get_world_3d() != dunya:
			continue
		var p: Vector3 = l.global_position
		var r: float = l.omni_range if l is OmniLight3D else l.spot_range
		var a := _degiyor(ana_d, p, r)
		if a:
			dolu += 1
		for d: Array in ek_d:
			if _degiyor(d, p, r + PAY):
				if a:
					yeni[l.get_instance_id()] = 1      # kenardaki lamba: motorun elemesi kutuyla, buradaki küreyle; ikisi ayrılmasın
				else:
					disi.append([p.distance_squared_to(goz), l.get_instance_id()])
				break
	if dolu + disi.size() > _sinir:
		disi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in disi.size():
		yeni[disi[i][1]] = 1 if dolu + i < _sinir else 2
	for id: int in _isaret:
		if not yeni.has(id):
			_yaz(id, 0)
	for id: int in yeni:
		if _isaret.get(id, 0) != yeni[id]:
			_yaz(id, yeni[id])
	_isaret = yeni


func _birak() -> void:
	for id: int in _isaret:
		_yaz(id, 0)
	_isaret = {}


static func _yaz(id: int, kip: int) -> void:
	var l := instance_from_id(id) as Light3D
	if l == null:
		return
	RenderingServer.instance_set_ignore_culling(l.get_instance(), kip == 1)
	RenderingServer.instance_set_layer_mask(l.get_instance(), YALNIZ_ANA if kip == 2 else l.layers)


static func _degiyor(d: Array, p: Vector3, r: float) -> bool:
	for q: Plane in d:
		if q.distance_to(p) > r:
			return false
	return true


func _exit_tree() -> void:
	_birak()
