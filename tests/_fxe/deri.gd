extends RefCounted
## W20 FX-E (3. tur) ölçü yardımcısı: iskeletle eğilmiş deri ağının DÜNYA köşeleri (çizilen poz). Her köşe en ağır kemiğiyle.
## koseler(g, kosul) -> [PackedVector3Array dünya, PackedInt32Array kemik]; kosul: Callable(kemik adı) -> bool (en ağır kemik)


static func koseler(g, kosul: Callable) -> Array:
	var skel: Skeleton3D = g.skel
	var gx := skel.global_transform
	var yer := PackedVector3Array()
	var kem := PackedInt32Array()
	for n in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.skin == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb := PackedInt32Array()
		var bx: Array[Transform3D] = []
		var al := PackedByteArray()
		for j in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(j)
			if b < 0:
				b = skel.find_bone(mi.skin.get_bind_name(j))
			bb.append(b)
			bx.append(gx * skel.get_bone_global_pose(maxi(b, 0)) * mi.skin.get_bind_pose(j))
			al.append(1 if b >= 0 and kosul.call(skel.get_bone_name(b)) else 0)
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			if ar[Mesh.ARRAY_BONES] == null or v.is_empty():
				continue
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var nb := bo.size() / v.size()
			for i in v.size():
				var en := 0
				for j in nb:
					if we[i * nb + j] > we[i * nb + en]:
						en = j
				var e := bo[i * nb + en]
				if e >= al.size() or al[e] == 0:
					continue
				var q := Vector3.ZERO
				var t := 0.0
				for j in nb:
					var w := we[i * nb + j]
					if w > 0.0:
						q += (bx[bo[i * nb + j]] * v[i]) * w
						t += w
				yer.append(q / maxf(t, 0.0001))
				kem.append(bb[e])
	return [yer, kem]


## Kol kemiği mi (ön kol, el, parmak; üst kol sayılmaz). yan "" iki kol
static func onkol(ad: String, yan := "") -> bool:
	if yan != "" and not ad.begins_with(yan.to_upper() + "_"):
		return false
	for k in ["Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky"]:
		if ad.contains(k):
			return true
	return false


static func govde(ad: String) -> bool:
	for k in ["Hip", "Pelvis", "Waist", "Spine", "Clavicle", "Thigh"]:
		if ad.contains(k):
			return true
	return false


## Kemiğin dünyadaki yeri
static func kemik(g, ad: String) -> Vector3:
	var i: int = g.skel.find_bone(ad)
	return g.skel.global_transform * g.skel.get_bone_global_pose(i).origin if i >= 0 else Vector3.INF


## Kol açıları: [dirsek bükülmesi (0 = düz), üst kolun aşağı dikeyden açısı] (derece)
static func kol_aci(g, yan: String) -> Array:
	var y := yan.to_upper()
	var o := kemik(g, y + "_Upperarm")
	var d := kemik(g, y + "_Forearm")
	var h := kemik(g, y + "_Hand")
	return [rad_to_deg((d - o).angle_to(h - d)), rad_to_deg((d - o).angle_to(Vector3.DOWN)),
			rad_to_deg((h - d).angle_to(Vector3.DOWN))]


## Kolun gövdeye gömülmesi [en derin köşe (m), 1 cm'den derin köşe sayısı]: gövde derisi (giysi, çanta kayışı dahil) boy × açı
## gözlerine bölünür, gözün en dış yarıçapından içeride kalan kol köşesi gömülüdür. Omuz başının 12 cm yakını sayılmaz (koltuk altı).
## Yalnız ön ve yan (sırt çantası sayılmasın)
static func kol_gomme(g, kisi: Node3D, yan: String) -> Array:
	var inv := kisi.global_transform.affine_inverse()
	var y := yan.to_upper()
	var kol: PackedVector3Array = koseler(g, func(ad: String): return onkol(ad, yan) or ad.begins_with(y + "_Upperarm"))[0]
	var gov: PackedVector3Array = koseler(g, func(ad: String):
		return ad.contains("Hip") or ad.contains("Pelvis") or ad.contains("Waist") or ad.contains("Spine"))[0]
	var omuz := inv * kemik(g, y + "_Upperarm")
	var bel := inv * kemik(g, "Waist")
	var gog := inv * kemik(g, "Spine01")
	var gz := {}
	for w in gov:
		var q := inv * w
		var m := bel.lerp(gog, clampf((q.y - bel.y) / maxf(gog.y - bel.y, 0.01), 0.0, 1.6))
		var a := atan2(q.z - m.z, q.x - m.x)
		var k := Vector2i(floori(q.y / 0.03), floori(a / 0.14))
		gz[k] = maxf(float(gz.get(k, 0.0)), Vector2(q.x - m.x, q.z - m.z).length())
	var en := 0.0
	var n := 0
	for w in kol:
		var q := inv * w
		if q.distance_to(omuz) < 0.12 or q.y < bel.y - 0.1:
			continue
		var m := bel.lerp(gog, clampf((q.y - bel.y) / maxf(gog.y - bel.y, 0.01), 0.0, 1.6))
		if q.z < m.z - 0.04:
			continue
		var k := Vector2i(floori(q.y / 0.03), floori(atan2(q.z - m.z, q.x - m.x) / 0.14))
		var d := float(gz.get(k, 0.0)) - Vector2(q.x - m.x, q.z - m.z).length()
		en = maxf(en, d)
		if d > 0.01:
			n += 1
	return [en, n]
