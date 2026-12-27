extends Node3D
## Çağlar salonundaki yılların sarmal masası: oymalı ceviz masa, pirinç gravürlü dünya haritası, iki tur yükselen yol,
## yirmi yılın maketi (DoorScenes'in küçültülmüşü), mine yıl levhaları, tepede dönen küre ve buharlı oyuncak tren.
## Tren kayalık tünelden (zamanın başı) çıkar, 1453'te rayın üstündeki kırmızı bantta takılıp bekler, tuğla tünelde (2150) kaybolur.
## Modeller: arac/buro_kapi/masa.py, tren.py, dunya.py (ölçüler sarmal.py ile AYNI olmalı).

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const DoorScenes := preload("res://scripts/level/door_scenes.gd")
const KLASOR := "res://assets/models/buro_kapi/"
# Yolun orta çizgisi: yarıçap, yükseklik, ilk açı (x = sin a * r, z = cos a * r), tur
const R0 := 1.365
const R1 := 0.540
const H0 := 1.030
const H1 := 1.560
const A0 := 1.10
const TUR := 2.0
const RAY := -0.125          # rayın orta çizgiden içe kayması
const EKSEN := 0.0155        # ray üstünün yol yüzünden yüksekliği
const YARIM := 0.44          # ilk ve son maketin yolun ucuna uzaklığı (ray boyunca)
const MAKET := 0.34          # kapı sahnelerinin buradaki ölçeği
const MAKET_DISA := 0.060
const KURE_Y := 2.060
const EGIM := -23.4          # küre ekseninin yatıklığı (derece); pirinç meridyen aynı eğimde
const HIZ := 0.20            # trenin hızı (m/sn)
# Tren: parça -> yeri. Vagon başına ön ve arka dingilin gövde sıfırına uzaklığı
const ARABA := [["loko", 0.0, 0.048, -0.027], ["komur", -0.1035, 0.017, -0.017], ["vagon1", -0.1945, 0.029, -0.029], ["vagon2", -0.3025, 0.029, -0.029]]
const RB := 0.0128           # büyük teker
const RK := 0.0082           # küçük teker
const KOL := 0.0068          # biyelin takıldığı pimin aksa uzaklığı
const AKS_ON := 0.0060
const DINGIL := 0.0330
const PISTON_Y := 0.0150
const PISTON_KOLU := 0.0300
const BURUN := 0.0715        # lokomotifin burnu
const BACA := Vector3(0.052, 0.080, 0.0)

var kure: Node3D
var uzun := 0.0              # rayın boyu
var bant_s := 0.0            # kırmızı bandın yeri (ray boyunca)
var _t_of: PackedFloat32Array
var _isk: Skeleton3D
var _kemik := {}             # ad -> kemik no
var _buhar: CPUParticles3D
var _bant := 0.0


static func hazir() -> bool:
	return ResourceLoader.exists(KLASOR + "masa.glb") and ResourceLoader.exists(KLASOR + "tren.glb")


static func nokta(t: float, w := 0.0, h := 0.0) -> Vector3:
	var a := A0 - t * TUR * TAU
	var r := lerpf(R0, R1, t) + w
	return Vector3(sin(a) * r, lerpf(H0, H1, t) + h, cos(a) * r)


## Ray boyu (metre) -> t
func _t(s: float) -> float:
	var x := clampf(s / uzun, 0.0, 1.0) * (_t_of.size() - 1)
	var i := mini(int(x), _t_of.size() - 2)
	return lerpf(_t_of[i], _t_of[i + 1], x - i)


func yil_s(i: int, n: int) -> float:
	return YARIM + (uzun - 2.0 * YARIM) * i / (n - 1.0)


func kur(yillar: Array, dur: bool) -> void:
	_ray_olc()
	var masa := SahneAc.ornek(KLASOR + "masa.glb")
	for n: MeshInstance3D in masa.find_children("*", "MeshInstance3D", true, false):
		# Sade kopyaları (LOD) at: düz yüzlerde harita ve yazı bükülüyordu
		var tam := ArrayMesh.new()
		tam.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, n.mesh.surface_get_arrays(0))
		n.mesh = tam
		if n.name.begins_with("levha"):
			var lm := StandardMaterial3D.new()
			lm.albedo_texture = load(KLASOR + "levha.jpg")
			lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			lm.roughness = 0.28
			n.material_override = lm
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			n.material_override = _malzeme("masa")
	add_child(masa)
	_kure_kur()
	for i in yillar.size():
		var t := _t(yil_s(i, yillar.size()))
		var st := Node3D.new()
		st.position = nokta(t, MAKET_DISA, 0.001)
		st.rotation.y = A0 - t * TUR * TAU
		st.scale = Vector3.ONE * MAKET
		add_child(st)
		DoorScenes.build(String(yillar[i]), st)
	bant_s = yil_s(yillar.find("1453"), yillar.size()) - 0.182
	_tren_kur()
	var durak := bant_s - BURUN - 0.010
	tren(durak)
	if dur:
		return
	var tw := create_tween().set_loops()
	tw.tween_method(tren, 0.05, durak - 0.25, (durak - 0.30) / HIZ)
	tw.tween_method(tren, durak - 0.25, durak, 0.25 / HIZ * PI / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.5)
	tw.tween_callback(Audio.sfx.bind("stamp", -24.0, 1.4))
	tw.tween_method(_bant_ac, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(tren, durak, durak + 0.25, 0.25 / HIZ * PI / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_method(tren, durak + 0.25, durak + 0.80, 0.55 / HIZ)
	tw.parallel().tween_method(_bant_ac, 1.0, 0.0, 0.8).set_delay(0.50 / HIZ)      # son vagon geçince bant yerine döner
	tw.tween_method(tren, durak + 0.80, uzun + 0.22, (uzun - durak - 0.58) / HIZ)
	tw.tween_interval(2.0)


func _ray_olc() -> void:
	var n := 1600
	var s := PackedFloat32Array([0.0])
	var p := nokta(0.0, RAY)
	for i in range(1, n + 1):
		var q := nokta(float(i) / n, RAY)
		s.append(s[i - 1] + p.distance_to(q))
		p = q
	uzun = s[n]
	_t_of = PackedFloat32Array()
	var j := 0
	for i in 1001:
		var x := uzun * i / 1000.0
		while j < n - 1 and s[j + 1] < x:
			j += 1
		_t_of.append((j + clampf((x - s[j]) / (s[j + 1] - s[j]), 0.0, 1.0)) / n)


static func _malzeme(ad: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = load(KLASOR + ad + "_doku.jpg")
	m.metallic = 1.0
	m.metallic_texture = load(KLASOR + ad + "_orm.jpg")
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.roughness = 1.0
	m.roughness_texture = m.metallic_texture
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(KLASOR + ad + "_nor.jpg")
	return m


func _kure_kur() -> void:
	kure = Node3D.new()
	kure.name = "Kure"
	kure.position.y = KURE_Y
	kure.rotation_degrees.x = EGIM
	add_child(kure)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.radial_segments = 36
	sm.rings = 16
	mi.mesh = sm
	mi.rotation.y = 1.137      # açılışta Akdeniz salonun girişine baksın
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(KLASOR + "kure.jpg")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.38
	mi.material_override = m
	kure.add_child(mi)


## Bütün parçalar tek ağda, her parça kendi kemiğinde: tekerler, biyeller ve bant dönerken bile tek çizim çağrısı
func _tren_kur() -> void:
	var kok := SahneAc.ornek(KLASOR + "tren.glb")
	var par := {}
	for n: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		par[String(n.name)] = n.mesh.surface_get_arrays(0)
	kok.free()
	if par.is_empty():      # model açılamadı: masa trensiz durur
		return
	var dizi: Array[Array] = []      # [kemik adı, parça]
	for a: Array in ARABA:
		dizi.append([a[0], a[0]])
	dizi.append_array([["b0", "aks_b"], ["b1", "aks_b"], ["k0", "aks_k"], ["biyel-1", "biyel"], ["biyel1", "biyel"], ["kol-1", "pistonkolu"], ["kol1", "pistonkolu"], ["bant", "bant"]])
	for v in range(1, 4):
		for q in 2:
			dizi.append(["k%d%d" % [v, q], "aks_k"])
	_isk = Skeleton3D.new()
	_isk.name = "Tren"
	add_child(_isk)
	var deri := Skin.new()
	var ver := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var kem := PackedInt32Array()
	var agr := PackedFloat32Array()
	var ix := PackedInt32Array()
	for d: Array in dizi:
		var k := _isk.add_bone(String(d[0]).replace("-", "s"))
		_kemik[d[0]] = k
		deri.add_bind(k, Transform3D.IDENTITY)
		var a: Array = par[d[1]]
		var ilk := ver.size()
		ver.append_array(a[Mesh.ARRAY_VERTEX])
		nor.append_array(a[Mesh.ARRAY_NORMAL])
		tan.append_array(a[Mesh.ARRAY_TANGENT])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		for i in ver.size() - ilk:
			kem.append_array([k, 0, 0, 0])
			agr.append_array([1.0, 0.0, 0.0, 0.0])
		for i: int in a[Mesh.ARRAY_INDEX]:
			ix.append(ilk + i)
	var y: Array = []
	y.resize(Mesh.ARRAY_MAX)
	y[Mesh.ARRAY_VERTEX] = ver
	y[Mesh.ARRAY_NORMAL] = nor
	y[Mesh.ARRAY_TANGENT] = tan
	y[Mesh.ARRAY_TEX_UV] = uv
	y[Mesh.ARRAY_BONES] = kem
	y[Mesh.ARRAY_WEIGHTS] = agr
	y[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, y)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.skin = deri
	mi.material_override = _malzeme("tren")
	mi.custom_aabb = AABB(Vector3(-1.5, 0.95, -1.5), Vector3(3.0, 0.9, 3.0))
	_isk.add_child(mi)
	mi.skeleton = NodePath("..")
	_bant_ac(0.0)
	_buhar = CPUParticles3D.new()
	_buhar.amount = 9
	_buhar.lifetime = 1.5
	_buhar.local_coords = false
	_buhar.direction = Vector3.UP
	_buhar.spread = 14.0
	_buhar.initial_velocity_min = 0.05
	_buhar.initial_velocity_max = 0.09
	_buhar.gravity = Vector3(0, 0.02, 0)
	_buhar.angle_min = -180.0
	_buhar.angle_max = 180.0
	_buhar.scale_amount_min = 0.8
	_buhar.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.28))
	c.add_point(Vector2(1.0, 1.0))
	_buhar.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.97, 0.96, 0.94, 0.42), Color(0.9, 0.9, 0.92, 0.0)])
	_buhar.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.062, 0.062)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bm.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	gt.gradient = gg
	bm.albedo_texture = gt
	q.material = bm
	_buhar.mesh = q
	_buhar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_buhar)


func _koy(ad: String, x: Transform3D) -> void:
	var k: int = _kemik[ad]
	_isk.set_bone_pose_position(k, x.origin)
	_isk.set_bone_pose_rotation(k, x.basis.get_rotation_quaternion())
	_isk.set_bone_pose_scale(k, x.basis.get_scale())


## Kırmızı bant: dış direkteki menteşesinde döner (0 kapalı, 1 ray boyunca açık)
func _bant_ac(a: float) -> void:
	if _isk == null:
		return
	_bant = a
	var t := _t(bant_s)
	var p := nokta(t, RAY + 0.040)
	# model Godot'ta +z'ye (sağa) uzanır; kapalıyken içe bakmalı
	_koy("bant", Transform3D(Basis(Vector3.UP, A0 - t * TUR * TAU + PI + a * 1.45), p))


## Tren s metrede (lokomotifin ortası, ray boyunca). Tünelde tümüyle içeri giren araba gizlenir.
func tren(s: float) -> void:
	if _isk == null:
		return
	var kam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if kam and kam.global_position.distance_squared_to(global_position) > 260.0:
		return          # salonun dışından görünmez: iskelet boşuna yürümesin
	for v in ARABA.size():
		var a: Array = ARABA[v]
		var o: float = s + float(a[1])
		var gizli := o < 0.10 or o > uzun - 0.10
		var arka := _ray(o + float(a[3]))
		var x := (_ray(o + float(a[2])) - arka).normalized()
		var z := x.cross(Vector3.UP).normalized()
		var b := Basis(x, z.cross(x), z)
		if gizli:
			b = b.scaled(Vector3.ONE * 0.001)
		var g := Transform3D(b, arka - b * Vector3(float(a[3]), 0, 0))
		_koy(a[0], g)
		if v > 0:
			for q in 2:
				_koy("k%d%d" % [v, q], g * Transform3D(Basis(Vector3.FORWARD, o / RK + v), Vector3(float(a[2 + q]), RK, 0)))
			continue
		var d := o / RB
		_koy("b0", g * Transform3D(Basis(Vector3.FORWARD, d), Vector3(AKS_ON, RB, 0)))
		_koy("b1", g * Transform3D(Basis(Vector3.FORWARD, d), Vector3(AKS_ON - DINGIL, RB, 0)))
		_koy("k0", g * Transform3D(Basis(Vector3.FORWARD, o / RK), Vector3(0.048, RK, 0)))
		for yan: int in [-1, 1]:      # sol (-z) kol önde, sağ kol çeyrek tur geride
			var e := d if yan < 0 else d + PI * 0.5
			var pim := Vector3(cos(e) * KOL, RB - sin(e) * KOL, 0)
			_koy("biyel%d" % yan, g * Transform3D(Basis.IDENTITY, pim + Vector3(AKS_ON - DINGIL * 0.5, 0, yan * 0.0208)))
			_koy("kol%d" % yan, g * Transform3D(Basis(Vector3.FORWARD, asin((pim.y - PISTON_Y) / PISTON_KOLU)), pim + Vector3(AKS_ON, 0, yan * 0.0222)))
		_buhar.position = g * BACA
		_buhar.emitting = o > 0.25 and o < uzun - 0.25


func _ray(s: float) -> Vector3:
	return nokta(_t(s), RAY, EKSEN)
