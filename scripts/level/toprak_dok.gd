extends RefCounted
## TOPRAK DÖKÜLMESİ: kazmanın, sarsıntının, göçüğün kopardığı yuvarlak topaklar öne dökülür, yerde bir kez seker, sonra silinir.
##   ToprakDok.dok(self, yer, {"adet": 9})      # yer: koptuğu nokta, host'un uzayında
##   ToprakDok.parca(self, boy, dunya_yeri, 0.2)      # tek topak, kendin oynatırsın (göçük, yıkılan duvar); son sayı koyuluk
## Ayarlar: AYAR tablosu. mal: malzemeler (boşsa toprak dokusu, üç koyulukta)

const Lagim := preload("res://scripts/level/lagim_model.gd")
const AYAR := {
	"adet": 9, "boy": Vector2(0.05, 0.15), "mal": [],
	"sac": 0.5, "dus_x": 0.7, "dus_z": Vector2(0.35, 1.3), "zemin": 0.0,      # kopma yayılımı, düşeceği yer (m), yerin yüksekliği
	"gecikme": 0.47, "sure": Vector2(0.42, 0.62), "kal": 9.0,
}
const CESIT := 5

static var _ag: Array[ArrayMesh] = []
static var _mal: Array = []


static func dok(host: Node3D, yer: Vector3, degis := {}) -> void:
	if Stage.fast() or not host.is_inside_tree():
		return
	var a := AYAR.merged(degis, true)
	var mal: Array = a["mal"]
	if mal.is_empty():
		if _mal.is_empty():
			for k in 3:
				_mal.append(Lagim.mat_topak(0.05 + 0.16 * k))
		mal = _mal
	var kap := Node3D.new()
	host.add_child(kap)
	var boy: Vector2 = a["boy"]
	var dz: Vector2 = a["dus_z"]
	var sr: Vector2 = a["sure"]
	for k in int(a["adet"]):
		var m := MeshInstance3D.new()
		m.mesh = topak(k % CESIT)
		m.material_override = mal[k % mal.size()]
		var b := randf_range(boy.x, boy.y) * (1.0 if k % 3 else 0.6)
		m.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3(b, b * 0.8, b * 0.9))
		m.position = yer + Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * float(a["sac"])
		kap.add_child(m)
		var son := Vector3(yer.x + randf_range(-1.0, 1.0) * float(a["dus_x"]), float(a["zemin"]) + b * 0.3, yer.z + randf_range(dz.x, dz.y))
		var h0 := m.position
		var b0 := m.basis
		var tw := m.create_tween()
		tw.tween_interval(randf() * float(a["gecikme"]))
		tw.tween_method(func(t: float) -> void:
			m.position = Vector3(lerpf(h0.x, son.x, t), maxf(lerpf(h0.y, son.y, t * t) + 0.12 * sin(PI * minf(t * 1.4, 1.0)), son.y), lerpf(h0.z, son.z, t))
			m.basis = Basis(Vector3(0.8, 0.3, 0.5).normalized(), 3.4 * (t - 0.3 * t * t)) * b0, 0.0, 1.0, randf_range(sr.x, sr.y))
		tw.tween_method(func(t: float) -> void: m.position = son + Vector3(0.0, 0.06 * sin(PI * t), 0.05 * t), 0.0, 1.0, 0.18)
	host.get_tree().create_timer(float(a["kal"]), false).timeout.connect(func() -> void:
		if is_instance_valid(kap):
			kap.queue_free())


## Tek topak; boy metre olarak eni, yüksekliği, derinliği. Olduğu yerde durur, hareketi ve ömrü çağıranındır
static func parca(host: Node3D, boy: Vector3, dunya: Vector3, koyu := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = topak(randi() % CESIT)
	m.material_override = Lagim.mat_topak(koyu)
	m.scale = boy
	m.rotation = Vector3(randf(), randf(), randf()) * TAU
	host.add_child(m)
	m.global_position = dunya
	return m


## Yumru yumru toprak topağı (çapı 1 m, ölçeklenir): düz yüzü yok, havada dönerken küp gibi görünmez
static func topak(cesit: int) -> ArrayMesh:
	while _ag.size() <= cesit:
		var n := FastNoiseLite.new()
		n.seed = 71 + _ag.size() * 13
		n.frequency = 1.0
		var kure := SphereMesh.new()
		kure.radius = 0.5
		kure.height = 1.0
		kure.radial_segments = 16
		kure.rings = 9
		var dz := kure.get_mesh_arrays()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		for i: int in dz[Mesh.ARRAY_INDEX]:
			var v: Vector3 = (dz[Mesh.ARRAY_VERTEX][i] as Vector3).snappedf(0.0001)
			st.add_vertex(v * (1.0 + 0.42 * n.get_noise_3dv(v * 2.6) + 0.20 * n.get_noise_3dv(v * 7.0 + Vector3.ONE * 5.0)))
		st.index()
		st.generate_normals()
		_ag.append(st.commit())
	return _ag[cesit]
