extends Node3D
## Kişiler ve hayvanlar: küçük mantık denemeleri (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kh_dene.tscn --gmodel=1 [ad…]
## Her satır "KH <ad> tamam|HATA <ölçü>"
const Govde := preload("res://scripts/world/ist/hayat_yakin_govde.gd")
const Esya := preload("res://scripts/npc/temas_esya.gd")
const Pesinden := preload("res://scripts/npc/pesinden.gd")

var player: Node3D
var kam: Camera3D
var hata := 0


func _ready() -> void:
	get_tree().create_timer(140.0, true, false, true).timeout.connect(func() -> void:
		print("KH ZAMAN DOLDU")
		get_tree().quit())
	Engine.max_fps = 60
	_kat(Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	kam = Camera3D.new()
	kam.position = Vector3(0, 3, 14)
	add_child(kam)
	kam.current = true
	player = Node3D.new()
	add_child(player)
	var ist: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	for ad in ["at", "olta", "otur", "hikmet", "pesinden", "keci", "okuz", "asker", "git", "golge", "siluet", "fes", "klip"]:
		if ist.is_empty() or ad in ist:
			await call("_d_" + ad)
	print("KH bitti hata=%d" % hata)
	get_tree().quit()


func _de(ad: String, iyi: bool, s := "") -> void:
	if not iyi:
		hata += 1
	print("KH %s %s %s" % [ad, "tamam" if iyi else "HATA", s])


func _kat(b: Vector3, p: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = b
	mi.mesh = bm
	sb.add_child(mi)
	add_child(sb)
	sb.global_position = p
	return sb


func _kare(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## At: tırıs ve dörtnalda yerdeki toynak kayıyor mu, toynaklar yere giriyor mu
func _d_at() -> void:
	for ad: String in ["at", "at_sultan"]:
		for v: float in [1.6, 3.9, 8.6]:
			var h := Horse.new(Color("6a4a3a"), Color("b3262d"), ad)
			h.position = Vector3(-20, 0, -60)
			add_child(h)
			h.speed = v
			h.set_process(false)
			var hm: HayvanModel = h._hm
			hm.set_process(false)
			if v == 1.6 and HayvanModel._kosu_olc.get(String(hm.ad), []).is_empty():
				var hx := (hm.O.get("hiza", Transform3D.IDENTITY) as Transform3D) * hm._kok_xf()
				print("KH at_iz bacak=%s on=%s arka=%s uzunluk=%s iz=%d" % [hm.O["bacak"], hm.O["on"], hm.O["arka"], hm.O["uzunluk"], hm._iz.size()])
				for z: String in hm.O["bacak"]:
					var ss := ""
					for f in range(0, 60, 2):
						HayvanModel.anim_uygula(hm.skel, hm._an, hm._iz, float(hm.O["uzunluk"]) * f / 60.0)
						var q := hx * HayvanModel.kemik_kuresel(hm.skel, (hm.O["bacak"][z] as Array)[-1]).origin
						ss += "%.3f/%.3f " % [q.z, q.y]
					print("KH at_iz %s %s" % [z, ss])
			var ay: Array = hm.O["ayak"]
			var ayy: Array = hm.O["ayak_y"]
			var kayma := 0.0
			var n := 0
			var en_az := INF
			var hava := 0
			var dt := 1.0 / 120.0
			var yer := PackedInt32Array([0, 0, 0, 0])
			var iz: Array = [[], [], [], []]
			for f in 600:
				h.position.z += v * dt
				hm.hiz = v
				hm._process(dt)
				for j in 4:
					var p := hm.skel.global_transform * HayvanModel.kemik_kuresel(hm.skel, ay[j]).origin
					p.y -= (float(ayy[j]) - float(hm.O["taban"])) * hm.olcek
					if f > 300:
						iz[j].append(p)
						en_az = minf(en_az, p.y)
			var alt := PackedFloat32Array()
			for j in 4:
				var m := INF
				for p: Vector3 in iz[j]:
					m = minf(m, p.y)
				alt.append(m)
			for f in range(1, 299):
				var yerde := 0
				for j in 4:
					if (iz[j][f] as Vector3).y < alt[j] + 0.02:
						yerde += 1
						yer[j] += 1
						kayma += absf((iz[j][f] as Vector3).z - (iz[j][f - 1] as Vector3).z) / dt
						n += 1
				if yerde == 0:
					hava += 1
			var k := kayma / maxi(n, 1)
			if v == 1.6:
				print("KH at_olcu %s " % ad, HayvanModel._kosu_olc.get(String(hm.ad), []).map(func(e: Array) -> Array: return [snappedf(e[1], 0.01), snappedf(e[2], 0.01), snappedf(e[3] * hm.olcek, 0.01)]))
			_de("at_%s_%.1f" % [ad, v], k < v * 0.3 and en_az > -0.1, "kayma=%.2f m/sn en_alcak=%s havada=%d%% ks=%s yerde=%s sik=%.2f" % [k, alt, hava * 100 / 298, hm._ks, yer, hm._sikligi()])
			h.queue_free()
	await _kare(2)


func _d_olta() -> void:
	var pr: Person = Govde.body("fisher", 0, false)
	add_child(pr)
	Govde.dress(pr, "fisher", 0, false)
	await _kare(3)
	pr.set_activity("bagdas_olta")
	for i in 240:
		pr.rig.update(1.0 / 60.0, false, false)
	await _kare(30)
	var el := pr._elbow_r.global_basis.orthonormalized()
	print("KH olta dirsek x=%s y=%s z=%s yer=%s" % [el.x.snapped(Vector3.ONE * 0.01), el.y.snapped(Vector3.ONE * 0.01), el.z.snapped(Vector3.ONE * 0.01), pr._elbow_r.global_position.snapped(Vector3.ONE * 0.01)])
	var ist := (el.inverse() * Basis(Vector3.RIGHT, deg_to_rad(62.0))).get_euler()
	print("KH olta istenen_aci=%s" % (ist * 180.0 / PI).snapped(Vector3.ONE * 0.1))
	for c in pr._elbow_r.get_children():
		if c is Node3D and c.get_child_count() > 1:
			var y := (c as Node3D).global_basis.y.normalized()
			print("KH olta cubuk yon=%s yer=%s ad=%s" % [y.snapped(Vector3.ONE * 0.01), (c as Node3D).global_position.snapped(Vector3.ONE * 0.01), c.name])
			_de("olta", y.z > 0.4 and y.y > 0.25, "ileri=%.2f yukari=%.2f" % [y.z, y.y])
	pr.queue_free()


## Oturan kişinin leğeni yerde mi (kadro modelinde)
func _d_otur() -> void:
	for d: Array in [["fisher", 0, "bagdas"], ["fisher", 0, "bagdas_olta"], ["man", 1, "bagdas"], ["man", 1, "bagdas_olta"], ["beggar", 2, "bagdas"], ["fisher", 0, "sit_ground"]]:
		var pr: Person = Govde.body(d[0], d[1], false)
		pr.position = Vector3(0, 0, 0)
		add_child(pr)
		await _kare(20)
		pr.set_activity(d[2])
		await _kare(150)
		var gd = pr.get_node_or_null("GDeri")
		var s := ""
		if gd:
			var sk: Skeleton3D = gd.skel
			for b: String in ["Hip", "Pelvis", "L_Thigh", "L_Calf", "L_Foot", "R_Foot", "Head"]:
				var i := sk.find_bone(b)
				if i >= 0:
					s += "%s=%s " % [b, (sk.global_transform * sk.get_bone_global_pose(i)).origin.snapped(Vector3.ONE * 0.01)]
			s += "model.y=%.2f" % gd.model.global_position.y
		print("KH otur %s %s %s | bebek P=%s | %s" % [d[0], gd.ad if gd else "-", d[2], pr.rig.body.position.snapped(Vector3.ONE * 0.01), s])
		pr.queue_free()
		await _kare(2)


## Kayış yolu: gövdenin eğik düzlemlerdeki kesiti (u: düzlem boyunca yukarı, z: ön). Kollar sayılmaz
func _d_hikmet() -> void:
	var h := Hikmet.new()
	add_child(h)
	await _kare(40)
	var gd = h.get_node_or_null("GDeri")
	if gd == null:
		_de("hikmet", false, "GDeri yok")
		return
	var sk: Skeleton3D = gd.skel
	var govde: Node3D = h._body
	var hep := PackedVector3Array()
	for c in gd.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin == null:
			continue
		var xf: Array = []
		var kol: Array = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			xf.append(govde.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
			var ad := sk.get_bone_name(maxi(bi, 0)).to_lower()
			kol.append(ad.contains("arm") or ad.contains("hand") or ad.contains("finger") or ad.contains("thumb"))
		for si in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var k := bo.size() / v.size()
			for i in v.size():
				var p := Vector3.ZERO
				var kw := 0.0
				for j in k:
					var w := we[i * k + j]
					if w > 0.0:
						p += (xf[bo[i * k + j]] as Transform3D) * v[i] * w
						if kol[bo[i * k + j]]:
							kw += w
				if kw < 0.5:
					hep.append(p)
	for x: float in [0.08, 0.1, 0.12, 0.14, 0.16, 0.18]:
		var t := -INF
		for p in hep:
			if absf(p.x - x) < 0.015:
				t = maxf(t, p.y)
		print("KH hikmet omuz x=%.2f tepe=%.3f" % [x, t])
	for ac: float in [22.0, 27.0, 32.0, 38.0]:
		var d := Vector3(sin(deg_to_rad(ac)), cos(deg_to_rad(ac)), 0)
		var n := Vector3(d.y, -d.x, 0)
		var p0 := Vector3(0.0, 1.05, 0)
		var pts := PackedVector2Array()
		for p in hep:
			if absf(n.dot(p - p0)) < 0.025:
				pts.append(Vector2(d.dot(p - p0), p.z))
		var s := ""
		for q in Geometry2D.convex_hull(pts):
			s += "(%.3f,%.3f) " % [q.x, q.y]
		print("KH hikmet aci=%d n=%d %s" % [ac, pts.size(), s])
	h.queue_free()


func _d_pesinden() -> void:
	var engel := _kat(Vector3(6, 3, 0.6), Vector3(40, 1.5, 0))
	var lider := Node3D.new()
	add_child(lider)
	lider.global_position = Vector3(40, 0, 6)
	var t := Chicken.new()
	t.position = Vector3(40.5, 0, 5.5)
	add_child(t)
	t.follow = lider
	await _kare(5)
	var ic := 0
	var y := 0.0
	# lider duvarın yanından dolanıp arkasına geçer
	var yol := [Vector3(35.5, 0, 3), Vector3(35.5, 0, -3), Vector3(42, 0, -5)]
	for h: Vector3 in yol:
		while lider.global_position.distance_to(h) > 0.1:
			lider.global_position = lider.global_position.move_toward(h, 5.0 / 60.0)
			await get_tree().physics_frame
			await get_tree().process_frame
			if absf(t.global_position.x - 40.0) < 3.0 and absf(t.global_position.z) < 0.3:
				ic += 1
			y = maxf(y, absf(t.global_position.y))
	await _kare(150)
	var d := t.global_position.distance_to(lider.global_position)
	_de("pesinden", ic == 0 and d < 3.0 and y < 0.3, "duvarda=%d kare uzaklik=%.2f y=%.2f" % [ic, d, y])
	# lider havaya çıkar (kule): tavuk yerde kalır
	lider.global_position.y = 6.0
	await _kare(60)
	_de("pesinden_kule", t.global_position.y < 0.3, "y=%.2f" % t.global_position.y)
	t.queue_free()
	engel.queue_free()


func _d_keci() -> void:
	var g := Goat.new()
	g.bounds = Rect2(-60, -5, 10, 10)
	g.position = Vector3(-52, 0, 0)
	add_child(g)
	var kov := Node3D.new()
	add_child(kov)
	kov.global_position = Vector3(-54, 0, 0)
	g.chase = kov
	for i in 420:
		kov.global_position = kov.global_position.move_toward(g.global_position + (g.global_position - Vector3(-55, 0, 0)).normalized() * -1.2, 4.0 / 60.0)
		await get_tree().process_frame
	var y0 := g.position.y
	await _kare(20)
	_de("keci", absf(y0) < 0.03 and absf(g.position.y) < 0.03, "y=%.3f/%.3f yer=%s" % [y0, g.position.y, g.position.snapped(Vector3.ONE * 0.01)])
	g.queue_free()


func _d_okuz() -> void:
	var o := Ox.new()
	o.position = Vector3(-30, 0, 20)
	add_child(o)
	await _kare(5)
	o.position.z += 15.0
	await _kare(2)
	var hz: float = o._hm.hiz if o._hm else 0.0
	o.lie(true)
	var kutu: CollisionShape3D = o._kutu
	_de("okuz", hz < 0.3 and absf(kutu.position.y - 0.5) < 0.01, "tasima_hizi=%.2f kutu_y=%.2f" % [hz, kutu.position.y])
	o.queue_free()


func _d_asker() -> void:
	var s := Soldier.new(Color("b3262d"), "stand", "bork")
	s.position = Vector3(10, 0, 0)
	add_child(s)
	var q := Soldier.new(Color("b3262d"), "haul", "bork")
	q.position = Vector3(12, 0, 0)
	add_child(q)
	await _kare(3)
	var l := Unclip.askerler(get_tree())
	_de("asker", s in l and not q in l and Unclip.crowded(player, Vector3(10.2, 0, 0), 0.5) and not Unclip.crowded(player, Vector3(12.2, 0, 0), 0.5), "n=%d" % l.size())
	s.queue_free()
	q.queue_free()


## Person.leave: zemini izler, kenarda durur
func _d_git() -> void:
	var yok := _kat(Vector3(6, 2, 6), Vector3(70, 1.0, 0))      # 2 m'lik set
	var p := Person.new({"coat": Color("7a5a3a")})
	p.position = Vector3(70, 2.0, 0)
	add_child(p)
	await _kare(8)
	p.leave(Vector3(69, 2, 0), 6.0, 4.0)
	var en := 2.0
	for i in 330:
		await get_tree().process_frame
		en = minf(en, p.global_position.y)
	_de("git_kenar", p.global_position.x < 73.0 and en > 1.9, "yer=%s" % p.global_position.snapped(Vector3.ONE * 0.01))
	p.queue_free()
	yok.queue_free()
	var a := Person.new({"coat": Color("7a5a3a")})
	var b := Person.new({"coat": Color("7a5a3a")})
	a.position = Vector3(80, 0, 0)
	b.position = Vector3(81, 0, 0)
	add_child(a)
	add_child(b)
	await _kare(5)
	_de("yuz_ayri", a.face_spec != b.face_spec, "")
	b.set_activity("stir")
	_de("sohbet_is", a._sohbete_uygun() and not b._sohbete_uygun(), "")
	a.queue_free()
	b.queue_free()


func _d_golge() -> void:
	var e = Esya.new()
	var k := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.5, 0.5)
	k.mesh = bm
	k.rotation.x = 0.6
	add_child(k)
	k.global_position = Vector3(5, 0.25, 5)
	await get_tree().physics_frame
	await get_tree().physics_frame
	e._butce = 9
	e.aday(k, k.global_position)
	var ilk: bool = e._var.has(k.get_instance_id())
	k.rotation.x = 0.0
	for i in 4:
		e._butce = 9
		e.aday(k, k.global_position)
	var v: Dictionary = e._var.get(k.get_instance_id(), {})
	_de("golge_egik", not ilk and v.has("p"), str(v.keys()))
	for i in 5:
		var t := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(1.4, 0.05, 0.6)
		t.mesh = tm
		add_child(t)
		t.global_position = Vector3(5 + i * 3, 1.0, 9)
		e._levha_al(t)
		t.queue_free()
	await _kare(3)
	e._t = 0.0
	e.guncelle(k.global_position, 0.1)
	_de("golge_levha", e._levha.is_empty(), "n=%d" % e._levha.size())
	k.queue_free()


func _d_siluet() -> void:
	var s := ""
	for q: Array in [["O", "spear", "bork", ""], ["O", "", "bork", ""], ["O", "", "turban", "sit_ground"], ["C", "", "turban", ""], ["C", "", "turban", "row"], ["B", "spear", "", ""]]:
		var spec := {"side": q[0], "coat": Color("8a6a4a"), "arm": q[1], "hat": q[2], "pose": q[3], "tip": "osm_isci" if q[0] == "C" else ""}
		var nm := Crowd._near_mesh(spec)
		var fm := Crowd._far_mesh(spec, nm)
		s += "%s/%s %.2f->%.2f | " % [q[0], q[3] if q[3] != "" else q[1], nm.get_aabb().end.y, fm.get_aabb().end.y]
	print("KH siluet ", s)


## Hüseyin'in modelinde kırmızı tepenin yeri (baş kemiğinin dinlenme uzayında): fes buraya oturur
func _d_fes() -> void:
	var h := Soldier.new(Color("2f5fa8"), "stand", "fez")
	h.set_meta("spk", "SPK_HUSEYIN")
	h.position = Vector3(20, 0, 0)
	add_child(h)
	await _kare(40)
	var gd = h.get_node_or_null("GDeri")
	var sk: Skeleton3D = gd.skel
	var hb := sk.find_bone("Head")
	var ters := sk.get_bone_global_rest(hb).affine_inverse()
	print("KH fes model=%s bas_rest=%s olcek=%s" % [gd.ad, sk.get_bone_global_rest(hb), sk.global_basis.get_scale()])
	var tepe := -INF
	var hep := PackedVector3Array()
	for c in gd.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin == null:
			continue
		var xf: Array = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			xf.append([bi, sk.get_bone_global_rest(maxi(bi, 0)) * mi.skin.get_bind_pose(b)])
		for si in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var k := bo.size() / v.size()
			for i in v.size():
				var j0 := 0
				for j in k:
					if we[i * k + j] > we[i * k + j0]:
						j0 = j
				var e: Array = xf[bo[i * k + j0]]
				if e[0] == hb:
					var p: Vector3 = (e[1] as Transform3D) * v[i]
					hep.append(p)
					tepe = maxf(tepe, p.y)
	for i in 9:
		var y1 := tepe - i * 0.025
		var a := Vector3.INF
		var b := -Vector3.INF
		for p in hep:
			if p.y <= y1 and p.y > y1 - 0.025:
				a = a.min(p)
				b = b.max(p)
		print("KH fes dilim y=%.3f x=%.3f..%.3f z=%.3f..%.3f" % [y1, a.x, b.x, a.z, b.z])
	print("KH fes takili=%s baskemik_ters=%s" % [h.get("_fes"), ters])
	h.queue_free()


func _d_klip() -> void:
	var a := LimbAnim.new()
	a.play("Sword_Idle")
	a.scrub("Sword_Regular_A", 0.2)
	_de("klip", a.loop == false, "")
	if a is Node:
		(a as Node).free()
