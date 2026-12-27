extends Node3D
## Hangi bölümden şehrin ne kadarı görünüyor (yüklemede neyin gerekli olduğunun kanıtı). Dünya bir kez kurulur, kamera her bölümün
## oyuncu yerlerine konur, dört yöne bakar; şehrin batısı, doğusu ve pazar tezgâhları ayrı ayrı gizlenip değişen noktalar sayılır.
## Bölümün kendi evi, suru ve sis yoktur: sayı gerçekten görünenin ÜST SINIRIDIR. Koşu: arac/sahne_kare.sh sehirgor sehir_gor.tscn

const EN := 640
const BOY := 360
const GOZ := 1.65
## bölge: [bölümler, [yerel nokta (y: basılan yer; NAN: dünya zemini), …]]
const YER := {
	"camp": ["6 7 11 13 15 16 (ordugâh)", [Vector3(0, NAN, 4), Vector3(0, NAN, -60), Vector3(0, NAN, 90)]],
	"blachernae": ["30 30o", [Vector3(8.6, NAN, 50.5), Vector3(-18.9, NAN, -9.5), Vector3(1, 12.0, 3.6), Vector3(-30, 12.0, 3.0), Vector3(30, 12.0, 3.0)]],
	"byz_walls": ["6 13 23 24 (sur içi)", [Vector3(0, NAN, -13), Vector3(-30, NAN, 0), Vector3(12, NAN, -30), Vector3(34, 12.0, 0)]],
	"byz_aya": ["24 25 26 31o 44b (Ayasofya)", [Vector3(-14, NAN, -50), Vector3(0, NAN, -40), Vector3(-14, 16.5, -82), Vector3(0, NAN, -10)]],
	"horn_bridge": ["18 18b (köprü)", [Vector3(0.8, 0.3, -3.5), Vector3(-3, 0.3, 30), Vector3(12.6, 9.6, 62.6), Vector3(-1.7, 9.6, 62.9)]],
	"horn_wall_o": ["38o", [Vector3(0, 9.6, 62.6), Vector3(0, 0.75, 20), Vector3(0, 0.75, -4)]],
	"eyup": ["31o (Eyüp)", [Vector3(0, NAN, -10), Vector3(0, NAN, -57), Vector3(0, NAN, -90)]],
	"horn_chain": ["4 17 19 19o 29 29o", [Vector3(0, 0.75, 12), Vector3(75, 0.75, 30), Vector3(0, 0.7, 1), Vector3(-40, 0.75, 60)]],
	"petrion": ["39o", [Vector3(0, NAN, 3.4), Vector3(0, NAN, -30), Vector3(-1, NAN, -40), Vector3(0, 3.0, -20)]],
	"galata": ["10g 13 27", [Vector3(-22, 0.1, -4), Vector3(8, 27.0, -58), Vector3(19, 0.75, 7), Vector3(0, 0.1, -40)]],
	"springs": ["17o", [Vector3(1.6, 0.05, -3.6), Vector3(12.6, 0.05, -1.5), Vector3(-40, 0.05, -30)]],
	"slipway": ["2", [Vector3(0, NAN, -20), Vector3(0, NAN, -125), Vector3(0, NAN, 6)]],
}

var _sv: SubViewport
var _kam: Camera3D
var _dunya: SiegeField
var _n := {}


func _ready() -> void:
	SiegeField.world_on = true
	IstBaglama.acik = false
	get_viewport().disable_3d = true
	var t := Time.get_ticks_msec()
	_dunya = World1453.build(self, "landwalls", [], false)
	print("SEHIRGOR dunya_ms=", Time.get_ticks_msec() - t)
	for n in get_tree().get_nodes_in_group("sonra_kur"):
		n.call("bitir")
	for i in 30:
		await get_tree().process_frame
	_ayir(_dunya, false)
	print("SEHIRGOR parca ", _n)
	_sv = SubViewport.new()
	_sv.size = Vector2i(EN, BOY)
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sv.world_3d = get_viewport().find_world_3d()
	add_child(_sv)
	_kam = Camera3D.new()
	_kam.fov = 59.0      # yatayda 90°: dört yön tam çember
	_kam.far = 6000.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8fb0d8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	_kam.environment = e
	_sv.add_child(_kam)
	_kam.current = true
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/gece28/HIZ/gor")
	for b: String in YER:
		await _bolge(b)
	get_tree().quit()


## 1: şehir dışı, 2: şehrin batısı (z > −700), 4: doğusu, 8: tezgâhlar
func _ayir(n: Node, tez: bool) -> void:
	tez = tez or n.is_in_group("sonra_kur")
	if n is VisualInstance3D and not n is Light3D:
		var v := n as VisualInstance3D
		var c := _dunya.global_transform.affine_inverse() * (v.global_transform * v.get_aabb()).get_center()
		var k := 1
		if tez:
			k = 8
		elif World1453.in_city(c.x, c.z, 12.0) and v.get_aabb().size.length() < 700.0:
			k = 2 if c.z > -700.0 else 4
		v.layers = k
		_n[k] = int(_n.get(k, 0)) + 1
	for c in n.get_children():
		_ayir(c, tez)


func _al(maske: int) -> PackedByteArray:
	_kam.cull_mask = maske
	RenderingServer.force_draw(false)
	return _sv.get_texture().get_image().get_data()


func _fark(a: PackedByteArray, b: PackedByteArray) -> float:
	var f := 0
	var ad := a.size() / (EN * BOY)
	for i in range(0, a.size(), ad * 3):
		if absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) + absi(a[i + 2] - b[i + 2]) > 18:
			f += 1
	return 300.0 * f / float(EN * BOY)


func _zemin(x: float, z: float) -> float:
	if World1453.in_city(x, z):
		return HornWorld.east_surf(x, z) if z < -700.0 else SiegeField.city_surf(x, z)
	return HornWorld.north_surf(x, z) if x < World1453.horn_n_x(z) + 10.0 else SiegeField.surf(x, z)


func _bolge(b: String) -> void:
	var xf := World1453.region(b)
	var no := 0
	for p: Vector3 in YER[b][1]:
		var w: Vector3 = xf * Vector3(p.x, 0.0 if is_nan(p.y) else p.y, p.z)
		var zem := _zemin(w.x, w.z)
		if is_nan(p.y):
			w.y = zem
		_kam.global_position = _dunya.global_transform * (w + Vector3(0, GOZ, 0))
		for k in 2:
			await get_tree().process_frame
		var en := [0.0, 0.0, 0.0]
		var iyi := 0.0
		for y in 4:
			_kam.global_basis = _dunya.global_basis * Basis(Vector3.UP, y * PI * 0.5)
			var tam := _al(15)
			var im := _sv.get_texture().get_image()
			var f := [_fark(tam, _al(13)), _fark(tam, _al(11)), _fark(tam, _al(7))]
			for k in 3:
				en[k] = maxf(en[k], f[k])
			if f[0] + f[1] > iyi:
				iyi = f[0] + f[1]
				im.save_jpg("C:/oyun/kare/gece28/HIZ/gor/%s_%d.jpg" % [b, no], 0.8)
		print("SEHIRGOR %s [%s] nokta %d y=%.1f zemin=%.1f · bati=%%%.2f dogu=%%%.2f tezgah=%%%.3f" % [b, YER[b][0], no, w.y, zem, en[0], en[1], en[2]])
		no += 1
