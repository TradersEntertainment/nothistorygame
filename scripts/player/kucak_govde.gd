class_name KucakGovde
extends RefCounted
## G38: oyuncunun omzunda ya da kucağında taşıdığı insan (30o yaralı azap, 31o çocuk). Eskiden iki üç renkli kutuydu.
## Dünyadaki kişinin kendi modeli (yüzü, giysisi, malzemesi aynı) istenen duruşa sokulur, derisi bir kez hesaplanıp sabit ağ
## olarak kameraya takılır: iskelet sürülmez, kişi gizliyken yük kendi başına durur. Kapatmak: GDERI_KUCAK380=1
static var acik := not OS.has_environment("GDERI_KUCAK380")


## kisi: modelli Person. govde: {"yer": kalçanın yeri, "ust": kalçadan başa, "on": göğsün baktığı yön} (hedef uzay: hd'nin
## yerel ekseni). uzuv: [[kemik, uç kemiği, doğrultu], ...] ebeveynden çocuğa sırayla. Döner: hd'ye takılan düğüm ya da null
static func kur(kisi: Node3D, hd: Node3D, govde: Dictionary, uzuv: Array) -> Node3D:
	if not acik or not is_instance_valid(kisi):
		return null
	var gd = kisi.get_node_or_null("GDeri")
	if gd == null:
		gd = kisi.find_child("GDeri", true, false)       # Soldier: gövdesi çocuk düğümde
	if gd == null or not is_instance_valid(gd.model):
		return null
	var sk: Skeleton3D = null
	for c in (gd.model as Node3D).find_children("*", "Skeleton3D", true, false):
		sk = c
		break
	if sk == null or sk.find_bone("Hip") < 0:
		return null
	# Kendi hesap iskeleti: oyundaki iskelet elde kalır
	var n := sk.get_bone_count()
	var g: Array[Transform3D] = []
	var yerel: Array[Transform3D] = []
	for i in n:
		yerel.append(sk.get_bone_rest(i))
	g.resize(n)
	_ileri(sk, yerel, g)
	var h := sk.find_bone("Hip")
	var U := (g[sk.find_bone("Head")].origin - g[h].origin).normalized()
	var F := g[sk.find_bone("L_ToeBase")].origin - g[sk.find_bone("L_Foot")].origin
	F = (F - U * F.dot(U)).normalized()
	var A := Basis(F.cross(U) * -1.0, U, F).orthonormalized()
	var u2 := (govde["ust"] as Vector3).normalized()
	var f2: Vector3 = govde["on"]
	f2 = (f2 - u2 * f2.dot(u2)).normalized()
	var B := Basis(f2.cross(u2) * -1.0, u2, f2).orthonormalized()
	var olc := sk.global_transform.basis.get_scale().x
	# İskelet uzayı → hedef uzay
	var don := Basis(B * A.inverse())
	var ters := don.inverse()
	for z: Array in uzuv:
		var b := sk.find_bone(z[0])
		var c := sk.find_bone(z[1])
		if b < 0 or c < 0:
			continue
		var v := (g[c].origin - g[b].origin).normalized()
		var w := (ters * (z[2] as Vector3)).normalized()
		var yeni := Basis(Quaternion(v, w)) * g[b].basis
		var eb := sk.get_bone_parent(b)
		yerel[b].basis = (g[eb].basis.inverse() if eb >= 0 else Basis.IDENTITY) * yeni
		_ileri(sk, yerel, g)
	var kok := Node3D.new()
	kok.name = "KucakGovde"
	hd.add_child(kok)
	var T := Transform3D(don * Basis.from_scale(Vector3.ONE * olc), Vector3.ZERO)
	T.origin = (govde["yer"] as Vector3) - T.basis * g[h].origin
	kok.transform = T
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh is ArrayMesh and mi.skin != null and mi.visible:
			_pisir(mi, sk, g, kok)
	return kok


static func _ileri(sk: Skeleton3D, yerel: Array[Transform3D], g: Array[Transform3D]) -> void:
	# Kemikler ebeveyn önce sıralı değilse de doğru: ebeveyni hesaplanmamışsa zincir çözülür
	var bitti := PackedByteArray()
	bitti.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		var yol: Array[int] = []
		var j := i
		while j >= 0 and bitti[j] == 0:
			yol.append(j)
			j = sk.get_bone_parent(j)
		for q in range(yol.size() - 1, -1, -1):
			var k := yol[q]
			var e := sk.get_bone_parent(k)
			g[k] = yerel[k] if e < 0 else g[e] * yerel[k]
			bitti[k] = 1


static func _pisir(mi: MeshInstance3D, sk: Skeleton3D, g: Array[Transform3D], kok: Node3D) -> void:
	var bag: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(mi.skin.get_bind_name(i))
		bag.append((g[b] if b >= 0 else Transform3D.IDENTITY) * mi.skin.get_bind_pose(i))
	var cik := ArrayMesh.new()
	var malz: Array = []
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		if a.is_empty() or a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_VERTEX] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(1, v.size())
		for i in v.size():
			var p := Vector3.ZERO
			var q := Vector3.ZERO
			for k in bpv:
				var w := we[i * bpv + k]
				if w <= 0.0:
					continue
				var t := bag[bo[i * bpv + k]]
				p += (t * v[i]) * w
				if not nr.is_empty():
					q += (t.basis * nr[i]) * w
			v[i] = p
			if not nr.is_empty():
				nr[i] = q.normalized()
		var y := []
		y.resize(Mesh.ARRAY_MAX)
		y[Mesh.ARRAY_VERTEX] = v
		if not nr.is_empty():
			y[Mesh.ARRAY_NORMAL] = nr
		for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
			y[k] = a[k]
		cik.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, y)
		malz.append(mi.get_active_material(s))
	if cik.get_surface_count() == 0:
		return
	var m := MeshInstance3D.new()
	m.mesh = cik
	kok.add_child(m)
	for s in malz.size():
		m.set_surface_override_material(s, malz[s])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
