extends RefCounted
## ElEsya.koy ve ElEsya.al çağrılarının ölçümü (küçük sahnelerden bağlanır): KoyDenet.bagla(). Ekransız da çalışır.
##   koy: konan eşyanın en alçak noktası ile altındaki gerçek yüzey (sahnenin görünen ağları) arası, mm (iyi: −2…+8)
##   al:  alınan eşyanın avuç ortasına kayması (mm) ya da kendi kavraması
const Olc := preload("res://tests/_cevre/koy_olc.gd")


static func bagla() -> void:
	ElEsya.denet = func(ne: String, p: Node3D, m: Node3D, _yer: Transform3D) -> void: _yaz(ne, p, m)


static func _yaz(ne: String, p: Node3D, m: Node3D) -> void:
	if ne == "kavra":      # el eşyaya değdi mi: avuçtan eşyanın kutusuna uzaklık (çizilen pozda)
		if DisplayServer.get_name() == "headless":
			await p.get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		var gk := p.get_node("GDeri")
		for z: Dictionary in gk._zincir:
			if z["tur"] == "kol" and z["yan"] == "r":
				var av: Array = gk.avuc_yeri(z)
				var el: Vector3 = av[0] if not av.is_empty() else gk.avuc("r")[1]
				var kb := ElEsya.kutu(m)
				var y := m.global_transform.affine_inverse() * el
				var en := m.global_transform * y.clamp(kb.position, kb.end)
				var om: Vector3 = gk.skel.global_transform * gk.skel.get_bone_global_pose(z["kem"][0]).origin
				print("KOYCAGRI kavra ", p.get_meta("spk", p.name), "/", m.name, " el-eşya=%.0f mm" % (en.distance_to(el) * 1000.0),
					" fark(sol,üst,ön)=", (p.global_basis.orthonormalized().inverse() * (en - el) * 1000.0).round(), " omuz-eşya/erim=%.2f" % (om.distance_to(en) / float(gk.omuz_erim("r")[1])),
					" eğim=%.2f" % p.rig.bel_egim)
		return
	var ad := "%s/%s" % [p.get_meta("spk", p.name), m.get_meta("esya_ad", m.name)]
	await p.get_tree().create_timer(0.6 if ne == "koy" else 1.2, false).timeout
	if not is_instance_valid(m) or not m.is_inside_tree():
		print("KOYCAGRI ", ne, " ", ad, " eşya kalmadı")
		return
	if ne == "al":
		await p.get_tree().process_frame
		var gd := p.get_node_or_null("GDeri")
		var rg := Handover.rig_of(p)
		if gd == null or rg == null or not is_instance_valid(rg._held) or not rg._held.is_ancestor_of(m):
			print("KOYCAGRI al ", ad, " elde değil")
			return
		for z: Dictionary in gd._zincir:
			if z["tur"] == "kol" and z["yan"] == "r":
				var d: Vector3 = gd.avuc_farki(z, rg._held)
				print("KOYCAGRI al ", ad, " tutus=", "okunan" if rg._held_read else (z.get("kv_e", ["yaprak"]) + [""])[0], " avuc farki=", "-" if d == Vector3.INF else "%.0f mm" % (d.length() * 1000.0))
		return
	var l := Olc.koseler(m)
	var alt := INF
	var ort := Vector3.ZERO
	for v in l:
		alt = minf(alt, v.y)
		ort += v / l.size()
	# Yüzey: eşyanın altına düşen köşelerden dokuz nokta; en yüksek yüzey eşyayı taşır
	var ust := -INF
	var say := 0
	var noktalar: Array[Vector3] = [ort]
	for i in 8:
		var y := Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0))
		var uz := 0.0
		for v in l:
			uz = maxf(uz, (v - ort).dot(y))
		noktalar.append(ort + y * uz * 0.7)
	var tasir: Node = null
	for mi: Node in p.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.skin != null or g.mesh == null or not g.is_visible_in_tree() or m.is_ancestor_of(g) or g == m or ElEsya._elde_mi(g):
			continue
		var kt := g.global_transform * g.get_aabb()
		if kt.end.y < alt - 0.12 or kt.position.y > alt + 0.05 or not kt.grow(0.3).has_point(Vector3(ort.x, clampf(alt, kt.position.y, kt.end.y), ort.z)):
			continue
		var f := g.mesh.get_faces()
		for q in noktalar:
			for t in range(0, f.size(), 3):
				var c = Geometry3D.ray_intersects_triangle(Vector3(q.x, alt + 0.05, q.z), Vector3.DOWN, g.global_transform * f[t], g.global_transform * f[t + 1], g.global_transform * f[t + 2])
				if c != null and (c as Vector3).y > alt - 0.12:
					if (c as Vector3).y > ust:
						ust = (c as Vector3).y
						tasir = g
					say += 1
	if say == 0:
		print("KOYCAGRI koy ", ad, " altında yüzey yok (12 cm)")
		return
	var mm := (alt - ust) * 1000.0
	print("KOYCAGRI koy ", ad, " alt=%.1f mm %s y=%.3f taşıyan=%s/%s" % [mm, "iyi" if mm > -2.0 and mm < 8.0 else "KOTU", alt, tasir.get_parent().name, tasir.name])
