extends Node3D
## BantSargi: ayakta duran bir ya da daha çok kişiyi birlikte saran koli bandı. Bandın yolu kişilerin o anki gövdesinden ölçülür
## (her yükseklikte dışbükey çevre): gergin durur, gövdenin içine girmez. Bağlananın kolları iner, gövdesi yerinde kalır.
## Kurulum: var b := BantSargi.kur(host, orta, [kisi, …]) (orta: dünya, yerde) · b.basla(a0) · her karede b.sar(donus, el) · b.bitir()
##   donus: sarılan tur (0 → tur); el: rulonun dünyadaki yeri (ucu oraya gerilir; Vector3.INF: uç gövdede) · b.coz(): bant düşer, kişiler serbest
##   (const BantSargi := preload("res://scripts/level/bant_sargi.gd"))

const AYAR := {"alt": 0.98, "ust": 1.24, "tur": 3.0, "en": 0.056, "pay": 0.018, "renk": Color("c98a3a")}
const DILIM := 7
const ACI := 96

var a := {}
var kisiler: Array = []
var _r: Array = []              # [dilim][açı] → yarıçap
var _a0 := 0.0
var _mi: MeshInstance3D
var _uc: MeshInstance3D
var _son := 0.0


static func kur(host: Node, orta: Vector3, kim: Array, ayar := {}) -> Node3D:
	var b := new()
	b.name = "BantSargi"
	b.a = AYAR.merged(ayar, true)
	b.kisiler = kim
	host.add_child(b)
	b.global_transform = Transform3D(Basis(), orta)
	for k: Node3D in kim:
		var rg := Handover.rig_of(k)
		if rg:
			rg.lock += 1
			# Kol dinlenme açısında iner (düz sıfırda el kaftanın içinde kalıyor, dirsek dışarı itiliyordu: elleri belinde bağlanmış gibi)
			for u: Array in [[rg.arm_r, rg.arm_rest_z], [rg.arm_l, -rg.arm_rest_z], [rg.elbow_r, 0.0], [rg.elbow_l, 0.0]]:
				if u[0]:
					(u[0] as Node3D).rotation = Vector3(0, 0, u[1])
		if "work_focus" in k:
			k.work_focus += 1      # gövdesi dönmez, yalnız başı döner
	return b


## Gövdeler ölçülür; sarım a0 açısından (atan2(x, z)) başlar
func basla(a0: float) -> void:
	_a0 = a0
	_olc()
	var m := StandardMaterial3D.new()
	m.albedo_color = a["renk"]
	m.roughness = 0.32
	m.metallic_specular = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = ArrayMesh.new()
		mi.material_override = m
		mi.set_meta("no_walk", true)
		add_child(mi)
		if i == 0:
			_mi = mi
		else:
			_uc = mi


func _olc() -> void:
	var alt := float(a["alt"]) - 0.04
	var boy := float(a["ust"]) - float(a["alt"]) + 0.08
	var nk: Array = []
	for d in DILIM:
		nk.append(PackedVector2Array())
	for k: Node3D in kisiler:
		for mi: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.mesh == null or not mi.mesh is ArrayMesh or mi.layers == 0:
				continue
			var ms: Mesh = mi.mesh
			if mi.skin != null and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
				ms = mi.bake_mesh_from_current_skeleton_pose()
			if ms == null:
				continue
			var tr := global_transform.affine_inverse() * mi.global_transform
			for s in ms.get_surface_count():
				for v: Vector3 in ms.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var p := tr * v
					var i := int(floorf((p.y - alt) / boy * DILIM))
					if i >= 0 and i < DILIM and absf(p.x) < 0.75 and absf(p.z) < 0.6:
						nk[i].append(Vector2(p.x, p.z))      # "as PackedVector2Array" kopya verir (Godot 4.8): ölçü hep boş kalıyor, bant gövdenin içinden geçiyordu
	_r.clear()
	for d in DILIM:
		var q: PackedVector2Array = nk[d]
		if q.size() < 12:      # ölçülemediyse (başsız koşu) elips
			for i in 32:
				q.append(Vector2(sin(TAU * i / 32.0) * 0.40, cos(TAU * i / 32.0) * 0.27))
		var c := Geometry2D.convex_hull(q)
		var sat := PackedFloat32Array()
		for i in ACI:
			var y := Vector2(sin(TAU * i / ACI), cos(TAU * i / ACI))
			var en := 0.15
			for j in range(1, c.size()):
				var h: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, y * 2.0, c[j - 1], c[j])
				if h != null:
					en = maxf(en, (h as Vector2).length())
			sat.append(en + float(a["pay"]))
		_r.append(sat)


func _nokta(aci: float, y: float, ek: float) -> Vector3:
	var f := fposmod(aci / TAU, 1.0) * ACI
	var i := int(f) % ACI
	var j := (i + 1) % ACI
	var g := clampf((y - float(a["alt"]) + 0.04) / (float(a["ust"]) - float(a["alt"]) + 0.08) * DILIM - 0.5, 0.0, DILIM - 1.0)
	var d := mini(int(g), DILIM - 2)
	var r := lerpf(lerpf(_r[d][i], _r[d][j], f - floorf(f)), lerpf(_r[d + 1][i], _r[d + 1][j], f - floorf(f)), g - d) + ek
	return Vector3(sin(aci) * r, y, cos(aci) * r)


## Sarılan tur kadar bant; el verilirse ucundan rulonun durduğu yere gerilir
func sar(donus: float, el := Vector3.INF) -> void:
	if _mi == null:
		return
	var once := _son
	_son = clampf(donus, 0.0, float(a["tur"]))
	if int(_son) > int(once):      # her turda gövde yeniden ölçülür: kol, kaftan o arada kıpırdadı
		_olc()
	var en := float(a["en"]) * 0.5
	var n := maxi(1, ceili(_son * ACI))
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in n + 1:
		var t := _son * i / n
		var ac := _a0 + t * TAU
		# Turlar üst üste biner gibi yükselir, aralarında hafif eğri (elle sarılmış)
		var y := lerpf(a["alt"], a["ust"], t / float(a["tur"])) + sin(ac * 2.0 + 0.7) * 0.012
		var ek := t * 0.0012
		v.append(_nokta(ac, y - en, ek))
		v.append(_nokta(ac, y + en, ek))
		var dis := Vector3(sin(ac), 0, cos(ac))
		nr.append(dis)
		nr.append(dis)
		if i > 0:
			var b := i * 2
			ix.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	_ag(_mi, v, nr, ix)
	_uc.visible = el != Vector3.INF and _son > 0.0
	if _uc.visible:
		var e := to_local(el)
		var p0 := v[v.size() - 2]
		var p1 := v[v.size() - 1]
		var yon := nr[nr.size() - 1]
		_ag(_uc, PackedVector3Array([p0, p1, e - Vector3(0, en, 0), e + Vector3(0, en, 0)]), PackedVector3Array([yon, yon, yon, yon]), PackedInt32Array([0, 1, 2, 1, 3, 2]))


func _ag(mi: MeshInstance3D, v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array) -> void:
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_INDEX] = ix
	var m := mi.mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)


## Bant kopar: uç gövdeye yapışır
func bitir() -> void:
	sar(float(a["tur"]))


func coz() -> void:
	for k in kisiler:
		if is_instance_valid(k):
			var rg := Handover.rig_of(k)
			if rg:
				rg.lock = maxi(0, rg.lock - 1)
			if "work_focus" in k:
				k.work_focus = maxi(0, k.work_focus - 1)
	queue_free()
