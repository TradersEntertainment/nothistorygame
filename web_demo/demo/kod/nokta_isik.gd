class_name NoktaIsik
extends Node
## NOKTA IŞIK: meşale, ateş, patlama. Motorun lambası yerine bütün ışıklı gölgelendiricilerin okuduğu iki küresel değer (isik.gdshaderinc
## is_nokta): yeni derleme yok, fazladan geçiş yok. Ekranda aynı anda en çok 4 ışık; fazlası varsa kameraya göre en etkili dördü yazılır.
##   NoktaIsik.koy("gedik_sol", Vector3(-5, 5, 15), 12.0, Color(1, 0.6, 0.25), 2.0)     # her kare çağrılabilir (yer ve güç değişir)
##   NoktaIsik.kaldir("gedik_sol")  ·  NoktaIsik.temizle()
## titre: 0..1 alev titremesi. Renk sRGB verilir. once: true ise elenmez (patlama, yüz ışığı)

static var _l := {}            # ad → [yer, menzil, Color doğrusal, güç, titre, önce, son yazılan güç]
static var _n: NoktaIsik
var _t := 0.0


static func koy(ad: String, yer: Vector3, menzil: float, renk: Color, guc: float, titre := 0.0, once := false) -> void:
	if not is_instance_valid(_n):
		_n = NoktaIsik.new()
		_n.name = "NoktaIsik"
		_n.process_priority = 50
		(Engine.get_main_loop() as SceneTree).root.add_child(_n)
	var k: float = _l[ad][6] if _l.has(ad) else 0.0
	_l[ad] = [yer, menzil, renk.srgb_to_linear(), guc, titre, once, k]


static func kaldir(ad: String) -> void:
	_l.erase(ad)
	if _l.is_empty():
		_sifir()


static func temizle() -> void:
	_l.clear()
	_sifir()


static func _sifir() -> void:
	RenderingServer.global_shader_parameter_set("is_nyer", Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO))


func _process(dt: float) -> void:
	if _l.is_empty():
		return
	_t += dt
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var o := kam.global_position
	var on := -kam.global_transform.basis.z
	var s: Array = []
	for ad: String in _l:
		var q: Array = _l[ad]
		var d: Vector3 = q[0] - o
		var u := d.length()
		var ark := maxf(0.0, -d.dot(on) - float(q[1]))      # menzili kameranın önüne hiç değmeyen ışık gereksizdir
		s.append([1e9 if q[5] else float(q[3]) * float(q[1]) / (4.0 + u + ark * 20.0), ad])
	s.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var y: Array[Vector4] = []
	var r: Array[Vector4] = []
	for i in s.size():
		var q: Array = _l[s[i][1]]
		q[6] = move_toward(q[6], 1.0 if i < 4 else 0.0, dt * 5.0) if not q[5] else 1.0      # sıradan düşen ışık birden sönmesin
		if i >= 4:
			continue
		var g: float = q[3] * q[6]
		if q[4] > 0.0:
			var a := _t * 9.0 + float(hash(s[i][1]) % 100)
			g *= 1.0 + q[4] * (0.5 * sin(a) + 0.32 * sin(a * 2.7 + 1.0) + 0.18 * sin(a * 6.1))
		var c: Color = q[2]
		y.append(Vector4(q[0].x, q[0].y, q[0].z, q[1]))
		r.append(Vector4(c.r * g, c.g * g, c.b * g, 0.0))
	while y.size() < 4:
		y.append(Vector4(0, -1000, 0, 0.0))
		r.append(Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("is_nyer", Projection(y[0], y[1], y[2], y[3]))
	RenderingServer.global_shader_parameter_set("is_nrenk", Projection(r[0], r[1], r[2], r[3]))
