extends Node3D
## 0.99.144 tanı: gösterilen yaprak (Rig.hold_item okumadan, dönmeden) kart tutuşu kişi başına. Nihat ile otağın iç oğlanı
## (börklü: asker_yeniceri modeli) yan yana; her biri için hedef el dönüşü ile gerçek el dönüşü arası açı, çimdik ekseni
## (hedefin u'su) ile kart parmaklarının gerçek işaret–başparmak ekseni arası açı ve yaprağın normali. Önden 3/4, oyuncu
## yönü ve yandan kare.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/goster_kare.tscn --
##   kareler=<dizin> [yuru=1]

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const Kesisim := preload("res://tests/_karakter/kesisim.gd")

const KISILER := [
	["nihat", {"coat": Color("6a6a6a"), "pants": Color("4a4a4a"), "hat": "fedora", "face": "nihat", "mustache": true,
		"skin": Color("e0b08a")}, "SPK_NIHAT"],
	["ic_oglani", {"coat": Color("efe0b8"), "pants": Color("8a1c24"), "hat": "bork", "skin": Color("e6b88a"),
		"hair": Color("2a1e14")}, ""],
]

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/goster_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	add_child(_kam)
	var kisiler: Array = []
	var x := 0.0
	for k: Array in KISILER:
		var s := Person.new(k[1])
		if k[2] != "":
			s.set_meta("spk", k[2])
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		add_child(s)
		s.position = Vector3(x, 0, 0)
		kisiler.append([k[0], s])
		x += 4.0
	for i in 6:
		await get_tree().process_frame
	if _arg("takip") == "1":
		# Otağdaki gibi: iç oğlanı yürür, durur, kâğıdı alır, tahta döner; ilk 40 güncellemede el/parmak/yaprak
		for e: Array in kisiler:
			var tw0 := create_tween()
			tw0.tween_property(e[1], "position", (e[1] as Person).position + Vector3(0, 0, 2), 1.2)
		await get_tree().create_timer(1.4).timeout
	# alici=<sağa m>,<öne m>: gösterilen yaprağın alıcısı (oyunda tahttaki Sultan; GDeri "goster_alici" metası) kişinin önünde
	# yana kayık bir noktada; GOSOLC yazılı yüzün ona açısını basar
	if _arg("alici") != "":
		var ap := _arg("alici").split(",")
		for e: Array in kisiler:
			var s0: Person = e[1]
			var al := Node3D.new()
			add_child(al)
			al.global_position = s0.global_position - s0.global_basis.x * float(ap[0]) + s0.global_basis.z * float(ap[1])
			s0.set_meta("goster_alici", al)
	for e: Array in kisiler:
		var fm := Handover.form_model()
		if _arg("golgesiz") == "1":
			# Tanı: kâğıdın gölgesi kolu karartıyor mu
			for c in fm.find_children("*", "GeometryInstance3D", true, false):
				(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if fm is GeometryInstance3D:
				(fm as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(e[1] as Person).receive_item(fm, (e[1] as Person).global_position + Vector3(0.3, 1.2, 0.6), false, false)
	if _arg("takip") == "1":
		await get_tree().create_timer(0.06).timeout
		for e: Array in kisiler:
			(e[1] as Person).face_toward((e[1] as Person).global_position + Vector3(-5, 0, -3))
		for i in 40:
			await get_tree().process_frame
			for e: Array in kisiler:
				var g = (e[1] as Person).get_node_or_null("GDeri")
				print("TAKIP i=%d t=%.3f kisi=%s %s" % [i, Time.get_ticks_msec() / 1000.0, e[0], _olc(g)])
	for i in 60:
		await get_tree().process_frame
	if _arg("izle") != "":
		# Tanı (12'nin oyuncu karesi: kâğıt elden kopuk): konuşan kişi, oyuncu uzaklığında kamera; her çizimden sonra
		# başparmak ucunun yaprağın yerel çerçevesindeki yeri (cm) ve tutuşun yazıldığı kare
		var kim: Person = kisiler[0][1]
		kim.remove_meta("no_talk")
		kim.talking = _arg("izle") == "konus"
		var pk := kim.global_position
		_kam.global_position = pk + kim.global_basis.z * 3.0 + kim.global_basis.x * 0.8 + Vector3(0, 1.6, 0)
		_kam.look_at(pk + Vector3(0, 1.2, 0), Vector3.UP)
		_kam.current = true
		for i in 150:
			await RenderingServer.frame_post_draw
			var g = kim.get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			for z: Dictionary in g._zincir:
				if z["tur"] != "kol" or z["yan"] != "r":
					continue
				var m = z.get("gy_m")
				var sk: Skeleton3D = g.skel
				var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
				var ti := sk.find_bone(y + "Thumb4")
				var ii := sk.find_bone(y + "Index4")
				var hn: Node3D = kim.rig._held
				var mm: Node3D = hn.get_child(0) if hn != null and hn.get_child_count() > 0 else null
				if mm == null or ti < 0:
					continue
				var inv := mm.global_transform.affine_inverse()
				var tw := sk.global_transform * sk.get_bone_global_pose(ti).origin
				var iw := sk.global_transform * sk.get_bone_global_pose(ii).origin
				var sc := mm.global_basis.get_scale()
				var tl := inv * tw
				var il := inv * iw
				print("IZLE i=%d kare=%d gy_t=%d son=%d guncel=%s gy_m=%s bas=(%.1f,%.1f,%.1f) isaret=(%.1f,%.1f,%.1f) yaprak=%s" % [
					i, Engine.get_process_frames(), int(z.get("gy_t", -1)), g._son_kare, str(g._guncel), str(m != null),
					tl.x * sc.x * 100, tl.y * sc.y * 100, tl.z * sc.z * 100, il.x * sc.x * 100, il.y * sc.y * 100,
					il.z * sc.z * 100, str(mm.global_position)])
			if i in [20, 60, 100, 140]:
				get_viewport().get_texture().get_image().save_png(_arg("kareler", "/tmp/goster_kare").path_join("izle_%d.png" % i))
		get_tree().quit()
		return
	if _arg("devret") == "1":
		# 12 gibi: iç oğlanı gösterdiği formun kopyasını okuyana verir (chapter12._give_to_fatih: model.duplicate(),
		# release_item, receive_item(read)); burada okuyan Nihat. Okunan yüzün okuyana dönüklüğü basılır
		var veren: Person = kisiler[1][1]
		var alan: Person = kisiler[0][1]
		var hn: Node3D = veren.rig._held
		if hn != null and hn.get_child_count() > 0:
			var m0 := hn.get_child(0) as Node3D
			var from := m0.global_position
			var m2 := m0.duplicate() as Node3D
			veren.rig.release_item()
			alan.receive_item(m2, from, true)
			for i in 60:
				await get_tree().process_frame
			var bas := alan.global_position + Vector3(0, 1.6, 0)
			print("OKUYUZ on=%.2f (+z yüzü okuyanın başına dönük: > 0)" % m2.global_basis.z.normalized().dot((bas - m2.global_position).normalized()))
	if _arg("yuru") == "1":
		# Otağdaki iç oğlanı gibi: konum aradeğerle yürür (OtagHall.page_walk), kare yürürken
		for e: Array in kisiler:
			var s0: Person = e[1]
			s0.face_toward(s0.global_position + Vector3(0, 0, 10))
			var tw := create_tween()
			tw.tween_property(s0, "position", s0.position + Vector3(0, 0, 6), 6.0 / 1.5)
		await get_tree().create_timer(0.8).timeout
	for e: Array in kisiler:
		var s: Person = e[1]
		var g = s.get_node_or_null("GDeri")
		print("GOSTERKARE kisi=%s model=%s %s" % [e[0], str(g.ad) if g and g.giyili() else "YOK", _olc(g)])
		var hn0: Node3D = s.rig._held
		print("KESISIM kisi=%s %s" % [e[0], Kesisim.olc(g, hn0.get_child(0) if hn0 != null and hn0.get_child_count() > 0 else null)])
		_gos_olc(e[0], g, s)
		var p := s.global_position
		var ileri := s.global_basis.z
		var sag := s.global_basis.x
		await _cek(dir, "%s_on34" % e[0], p + ileri * 1.5 - sag * 0.7 + Vector3(0, 1.45, 0), p + Vector3(0, 1.1, 0))
		await _cek(dir, "%s_on" % e[0], p + ileri * 1.7 + Vector3(0, 1.4, 0), p + Vector3(0, 1.1, 0))
		await _cek(dir, "%s_yan" % e[0], p - sag * 1.6 + ileri * 0.3 + Vector3(0, 1.3, 0), p + Vector3(0, 1.05, 0))
		# Oyundaki yakın karenin yan açısı (YakinKare "yan": odaktan +x 1,6, +z 0,4, yukarı 0,2; kâğıdın yanı)
		var od := YakinKare._odak(s)
		await _cek(dir, "%s_yan2" % e[0], od + sag * 1.6 + ileri * 0.4 + Vector3(0, 0.2, 0), od)
	get_tree().quit()


func _olc(g) -> String:
	if g == null or not g.giyili():
		return "-"
	var out := ""
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var skel: Skeleton3D = g.skel
		var hp := skel.get_bone_global_pose(z["kem"][2])
		var gercek := Quaternion(hp.basis.orthonormalized())
		var hedef: Quaternion = z.get("kv_q", Quaternion.IDENTITY)
		var fark := rad_to_deg(gercek.angle_to(hedef))
		var gx: Transform3D = skel.global_transform
		var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
		var ii := skel.find_bone(y + "Index4")
		var ti := skel.find_bone(y + "Thumb4")
		var u_g := Vector3.ZERO
		if ii >= 0 and ti >= 0:
			u_g = (skel.get_bone_global_pose(ii).origin - skel.get_bone_global_pose(ti).origin).normalized()
		var b: Dictionary = z["kv_b"]
		var cp: Dictionary = Kavrama.cimdik_poz(b, gx.basis.get_scale().x)
		var Ra := Basis(gercek * (b["hq0"] as Quaternion).inverse())
		var u_h := (Ra * (cp["u"] as Vector3)).normalized()
		var f_h := (Ra * (b["f0"] as Vector3)).normalized()
		var dunya := func(v: Vector3) -> String:
			var w := (gx.basis * v).normalized()
			return "(%.2f,%.2f,%.2f)" % [w.x, w.y, w.z]
		var H: Vector3 = z.get("kv_H", Vector3.INF)
		out += "el_hedef_aci=%.1f u_kart_cimdik_aci=%.1f u_kart=%s u_cimdik=%s parmak=%s bilek_hedef_m=%.3f" % [
			fark, rad_to_deg(u_g.angle_to(u_h)), dunya.call(u_g), dunya.call(u_h), dunya.call(f_h),
			(gx * hp.origin).distance_to(gx * H) if H != Vector3.INF else -1.0]
		var m = z.get("gy_m")
		if m != null and is_instance_valid(m):
			var ol: Array = g._goster_olcu(m)
			var kp: Dictionary = Kavrama.kart_poz(b, gx.basis.get_scale().x, float(ol[4]))
			out += " yan=%.3f (ol %.3f) alt=%.3f x_kenar=%.3f kok=%.3f" % [g._goster_yan(b, kp, ol), float(ol[3]), g._goster_alt(z, kp, ol).x,
				float(kp.get("x_kenar", -1.0)), float(kp.get("kok", -1.0))]
			var mb: Basis = (m as Node3D).global_basis
			out += " yaprak_x=(%.2f,%.2f,%.2f) yaprak_y=(%.2f,%.2f,%.2f) yaprak_z=(%.2f,%.2f,%.2f)" % [
				mb.x.normalized().x, mb.x.normalized().y, mb.x.normalized().z, mb.y.normalized().x, mb.y.normalized().y,
				mb.y.normalized().z, mb.z.normalized().x, mb.z.normalized().y, mb.z.normalized().z]
	return out


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.fov = 38.0
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP)
	_kam.current = true
	await get_tree().create_timer(0.6).timeout
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


## GOSOLC: gösterilen yaprağa göre sağ el (d: yazılı ön yüzün normali boyunca cm, + karşıdakine; ic: en yakın kenardan içeri
## cm), yükseklikler; avuc_N: avuç normali · yazılı yüzün normali; dirsek_dis: dirsek omuz çizgisinden kolun yanına (cm);
## kose_el: yaprağın tutan el yanındaki alt köşesinin elin kemiklerine en yakın uzaklığı (cm; küçükse köşe yumrukta biter);
## yuz_ileri: yazılı yüzün yatay normalinin gövdenin önünden −x'e (kişinin sağına) açısı; yuz_alici: alıcıya
## (goster_alici) yönle açısı (derece). Rig'in "r" kolu kişinin +x (sol) yanında
func _gos_olc(ad: String, g, s: Person) -> void:
	if g == null or not g.giyili():
		return
	var hn: Node3D = s.rig._held
	if hn == null or hn.get_child_count() == 0:
		return
	var kit := hn.get_child(0) as Node3D
	var k: AABB = g._yaprak(kit)
	if k.size == Vector3.ZERO:
		return
	var xf := kit.global_transform
	var sc := kit.global_basis.get_scale()
	var N := kit.global_basis.z.normalized()
	var C := xf * k.get_center()
	var ileri := s.global_basis.z.normalized()
	var sag := -s.global_basis.x.normalized()
	var y0 := s.global_position.y
	var ust := -INF
	var alt := INF
	var alt_dis := Vector3.ZERO
	var en_d := -INF
	for i in 8:
		var q := xf * k.get_endpoint(i)
		ust = maxf(ust, q.y)
		alt = minf(alt, q.y)
	var sk0: Skeleton3D = g.skel
	# Alt dış köşe: alt kenardaki köşelerden tutan elin yanında en dışta olanı
	var el_yan := 1.0
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			el_yan = signf(((sk0.global_transform * sk0.get_bone_global_pose(z["kem"][2]).origin) - C).dot(sag))
	for i in 8:
		var q := xf * k.get_endpoint(i)
		if q.y < alt + 0.02 and q.dot(sag) * el_yan > en_d:
			en_d = q.dot(sag) * el_yan
			alt_dis = q
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var out := "GOSOLC %s kagit_ust=%.3f kagit_alt=%.3f kagit_orta=%.3f" % [ad, ust - y0, alt - y0, C.y - y0]
	var nh := Vector3(N.x, 0, N.z).normalized()
	out += " yuz_ileri=%.0f" % rad_to_deg(atan2(nh.dot(sag), nh.dot(ileri)))
	if s.has_meta("goster_alici"):
		var al: Node3D = s.get_meta("goster_alici")
		var to := al.global_position - C
		to.y = 0.0
		out += " yuz_alici=%.0f" % rad_to_deg(nh.angle_to(to.normalized()))
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
		var omz := gx * sk.get_bone_global_pose(z["kem"][0]).origin
		var drs := gx * sk.get_bone_global_pose(z["kem"][1]).origin
		var elw := gx * sk.get_bone_global_pose(z["kem"][2]).origin
		var dis_y := sag * signf((omz - s.global_position).dot(sag))
		out += " omuz=%.3f dirsek=%.3f el=%.3f dirsek_dis=%.1f" % [omz.y - y0, drs.y - y0, elw.y - y0, (drs - omz).dot(dis_y) * 100.0]
		var i1 := sk.find_bone(y + "Index1")
		var p1 := sk.find_bone(y + "Pinky1")
		var m1 := sk.find_bone(y + "Middle1")
		if i1 >= 0 and p1 >= 0 and m1 >= 0:
			var a := (gx * sk.get_bone_global_pose(m1).origin) - elw
			var b := (gx * sk.get_bone_global_pose(i1).origin) - (gx * sk.get_bone_global_pose(p1).origin)
			out += " avuc_N=%.2f" % absf(a.cross(b).normalized().dot(N))
		var kose := INF
		var kose_ad := ""
		for bi in sk.get_bone_count():
			var bn := sk.get_bone_name(bi)
			if bn.begins_with(y) and (bn.contains("Hand") or bn.contains("Thumb") or bn.contains("Index") or bn.contains("Middle") \
					or bn.contains("Ring") or bn.contains("Pinky")):
				var dk := (gx * sk.get_bone_global_pose(bi).origin).distance_to(alt_dis)
				if dk < kose:
					kose = dk
					kose_ad = bn.trim_prefix(y)
		out += " kose_el=%.1f(%s)" % [kose * 100.0, kose_ad]
		for f in ["Hand", "Thumb4", "Index4", "Index2", "Middle4", "Ring4", "Pinky4"]:
			var b2 := sk.find_bone(y + f)
			if b2 < 0:
				continue
			var w := gx * sk.get_bone_global_pose(b2).origin
			var yl := xf.affine_inverse() * w
			var ic := 1e9
			for ax in 3:
				if ax == k.get_shortest_axis_index():
					continue
				ic = minf(ic, (k.size[ax] * 0.5 - absf(yl[ax] - k.get_center()[ax])) * sc[ax])
			# alt: alt kenarın üstünde (cm; eksi: alt kenarın altında)
			var li := k.get_longest_axis_index()
			out += " %s(d=%.1f,ic=%.1f,alt=%.1f)" % [f, N.dot(w - C) * 100.0, ic * 100.0, (yl[li] - k.position[li]) * sc[li] * 100.0]
		out += " kivrim"
		for p2 in ["Index", "Middle", "Ring", "Pinky"]:
			out += " %s=" % p2.substr(0, 1)
			for j in [1, 2, 3]:
				var bj := sk.find_bone("%s%s%d" % [y, p2, j])
				if bj < 0:
					continue
				var q2 := sk.get_bone_rest(bj).basis.get_rotation_quaternion().inverse() * sk.get_bone_pose_rotation(bj)
				out += "%s%.0f" % ["" if j == 1 else "/", rad_to_deg(q2.get_angle())]
	print(out)
