extends RefCounted
## SUR GEDİĞİ: topla yıkılmış surun ağzı ve arkasına çekilen toprak set. Duvar iki uçta kırık omuz gibi kalır, moloz öne akar; setin
## toprağı engebelidir, içine ağaç gövdeleri örülmüştür, üstünde onaranlar ve nöbetçiler durur.
## Kurulum:  SurGedigi.kur(host, Transform3D yer, {"en": 18.0})   # yerel x sur boyunca (orta 0), +z saldırılan yan, z 0 duvarın dış yüzü, y 0 zemin
## Ayarlar:  VARSAYILAN tablosu; "kim" [[x oranı −1…1, z, dönüş, Crowd tanımı], …] setin üstündekiler · "kati" true: üstüne çıkılır

const Moloz := preload("res://scripts/level/moloz.gd")
const Kutuk := preload("res://scripts/level/kutuk.gd")
const BurcNobeti := preload("res://scripts/level/burc_nobeti.gd")
const VARSAYILAN := {
	"en": 18.0,            # açıklık (m)
	"boy": 4.55,           # setin yüksekliği
	"omuz": 3.0,           # iki uçta duvardan kalan kırık omuzun set üstündeki boyu
	"kalin": 3.2,          # setin kalınlığı (duvarın dış yüzünden geriye)
	"yamac": 4.6,          # molozun öne aktığı mesafe
	"toprak": Color("6e604c"),      # gündüz uzaktan altın sarısı okunmasın: taşa yakın, soluk
	"tas": 190, "parca": 14, "govde": 16,      # saçılan taş, yamaçtaki duvar parçası, ağaç gövdesi
	"kim": [], "kati": false, "tohum": 1453,
}


static func kur(host: Node3D, yer: Transform3D, ayar := {}) -> Node3D:
	var a := VARSAYILAN.duplicate()
	a.merge(ayar, true)
	var kok := Node3D.new()
	kok.name = "SurGedigi"
	host.add_child(kok)
	kok.transform = yer
	if not a["kati"]:
		kok.set_meta("no_walk", true)
	var h: float = float(a["en"]) * 0.5
	var nz := FastNoiseLite.new()
	nz.seed = int(a["tohum"])
	nz.frequency = 0.16
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a["tohum"]) * 2 + 1
	var yuk := _yuzey.bind(a, nz)
	_toprak(kok, a, h, yuk)
	_moloz(kok, a, h, yuk, rng)
	_govdeler(kok, a, h, yuk, rng)
	var kim: Array = []
	for k: Array in a["kim"]:
		var x := float(k[0]) * h
		kim.append([Transform3D(Basis(Vector3.UP, float(k[2])), Vector3(x, float(yuk.call(x, float(k[1]))) - 0.04, float(k[1]))), k[3]])
	if not kim.is_empty():
		BurcNobeti.kipirdat(kok, Crowd.place(kok, kim, true, false, null, "saf"))
	return kok


## Setin ve moloz yamacının (x, z)'deki yüksekliği
static func _yuzey(x: float, z: float, a: Dictionary, nz: FastNoiseLite) -> float:
	var t := absf(x) / (float(a["en"]) * 0.5)
	var tepe := float(a["boy"]) + float(a["omuz"]) * pow(minf(t, 1.0), 6.0) + 0.55 * nz.get_noise_2d(x * 1.6, 3.0)
	var arka := -float(a["kalin"])
	var y := tepe
	if z > 0.0:
		y = lerpf(tepe, -0.3, pow(clampf(z / (float(a["yamac"]) + 0.9 * nz.get_noise_1d(x * 2.0)), 0.0, 1.0), 0.8))
	elif z < arka + 0.7:      # setin arka kenarı
		y = lerpf(tepe * 0.8, tepe, clampf((z - arka) / 0.7, 0.0, 1.0))
	y += 0.42 * nz.get_noise_2d(x * 3.1, z * 3.1)
	return lerpf(y, -0.4, smoothstep(1.0, 1.35, t))      # iki yanda surun dibine söner


static func _toprak(kok: Node3D, a: Dictionary, h: float, yuk: Callable) -> void:
	var nx := maxi(12, int(h * 2.0 * 2.4))
	const NZ := 16
	var x0 := -h * 1.36
	var dx := h * 2.72 / nx
	var z0 := -float(a["kalin"])
	var z1 := float(a["yamac"]) + 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NZ + 1:
		for i in nx + 1:
			var x := x0 + dx * i
			var z := lerpf(z0, z1, float(j) / NZ)
			st.add_vertex(Vector3(x, float(yuk.call(x, z)), z))
	for j in NZ:
		for i in nx:
			var q := j * (nx + 1) + i
			for v: int in [q, q + 1, q + nx + 1, q + 1, q + nx + 2, q + nx + 1]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_Gedik"
	mi.mesh = st.commit()
	var mat := Moloz.toprak_mat(a["toprak"]).duplicate() as ShaderMaterial      # ortak malzeme rengi sarıya çekiyor
	mat.set_shader_parameter("ipucu", a["toprak"])
	mi.material_override = mat
	kok.add_child(mi)
	if a["kati"]:
		mi.create_trimesh_collision()


## Uçlarda basamak basamak kopmuş örgü (kırık omuz), yamaçta yuvarlanmış parçalar ve taş serpintisi
static func _moloz(kok: Node3D, a: Dictionary, h: float, yuk: Callable, rng: RandomNumberGenerator) -> void:
	var parca: Array = []
	for uc: float in [-1.0, 1.0]:
		for k in 9:
			var x := uc * (h - 0.35 - 0.42 * k)
			var z: float = [-0.6, -1.9, 0.5][k % 3]
			parca.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.1), rng.randf_range(-0.5, 0.5), -uc * rng.randf_range(0.05, 0.5))) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.0, 1.35)),
				Vector3(x, float(yuk.call(x, z)) + 0.25, z)))
	for k in int(a["parca"]):
		var x := rng.randf_range(-h + 0.5, h - 0.5)
		var z := rng.randf_range(0.36, 1.0) * float(a["yamac"])
		parca.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.3), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), Vector3(x, float(yuk.call(x, z)) + 0.15, z)))
	Moloz.parcalar(kok, parca)
	var tas: Array = []
	for k in int(a["tas"]):
		var x := rng.randf_range(-h - 1.6, h + 1.6)
		var z := 0.5 + (float(a["yamac"]) + 1.0) * sqrt(rng.randf())
		tas.append([Vector3(x, maxf(float(yuk.call(x, z)), 0.0), z), rng.randf_range(0.28, 0.85), k % 6 == 0])
	Moloz.serp(kok, tas, rng, "Tas_Gedik")


## Toprağa örülen ağaç gövdeleri: üçte ikisinin ucu dışarı bakar, gerisi yamaca uzunlamasına yatar. Tek kütük ağı çoğaltılır
static func _govdeler(kok: Node3D, a: Dictionary, h: float, yuk: Callable, rng: RandomNumberGenerator) -> void:
	var n := int(a["govde"])
	if n <= 0:
		return
	var ornek := Kutuk.kur(kok, [[Vector3(0, -1.5, 0), Vector3(0, 1.5, 0), 0.17]], 7)
	var ag := ornek.mesh
	for k in ag.get_surface_count():
		ag.surface_set_material(k, ornek.get_surface_override_material(k))
	ornek.queue_free()
	var dik := n * 2 / 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag
	mm.instance_count = n
	for k in n:
		if k < dik:
			var x := lerpf(-h + 1.6, h - 1.6, float(k) / maxi(dik - 1, 1)) + rng.randf_range(-0.3, 0.3)
			var z: float = [1.4, 2.3][k % 2]
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, PI * 0.5 + 0.12), Vector3(x, float(yuk.call(x, z)) - 0.1, z - 0.75)))
		else:
			var x := lerpf(-h + 2.5, h - 2.5, float(k - dik) / maxi(n - dik - 1, 1))
			var z: float = [1.0, 3.0][k % 2]
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.1, 0.1)), Vector3(x, float(yuk.call(x, z)) + 0.1, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GedikAgaclari"
	mmi.multimesh = mm
	kok.add_child(mmi)
