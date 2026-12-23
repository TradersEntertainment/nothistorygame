extends Node3D
## G38 (GOZ_K43_KALKAN dersi): tutuş kemikten değil ÇİZİLEN yenden ölçülür. Derilenmiş ağın (iskelet pozu) kenarları eşyanın
## üçgenlerini kesiyorsa kumaş ya da ten eşyayı deliyordur. is=<kişi>+<kur>[+hız],... (kurlar studyo43 ile aynı) n=<kaç an>
## Satır: GOMME kisi kur bölge=<kesen kenar sayısı>/<kesişim izinin kutu köşegeni cm>/<kenarın iki ucundan yüzeye az olanın en büyüğü, cm>
## Başsız çalışır. El bölgesi kavramada doğal olarak değer; ölçüt ön kol, üst kol ve gövde.
const Stu := preload("res://tests/_k38/studyo43.gd")

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = false
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 0.2, 60)
	cs.shape = bs
	yer.add_child(cs)
	yer.position.y = -0.1
	add_child(yer)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.4, 4)
	kam.current = true
	var stu: Node = Stu.new()      # ağaca girmez: yalnız _kur'u kullanılır
	for is_ in _arg("is").split(",", false):
		var b := is_.split("+")
		var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
		p.set_meta("gderi_model", b[0])
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)
		add_child(p)
		for i in 4:
			await get_tree().process_frame
		stu.call("_kur", p, b[1])
		var hiz := float(b[2]) if b.size() > 2 else 0.0
		for i in 70:
			p.position.z += hiz / 60.0
			await get_tree().process_frame
		var top := {}
		var gv := [0.0, 0.0, 0.0, 0.0]
		for i in int(_arg("n", "3")):
			for q in 13:
				p.position.z += hiz / 60.0
				await get_tree().process_frame
			var ko := kol_govde(p)
			for q in 4:
				gv[q] = maxf(gv[q], ko[q])
			if _arg("yalniz") == "govde":
				continue
			var o := olc(p)
			for k in o:
				if not top.has(k) or float(o[k][1]) + float(o[k][3]) > float(top[k][1]) + float(top[k][3]):
					top[k] = o[k]
		var yazi := ""
		for k in ["L_el", "R_el", "L_onkol", "R_onkol", "L_ustkol", "R_ustkol", "govde"]:
			if top.has(k):
				yazi += " %s=%d/%.1f/%.1f" % [k, top[k][0], top[k][1], top[k][3]]
		if OS.has_environment("GOMME_KEMIK"):
			for k: String in top:
				if not (k.ends_with("el") or k.ends_with("kol") or k == "govde") and float(top[k][3]) > 0.4:
					yazi += "\n    %s=%d/%.1f" % [k, top[k][0], top[k][3]]
		print("GOVDE %s %s sol=%%%.0f/%.1fcm sag=%%%.0f/%.1fcm" % [b[0], "+".join(b.slice(1)), gv[0], gv[1], gv[2], gv[3]])
		if _arg("yalniz") == "govde":
			p.queue_free()
			await get_tree().process_frame
			continue
		if top.is_empty():
			yazi = " (eşya ağı %d)" % esya_aglari(p).size()
		print("GOMME %s %s%s" % [b[0], "+".join(b.slice(1)), yazi])
		p.queue_free()
		await get_tree().process_frame
	stu.free()
	get_tree().quit()


## Kişinin taşıdığı eşyaların ağları (bebeğin ve modelin kendi parçaları değil)
static func esya_aglari(p: Node3D) -> Array[MeshInstance3D]:
	var l: Array[MeshInstance3D] = []
	var kok: Array = []
	if p.get("_carried") != null and is_instance_valid(p.get("_carried")):
		kok.append(p.get("_carried"))
	var rig = p.get("rig")
	if rig != null and rig._held != null and is_instance_valid(rig._held):
		kok.append(rig._held)
	if p.get("_tools") is Array:
		kok.append_array(p.get("_tools"))
	for d in p.find_children("*", "Node3D", true, false):
		if d.has_meta("esya_tur") and not d in kok:
			kok.append(d)
	for k in kok:
		if not is_instance_valid(k):
			continue
		for m in [k] + (k as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi != null and mi.mesh != null and mi.is_visible_in_tree() and not mi in l:
				l.append(mi)
	return l


static func olc(p: Node3D) -> Dictionary:
	var son := {}
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return son
	var skel: Skeleton3D = g.skel
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	# Eşya üçgenleri (dünya) ve 4 cm'lik ızgara
	var T: Array[PackedVector3Array] = []
	var kutu := AABB()
	for mi in esya_aglari(p):
		var f := mi.mesh.get_faces()
		for i in range(0, f.size() - 2, 3):
			var u := PackedVector3Array([mi.global_transform * f[i], mi.global_transform * f[i + 1], mi.global_transform * f[i + 2]])
			for q in u:
				kutu = AABB(q, Vector3.ZERO) if T.is_empty() and kutu.size == Vector3.ZERO and kutu.position == Vector3.ZERO else kutu.expand(q)
			T.append(u)
	if T.is_empty():
		return son
	const H := 0.04
	var izg := {}
	for t in T.size():
		var a := AABB(T[t][0], Vector3.ZERO).expand(T[t][1]).expand(T[t][2])
		var k0 := Vector3i((a.position / H).floor())
		var k1 := Vector3i((a.end / H).floor())
		for x in range(k0.x, k1.x + 1):
			for y in range(k0.y, k1.y + 1):
				for z in range(k0.z, k1.z + 1):
					var kk := Vector3i(x, y, z)
					if not izg.has(kk):
						izg[kk] = []
					izg[kk].append(t)
	for m in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mn := m as MeshInstance3D
		if mn.skin == null or mn.mesh == null or not mn.visible:
			continue
		var bx: Array[Transform3D] = []
		var tur := PackedInt32Array()
		var yan := PackedInt32Array()
		var kad := PackedStringArray()
		for j in mn.skin.get_bind_count():
			var bi := mn.skin.get_bind_bone(j)
			if bi < 0:
				bi = skel.find_bone(mn.skin.get_bind_name(j))
			bx.append(skel.global_transform * skel.get_bone_global_pose(maxi(bi, 0)) * mn.skin.get_bind_pose(j))
			var n := skel.get_bone_name(maxi(bi, 0))
			var yk := n.begins_with("L_") or n.begins_with("R_")
			yan.append(0 if n.begins_with("L_") else 1)
			kad.append(n)
			tur.append(2 if yk and n.contains("Upperarm") else 1 if yk and n.contains("Forearm") else 0 if yk and (n.contains("Hand") or \
					n.contains("Thumb") or n.contains("Index") or n.contains("Middle") or n.contains("Ring") or n.contains("Pinky")) else 3)
		for s in mn.mesh.get_surface_count():
			var ar := mn.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			if V.is_empty() or not ar[Mesh.ARRAY_BONES] is PackedInt32Array or not ar[Mesh.ARRAY_INDEX] is PackedInt32Array:
				continue
			var B: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var W: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var X: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var nb := B.size() / V.size()
			var P := PackedVector3Array()
			P.resize(V.size())
			var G := PackedInt32Array()
			G.resize(V.size())
			var Y := PackedInt32Array()
			Y.resize(V.size())
			var K := PackedInt32Array()
			K.resize(V.size())
			for i in V.size():
				var q := Vector3.ZERO
				var pay := [0.0, 0.0, 0.0, 0.0]
				var enw := 0.0
				for j in nb:
					var w := W[i * nb + j]
					if w > 0.0:
						q += (bx[B[i * nb + j]] * V[i]) * w
						pay[tur[B[i * nb + j]]] += w
						if w > enw:
							enw = w
							K[i] = B[i * nb + j]
							Y[i] = yan[B[i * nb + j]]
				P[i] = q
				G[i] = pay.find(pay.max())
			var gor := {}
			for i in range(0, X.size() - 2, 3):
				for e in 3:
					var a := X[i + e]
					var b := X[i + (e + 1) % 3]
					var ek := Vector2i(mini(a, b), maxi(a, b))
					if gor.has(ek):
						continue
					gor[ek] = true
					if not AABB(P[a], Vector3.ZERO).expand(P[b]).grow(0.001).intersects(kutu):
						continue
					var bol := maxi(G[a], G[b])
					var ad: String = "govde" if bol == 3 else ["L_", "R_"][Y[a]] + ["el", "onkol", "ustkol"][bol]
					var adim := maxi(1, ceili(P[a].distance_to(P[b]) / (H * 0.5)))
					var bak := {}
					for k in adim + 1:
						var kk := Vector3i((P[a].lerp(P[b], float(k) / adim) / H).floor())
						for t: int in izg.get(kk, []):
							bak[t] = true
					for t: int in bak:
						var h = Geometry3D.segment_intersects_triangle(P[a], P[b], T[t][0], T[t][1], T[t][2])
						if h == null:
							continue
						if not son.has(ad):
							son[ad] = [0, 0.0, AABB(h, Vector3.ZERO), 0.0]
						son[ad][0] += 1
						son[ad][2] = (son[ad][2] as AABB).expand(h)
						son[ad][1] = (son[ad][2] as AABB).size.length() * 100.0
						if bol == 0 and OS.has_environment("GOMME_KEMIK"):
							var ka := kad[K[a]]
							if not son.has(ka):
								son[ka] = [0, 0.0, AABB(h, Vector3.ZERO), 0.0]
							son[ka][0] += 1
							son[ka][3] = maxf(son[ka][3], 100.0 * minf((h as Vector3).distance_to(P[a]), (h as Vector3).distance_to(P[b])))
						var nrm := (T[t][1] - T[t][0]).cross(T[t][2] - T[t][0]).normalized()
						son[ad][3] = maxf(son[ad][3], 100.0 * minf(absf((P[a] - h).dot(nrm)), absf((P[b] - h).dot(nrm))))
	return son


## GOZ_K43_URBAN: ön kol ve elin çizilen köşelerinin yüzde kaçı gövde ağının (kol kemiklerine bağlı olmayan üçgenler) içinde ve en derini
## (en kısa çıkış, cm): [sol %, sol cm, sağ %, sağ cm]. İçeride: öne, arkaya ve iki yana
## bakan ışınların ilk vurduğu gövde üçgeni içeriden görülür, en yakın çıkış 1 cm'den uzak
static func kol_govde(p: Node3D) -> Array:
	var son := [0.0, 0.0, 0.0, 0.0]
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return son
	var skel: Skeleton3D = g.skel
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	var inv := p.global_transform.orthonormalized().affine_inverse()
	var T: Array[PackedVector3Array] = []      # gövde üçgenleri (kişinin uzayı)
	var K: Array = [[], []]
	for m in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mn := m as MeshInstance3D
		if mn.skin == null or mn.mesh == null or not mn.visible:
			continue
		var bx: Array[Transform3D] = []
		var tur := PackedInt32Array()      # 0 gövde, 1 sol ön kol/el, 2 sağ, 3 üst kol
		for j in mn.skin.get_bind_count():
			var bi := mn.skin.get_bind_bone(j)
			if bi < 0:
				bi = skel.find_bone(mn.skin.get_bind_name(j))
			bx.append(inv * skel.global_transform * skel.get_bone_global_pose(maxi(bi, 0)) * mn.skin.get_bind_pose(j))
			var n := skel.get_bone_name(maxi(bi, 0))
			var yk := 1 if n.begins_with("L_") else (2 if n.begins_with("R_") else 0)
			if n.contains("Upperarm") or n.contains("Clavicle"):
				tur.append(3)
			elif yk > 0 and (n.contains("Forearm") or n.contains("Hand") or n.contains("Thumb") or n.contains("Index") or n.contains("Middle") \
					or n.contains("Ring") or n.contains("Pinky")):
				tur.append(yk)
			else:
				tur.append(0)
		for s in mn.mesh.get_surface_count():
			var ar := mn.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			if V.is_empty() or not ar[Mesh.ARRAY_BONES] is PackedInt32Array or not ar[Mesh.ARRAY_INDEX] is PackedInt32Array:
				continue
			var B: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var W: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var X: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var nb := B.size() / V.size()
			var P := PackedVector3Array()
			P.resize(V.size())
			var G := PackedInt32Array()
			G.resize(V.size())
			for i in V.size():
				var q := Vector3.ZERO
				var pay := [0.0, 0.0, 0.0, 0.0]
				for j in nb:
					var w := W[i * nb + j]
					if w > 0.0:
						q += (bx[B[i * nb + j]] * V[i]) * w
						pay[tur[B[i * nb + j]]] += w
				P[i] = q
				G[i] = pay.find(pay.max())
				if (G[i] == 1 or G[i] == 2) and i % 3 == 0:
					K[G[i] - 1].append(q)
			for i in range(0, X.size() - 2, 3):
				if G[X[i]] == 0 and G[X[i + 1]] == 0 and G[X[i + 2]] == 0:
					T.append(PackedVector3Array([P[X[i]], P[X[i + 1]], P[X[i + 2]]]))
	const H := 0.03
	var iz := [{}, {}]      # [x,y] ve [y,z] ızgaraları
	for t in T.size():
		var a := AABB(T[t][0], Vector3.ZERO).expand(T[t][1]).expand(T[t][2])
		for e in 2:
			var u0 := Vector2(a.position.x, a.position.y) if e == 0 else Vector2(a.position.y, a.position.z)
			var u1 := Vector2(a.end.x, a.end.y) if e == 0 else Vector2(a.end.y, a.end.z)
			for x in range(int(floorf(u0.x / H)), int(floorf(u1.x / H)) + 1):
				for y in range(int(floorf(u0.y / H)), int(floorf(u1.y / H)) + 1):
					var kk := Vector2i(x, y)
					if not iz[e].has(kk):
						iz[e][kk] = []
					iz[e][kk].append(t)
	for y in 2:
		var ic := 0
		for q: Vector3 in K[y]:
			var on: Array = iz[0].get(Vector2i(int(floorf(q.x / H)), int(floorf(q.y / H))), [])
			var ya: Array = iz[1].get(Vector2i(int(floorf(q.y / H)), int(floorf(q.z / H))), [])
			var der := INF
			for r: Array in [[Vector3(0, 0, 1), on], [Vector3(0, 0, -1), on], [Vector3(1, 0, 0), ya], [Vector3(-1, 0, 0), ya]]:
				var u := _icte(q, r[0], T, r[1])
				if u < 0.0:
					der = -1.0
					break
				der = minf(der, u)
			if der < 0.01:
				continue
			ic += 1
			son[y * 2 + 1] = maxf(son[y * 2 + 1], der * 100.0)
		son[y * 2] = 100.0 * ic / maxi(1, (K[y] as Array).size())
	return son


## Işının ilk vurduğu üçgen içeriden mi görülüyor: uzaklığı, değilse -1
static func _icte(q: Vector3, d: Vector3, T: Array[PackedVector3Array], l: Array) -> float:
	var en := INF
	var ic := false
	for t: int in l:
		var h = Geometry3D.ray_intersects_triangle(q, d, T[t][0], T[t][1], T[t][2])
		if h == null:
			continue
		var u := (h as Vector3).distance_to(q)
		if u < en:
			en = u
			# Godot'ta ön yüz saat yönünde: dışa bakan normal (c-a)x(b-a)
			ic = (T[t][2] - T[t][0]).cross(T[t][1] - T[t][0]).dot(d) > 0.0
	return en if ic else -1.0
