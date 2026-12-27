extends Node
## W20 FX-E (3. tur, #3c): gedikteki işçilerin çevresi (oyunda, başsız). bolum_kare.tscn + IS_YER=1 ile. Her işçi için yönü, 16 yöne
## (Başsız sürücü MultiMesh örnek yerlerini vermez: görünen ağ ölçüleri EKRANLI koşulmalı, arac/isyer_e.sh)
## 0,35 ve 0,8 m boyda ışın uzaklıkları, en yakın kişi ve taşıyıcı şeridi; iş yerinin noktaları
var t := 0.0
var wf: Node = null
var _once := {}

func _ust(kok: Node, g: Vector3, o: Vector3) -> float:
	var u: PackedVector3Array = wf._is_ucgenler(kok, o, 1.0, 0.3, 2.2)
	var en := -9.0
	for i in range(0, u.size(), 3):
		var q = Geometry3D.segment_intersects_triangle(Vector3(g.x, o.y + 2.2, g.z), Vector3(g.x, o.y + 0.3, g.z), u[i], u[i + 1], u[i + 2])
		if q != null:
			en = maxf(en, (q as Vector3).y - o.y)
	return en


func _bul(n: Node) -> Node:
	if n is WallFight and not (n as WallFight).builders.is_empty():
		return n
	for c in n.get_children():
		var r := _bul(c)
		if r:
			return r
	return null


## IS_AYAK=1: işçinin ayak bileği kare kare; bir karede yatay > 8 mm giden her olay (süresi, yolu, en yüksek kalkışı) bir satır,
## IS_YER saniyesinde toplam. Yükselmeden (< 1,5 cm) giden yol = kayma, yükselerek giden = adım
var _ay := {}
var _ay_f := -1
func _ayak_ciz() -> void:
	if _ay_f != Engine.get_process_frames() and not _ay.has("bitti"):
		_ay_f = Engine.get_process_frames()
		_ayak(get_process_delta_time())


var _kl := {}
func _kol(p: Node3D, g) -> void:
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or not z["yan"] == "r":
			continue
		var k: Array = z["kem"].map(func(b): return p.to_local(g.skel.global_transform * g.skel.get_bone_global_pose(b).origin))
		var e: Array = _kl.get(p, [k, 0.0, 0.0, 0.0, 0.0])
		var dd: float = ((k[1] - k[0]) - (e[0][1] - e[0][0])).length()      # omza göre: işçi yer değiştirirken gövde payı sayılmaz
		var db: float = ((k[2] - k[0]) - (e[0][2] - e[0][0])).length()
		if OS.get_environment("IS_KOL") == str(wf.builders.find(p)):
			print("ISKOL t=%.3f %d omuz=%s dirsek=%s bilek=%s bebek=%s yol=%.1f/%.1f cm sy=%d w2=%.2f kutup=%s ik=%s vr=%.2f uc=%.3f" % [t, wf.builders.find(p), k[0].snapped(Vector3.ONE * 0.01), k[1].snapped(Vector3.ONE * 0.01), k[2].snapped(Vector3.ONE * 0.01),
				p.to_local(p.rig.elbow_r.global_position).snapped(Vector3.ONE * 0.01), dd * 100.0, db * 100.0, g._seyrek, g._w2, (z["ik_arg"][4] as Vector3).snapped(Vector3.ONE * 0.01) if z.has("ik_arg") else "-", z.get("ik_bu"), p.rig._vr_w,
				(p.rig.is_alet.global_transform * p.rig.is_uc).distance_to(p.rig.is_hedef) if p.rig.is_hedef != Vector3.INF and is_instance_valid(p.rig.is_alet) else -1.0])
		_kl[p] = [k, maxf(e[1], dd) if t > 1.0 else 0.0, maxf(e[2], db) if t > 1.0 else 0.0, minf(e[3] if t > 1.0 else 9.0, k[1].z), maxf(e[4], k[1].z)]


func _ayak(d: float) -> void:
	if t < float(OS.get_environment("IS_BAS")):      # IS_BAS=<sn>: ilk yerleşme (işçi işe dönerken) ölçüye girmez
		return
	for p: Node3D in wf.builders:
		var g = p.get_node_or_null("GDeri") if is_instance_valid(p) else null
		if g == null:
			continue
		if OS.has_environment("IS_KOL"):      # vuran kolun çizilen eklemleri (kişinin yereli) ve bir karede dirsek/bilek yolu
			_kol(p, g)
		if int(g._seyrek) == 0:      # görünmüyor: model sürülmüyor, ölçü yeniden başlar
			for yan: String in ["l", "r"]:
				_ay["%d%s_" % [wf.builders.find(p), yan]] = true
			continue
		# IS_AYAKIZ="işçi:t0:t1": ayak kodunun kendi durumu kare kare
		var iz := OS.get_environment("IS_AYAKIZ").split(":")
		if iz.size() == 3 and int(iz[0]) == wf.builders.find(p) and t > float(iz[1]) and t < float(iz[2]) and g._ga != null:
			var ga = g._ga
			var sz := ""
			for i in 2:
				var h: Vector3 = ga._h_son[i] if ga._h_son.size() == 2 else Vector3.INF
				sz += " | bas=%s adim=%.2f ev_uz=%.3f ik=%.3f zem=%.2f yer=%s" % [ga.bas[i], ga.adim[i], Vector2(h.x - ga.p_bas[i].x, h.z - ga.p_bas[i].z).length(), ga.ik_hata[i], ga.zg[i], (ga.hedef[i] as Vector3).snapped(Vector3.ONE * 0.01)]
			print("ISAYAKIZ t=%.2f egim=%.3f anim=%s kok=%s pel=%.3f%s" % [t, p.rig.body.rotation.x, g._anim, p.position.snapped(Vector3.ONE * 0.01), ga.pel, sz])
		for yan: String in ["l", "r"]:
			var q: Vector3 = g.ayak_konumu(yan)
			var k := "%d%s" % [wf.builders.find(p), yan]
			if _ay.has(k) and _ay.has(k + "_"):
				_ay[k]["q"] = q
				_ay[k]["t0"] = -1.0
			_ay.erase(k + "_")
			if not _ay.has(k):
				_ay[k] = {"q": q, "yer": q.y, "bas": q, "t0": -1.0, "yuk": 0.0, "kayma": 0.0, "adim": 0.0, "n": 0, "s": 0.0}
				continue
			var e: Dictionary = _ay[k]
			e["s"] += d
			for z: Dictionary in g._zincir:      # diz bükülmesi (çizilen poz): uyluk–baldır açısı, ortalama
				if z["tur"] == "bacak" and z["yan"] == yan:
					var kb: Array = z["kem"].map(func(b): return g.skel.global_transform * g.skel.get_bone_global_pose(b).origin)
					e["diz"] = float(e.get("diz", 0.0)) + rad_to_deg((kb[1] - kb[0]).angle_to(kb[2] - kb[1])) * d
					e["kn"] = "%s w2=%.2f vr=%s sc=%.2f" % [g.get("_klip_ad"), g._w2, p.rig._vr_w, p.scale.y]
					e["dy"] = float(e.get("dy", 0.0)) + (kb[2].y - p.global_position.y) * d
					var hz := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(kb[2] + Vector3(0, 0.6, 0), kb[2] - Vector3(0, 0.6, 0), 1))
					e["zr"] = float(e.get("zr", 0.0)) + ((hz["position"].y if not hz.is_empty() else p.global_position.y) - p.global_position.y) * d
					var ky: Vector3 = p.get_parent().global_transform.affine_inverse() * kb[2]
					e["yl"] = (e.get("yl", Vector3.ZERO) as Vector3) + p.to_local(kb[2]) * d
					e["kl"] = (e.get("kl", Vector3.ZERO) as Vector3) + p.to_local(kb[0]) * d
					e["zf"] = float(e.get("zf", 0.0)) + (wf._ry(ky.x, ky.z) - p.position.y) * d
			var v := Vector2(q.x - e["q"].x, q.z - e["q"].z).length() if q != Vector3.INF else 0.0
			if v > 0.004:
				if e["t0"] < 0.0:
					e["t0"] = t
					e["bas"] = e["q"]
					e["yuk"] = 0.0
				e["yuk"] = maxf(e["yuk"], q.y - e["bas"].y)
			elif e["t0"] >= 0.0:
				var yol := Vector2(q.x - e["bas"].x, q.z - e["bas"].z).length()
				if yol > 0.02:
					e["kayma" if e["yuk"] < 0.015 else "adim"] += yol
					e["n"] += 1
					print("ISAYAK t=%.2f %s sure=%.2f yol=%.3f kalkis=%.3f yaw=%.0f vr_w=%.2f dinlen=%s donus=%.2f sy=%d" % [t, k, t - e["t0"], yol, e["yuk"],
							rad_to_deg(p.rotation.y), p.rig._vr_w, p.rig.is_dinlen, p.rig.body.rotation.y, g._seyrek])
				e["t0"] = -1.0
			e["q"] = q
	if t + d * 2.0 >= float(OS.get_environment("IS_YER")):
		var ks := _ay.keys()
		_ay["bitti"] = true
		for p in _kl:
			print("ISKOL_TOPLAM %d karede en cok dirsek=%.1f cm bilek=%.1f cm dirsek_z=%.2f..%.2f" % [wf.builders.find(p), _kl[p][1] * 100.0, _kl[p][2] * 100.0, _kl[p][3], _kl[p][4]])
		for k: String in ks:
			if _ay[k] is Dictionary:
				print("ISAYAK_TOPLAM %s kayma=%.3f adim=%.3f olay=%d gorunen=%.1f sn diz=%.0f bilek_y=%.3f zemin_isin=%.3f zemin_ry=%.3f yerel=%s kalca=%s bas=%s" % [k, _ay[k]["kayma"], _ay[k]["adim"], _ay[k]["n"], _ay[k]["s"],
						float(_ay[k].get("diz", 0.0)) / maxf(_ay[k]["s"], 0.001), float(_ay[k].get("dy", 0.0)) / maxf(_ay[k]["s"], 0.001),
						float(_ay[k].get("zr", 0.0)) / maxf(_ay[k]["s"], 0.001), float(_ay[k].get("zf", 0.0)) / maxf(_ay[k]["s"], 0.001), ((_ay[k].get("yl", Vector3.ZERO) as Vector3) / maxf(_ay[k]["s"], 0.001)).snapped(Vector3.ONE * 0.01),
						((_ay[k].get("kl", Vector3.ZERO) as Vector3) / maxf(_ay[k]["s"], 0.001)).snapped(Vector3.ONE * 0.01), _ay[k].get("kn", "")])


func _physics_process(d: float) -> void:
	if wf == null:
		if Engine.get_physics_frames() % 20 == 0 and get_tree().current_scene:
			wf = _bul(get_tree().current_scene)
			if wf != null and OS.has_environment("IS_AYAK"):
				# başsızda frame_pre_draw yok: aktarım process_frame'de, sonra bağlanan sonra çalışır
				(get_tree().process_frame if DisplayServer.get_name() == "headless" else RenderingServer.frame_pre_draw).connect(_ayak_ciz)      # çizilecek poz (fizik adımında ham klip pozu okunabiliyor)
		return
	t += d
	if OS.has_environment("IS_IZ"):      # yer değiştiren işçi: her 4 cm'lik oynama bir satır
		for p: Node3D in wf.builders:
			var e: Vector3 = _once.get(p, Vector3.INF)
			if e == Vector3.INF or e.distance_to(p.global_position) > 0.04:
				_once[p] = p.global_position
				print("ISIZ t=%.2f %d yer=%s taban=%.2f yaw=%.0f" % [t, wf.builders.find(p), p.position.snapped(Vector3.ONE * 0.01), wf._ry(p.position.x, p.position.z), rad_to_deg(p.rotation.y)])
	if OS.has_environment("IS_ESKIYON") and t > float(OS.get_environment("IS_YER")) * 0.4:      # bekleyen işçi eski yönünde
		for p: Node3D in wf.builders:
			if p.rig.is_dinlen:
				p.rotation.y = wf._is[p]["yaw"]
	if t < float(OS.get_environment("IS_YER")):
		return
	set_physics_process(false)
	var sp := (wf as Node3D).get_world_3d().direct_space_state
	for p: Node3D in wf.builders:
		var o := p.global_position
		var s := "ISYER %s yer=%s yaw=%.0f" % [p.name, o.snapped(Vector3.ONE * 0.01), rad_to_deg(p.global_rotation.y)]
		for h: float in [0.35, 0.8]:
			s += " h%.2f=[" % h
			for k in 16:
				var a := k * TAU / 16.0
				var yon := p.global_basis.z.normalized().rotated(Vector3.UP, a)
				var q := PhysicsRayQueryParameters3D.create(o + Vector3(0, h, 0), o + Vector3(0, h, 0) + yon * 2.0)
				if p is CollisionObject3D:
					q.exclude = [(p as CollisionObject3D).get_rid()]
				var r := sp.intersect_ray(q)
				s += "%d:%s " % [roundi(rad_to_deg(a)), "-" if r.is_empty() else "%.2f%s" % [o.distance_to(r["position"] - Vector3(0, h, 0)), "k" if r["collider"] is CharacterBody3D else ""]]
			s += "]"
		var en := INF
		for c: Dictionary in wf.crew:
			var a: Vector3 = (wf as Node3D).to_global(c["a"])
			var b: Vector3 = (wf as Node3D).to_global(c["b"])
			en = minf(en, Geometry3D.get_closest_point_to_segment(o, Vector3(a.x, o.y, a.z), Vector3(b.x, o.y, b.z)).distance_to(o))
		s += " kati=%s kalabalik=%s is=%s" % [Unclip.in_solid(wf, o, 0.25), Unclip.crowded(p, o, 0.6), wf.get("_is").get(p, {}) if wf.get("_is") != null else "-"]
		s += " serit=%.2f hedef=%s vr=%s" % [en, p.to_local(p.rig.is_hedef).snapped(Vector3.ONE * 0.01) if p.rig.is_hedef != Vector3.INF else "-", p.rig._vr]
		print(s)
	for p: Node3D in wf.builders:
		if OS.has_environment("IS_YINE") and wf.get("_is").has(p):
			wf._is_kur(p)
			var di: Dictionary = wf.get("_is")[p]
			print("ISYINE %s yer=%s yaw=%.0f is=%s ust=%s n=%s" % [p.name, p.position.snapped(Vector3.ONE * 0.01), rad_to_deg(p.rotation.y), di["is"],
				p.to_local(p.rig.is_hedef).snapped(Vector3.ONE * 0.01) if p.rig.is_hedef != Vector3.INF else "-", di["n"].get_child_count() if di["n"] else -1])
			var bs := "  r=boy "
			var o2 := p.global_position
			for a in 9:
				var aa := (a - 4) * 0.35
				for r: float in [0.55, 0.75, 0.9]:
					var g := p.global_transform * (Vector3(sin(aa), 0, cos(aa)) * r)
					var hh := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2.2, 0), g + Vector3(0, 0.3, 0), 1))
					bs += "%.0f:%.2f=%s " % [rad_to_deg(aa), r, "-" if hh.is_empty() else "%.2f(%.2f)" % [hh["position"].y - p.global_position.y, _ust(hh["collider"].get_parent(), g, o2)]]
			print(bs)
			if di["n"] == null or di["n"].get_child_count() == 1:
				# Neden yer yok: her kayma yönünde ilk engel
				for r: float in [0.0, 0.6, 1.2]:
					for k in (8 if r > 0.0 else 1):
						var o: Vector3 = p.position + Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r
						o.y = wf._ry(o.x, o.z)
						print("  r=%.1f k=%d serit=%.2f kati=%s ara=%s kalab=%s" % [r, k, wf._is_serit(o), wf._is_kati(o, 0.28), wf._is_arada(p.position, o), Unclip.crowded(p, wf.global_transform * o, 0.75)])
	# Bekleyen işçinin aleti (kişinin yerelindeki kutusu) ve aletin GÖRÜNEN ağının kenarlarını kesen set üçgeni sayısı
	for p: Node3D in wf.builders:
		if not p.rig.is_dinlen or p._tools.is_empty():
			continue
		var tri: PackedVector3Array = wf._is_ucgenler(wf.get_parent(), p.global_position, 1.3, 0.3, 1.6)
		var kendi: PackedVector3Array = wf._is_ucgenler(p, p.global_position, 1.3, 0.3, 1.6)      # kişinin kendisi sayılmaz
		var kendi_k := {}
		for q in kendi:
			kendi_k[q.snapped(Vector3.ONE * 0.001)] = true
		var kutu := AABB()
		var bas := true
		var kes := {}
		for m in (p._tools[0] as Node).find_children("*", "MeshInstance3D", true, false):
			if (m as MeshInstance3D).mesh == null or not (m as MeshInstance3D).is_visible_in_tree():
				continue
			var yz: PackedVector3Array = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_faces()
			for i in yz.size():
				var l := p.to_local(yz[i])
				kutu = AABB(l, Vector3.ZERO) if bas else kutu.expand(l)
				bas = false
			for i in range(0, tri.size(), 3):
				if kendi_k.has(tri[i].snapped(Vector3.ONE * 0.001)):
					continue
				var tk := AABB(tri[i], Vector3.ZERO).expand(tri[i + 1]).expand(tri[i + 2]).grow(0.01)
				for k in range(0, yz.size(), 3):
					if tk.has_point(yz[k]) or tk.intersects_segment(yz[k], yz[k + 1]):
						if Geometry3D.segment_intersects_triangle(yz[k], yz[k + 1], tri[i], tri[i + 1], tri[i + 2]) != null:
							kes[i] = true
							break
		if kes.size() > 20:      # hangi ağ: kesen ilk üçgenin sahibi
			var t0: Vector3 = tri[kes.keys()[0]]
			print("ISDINLEN   kesen yerel=", p.to_local(t0).snapped(Vector3.ONE * 0.01))
		var yk := [INF, INF]      # en yakın kişi: aleti tutan kola, aletin yarısına (yatay)
		for q: Node3D in get_tree().get_nodes_in_group("persons"):
			if q != p and q.is_visible_in_tree() and absf(q.global_position.y - p.global_position.y) < 0.9:
				var l := p.to_local(q.global_position)
				yk[0] = minf(yk[0], Vector2(l.x - 0.42, l.z - 0.05).length())
				yk[1] = minf(yk[1], Vector2(l.x - 0.4, l.z - 0.6).length())
		if OS.has_environment("IS_NEDEN"):      # her kaymada kaç yön açık; değilse hangi koşul
			for r: float in [0.0, 0.3, 0.45, 0.6, 0.9, 1.2]:
				for k in (8 if r > 0.0 else 1):
					var o: Vector3 = p.position + Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r
					o.y = wf._ry(o.x, o.z)
					var acik := []
					for ky in 16:
						if wf._is_alet_acik(p, o, Basis(Vector3.UP, ky * TAU / 16.0)):
							acik.append(roundi(ky * 22.5))
					var enk := INF
					for q: Node3D in get_tree().get_nodes_in_group("persons"):
						if q != p and q.is_visible_in_tree():
							enk = minf(enk, Vector2(q.global_position.x - (wf.global_transform * o).x, q.global_position.z - (wf.global_transform * o).z).length())
					print("ISDINLEN   r=%.2f k=%d serit=%.2f kati=%s ara=%s kisi=%.2f acik=%s" % [r, k, wf._is_serit(o), wf._is_kati(o, 0.28), wf._is_arada(p.position, o), enk, acik])
		print("ISDINLEN   en yakin kisi kola=%.2f alete=%.2f" % yk)
		print("ISDINLEN %d alet kutusu=%s..%s kesen_ucgen=%d (ucgen %d)" % [wf.builders.find(p), kutu.position.snapped(Vector3.ONE * 0.01), kutu.end.snapped(Vector3.ONE * 0.01), kes.size(), tri.size() / 3])
	if OS.has_environment("IS_SURE"):      # yeniden kurmanın maliyeti (ms): yerinde ve kaydırarak
		for p: Node3D in wf.builders:
			var sr := []
			for kay: bool in [false, false, true]:
				var t0 := Time.get_ticks_usec()
				wf._is_kur(p, kay)
				sr.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1))
			print("ISSURE %d is_var=%s ms(yerinde, yerinde, kay)=%s" % [wf.builders.find(p), wf._is[p]["n"] != null, sr])
	for c: Dictionary in wf.crew:
		print("ISYER serit ", (c["a"] as Vector3).snapped(Vector3.ONE * 0.1), " ", (c["b"] as Vector3).snapped(Vector3.ONE * 0.1))
	get_tree().quit()
