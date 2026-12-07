extends Node3D
## Oturan/ayakta dizi: uzun giysililer (etek ağırlığı + astar) önce/sonra denetimi. Kareler /root/is/m17/dizi/.
var CIKTI := OS.get_environment("DIZI_CIKTI") if OS.get_environment("DIZI_CIKTI") != "" else "/root/is/m17/dizi/"
var KIM := [["SPK_GURANI", false], ["SPK_SEHZADE", true], ["SPK_HALIL", false], ["SPK_RADU", true], ["SPK_VLAD", true], ["SPK_SINAN", false]] \
	if OS.get_environment("DIZI_KIM") == "" else _kim(OS.get_environment("DIZI_KIM"))

static func _kim(s: String) -> Array:
	var a: Array = []
	for k in s.split(","):
		a.append([k.trim_suffix(":c"), k.ends_with(":c")])
	return a

func _ready() -> void:
	calistir.call_deferred()

func _cek(ad: String) -> void:
	var ts := Engine.time_scale
	Engine.time_scale = 0.0
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(CIKTI + ad + ".png")
	Engine.time_scale = ts

func calistir() -> void:
	await get_tree().process_frame
	GameState.autotest = true
	var kok := Node3D.new()
	add_child(kok)
	KumOva.kur(kok)
	var kisiler: Array = []
	if OS.get_environment("DIZI_MUHAFIZ") != "":
		# 17e muhafızları (mızraklı) + Halil
		for i in 3:
			var p: Person
			if i < 2:
				p = Person.new({"coat": Color("b3262d"), "pants": Color("3a2a20"), "hat": "bork", "mustache": true, "skin": Color("d8a888")})
				p.set_meta("no_talk", true)
			else:
				p = Person.new({"face": "candarli", "hat": "vizier", "beard": true})
				p.set_meta("spk", "SPK_HALIL")
			kok.add_child(p)
			p.position = Vector3(-2.75 + i * 1.1, 0, 0)
			if i < 2:
				p.equip("spear")
			kisiler.append(p)
	else:
		for i in KIM.size():
			var p := Person.new({"child": KIM[i][1], "hat": "turban", "beard": not KIM[i][1]})
			p.set_meta("spk", KIM[i][0])
			kok.add_child(p)
			p.position = Vector3((i - 2.5) * 1.1, 0, 0)
			kisiler.append(p)
	var kam := Camera3D.new()
	kam.fov = 50.0
	kok.add_child(kam)
	for i in 60:
		await get_tree().process_frame
	if OS.get_environment("DIZI_SWING") != "":
		# Değnekli hoca: "swing" tepkisi (kol başın üstüne, sonra iner) 0,2 / 0,38 / 0,5 / 0,7 sn
		var hp := kisiler[0] as Person
		hp.equip("rod")
		for i in 30:
			await get_tree().process_frame
		var o: Vector3 = hp.global_position
		kam.look_at_from_position(o + Vector3(0.8, 1.4, 3.2), o + Vector3(0, 1.1, 0), Vector3.UP)
		hp.emote("swing")
		var tq := 0.0
		while hp.rig.arm_r.rotation.x > -2.3 and tq < 0.8:
			await get_tree().process_frame
			tq += get_process_delta_time()
		for hedef in [0.2]:
			await _cek("swing_%d" % int(hedef * 100))
			var g = hp.get_node_or_null("GDeri")
			var el_b: Node3D = hp.get("_elbow_r")
			print("SWING t=%.2f bebek_el=%s model_el=%s kol=%s lock=%d" % [hedef, str(el_b.global_transform * (el_b.get_meta("hand", Vector3(0, -0.27, 0)) as Vector3)), str(g.el_konumu("r")) if g else "-", str(hp.rig.arm_r.rotation), hp.rig.lock])
		get_tree().quit()
		return
	if OS.get_environment("DIZI_OKCU") != "":
		# Yaylı okçu "aim" (yay gerilir): yandan, arkadan, önden
		var ok := kisiler[0] as Person
		ok.equip("bow")
		for i in 30:
			await get_tree().process_frame
		ok.rig.activity = "aim"
		var yay := ok.find_child("Bow", true, false) as Node3D
		if yay:
			yay.rotation.x = 1.45
		for i in 40:
			await get_tree().process_frame
		var o: Vector3 = ok.global_position
		for ad in [["okcu_yan", Vector3(2.6, 1.2, 0.3)], ["okcu_arka", Vector3(0.6, 1.3, -2.8)], ["okcu_on", Vector3(0.4, 1.2, 2.8)]]:
			kam.look_at_from_position(o + (ad[1] as Vector3), o + Vector3(0, 1.0, 0), Vector3.UP)
			await _cek(ad[0])
		get_tree().quit()
		return
	if OS.get_environment("DIZI_PABUC") != "":
		for p in kisiler:
			var g = p.get_node_or_null("GDeri")
			if g:
				g.pabuc_giy(Color("a8262f"))
		for i in 5:
			await get_tree().process_frame
		var o: Vector3 = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(0.5, 0.45, 1.0), o + Vector3(0, 0.08, 0), Vector3.UP)
		await _cek("pabuc_yakin")
		for p in kisiler:
			Walker.go(p, p.position + Vector3(0, 0, 3.0), 1.2)
		for i in 45:
			await get_tree().process_frame
		o = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(-1.2, 0.5, 0.4), o + Vector3(0, 0.15, 0), Vector3.UP)
		await _cek("pabuc_yuru")
		get_tree().quit()
		return
	kam.look_at_from_position(Vector3(0, 1.1, 5.2), Vector3(0, 0.8, 0), Vector3.UP)
	await _cek("ayakta_on")
	kam.look_at_from_position(Vector3(0, 1.1, -5.2), Vector3(0, 0.8, 0), Vector3.UP)
	await _cek("ayakta_arka")
	if OS.get_environment("DIZI_DUR") != "":
		# Kısa koşu, dur; duruştan 0,3 / 0,6 / 0,9 / 1,5 sn sonra önden kare (koşudan duruşa geçişte kollar)
		var ws: Array = []
		for p in kisiler:
			ws.append(Walker.go(p, p.position + Vector3(0, 0, 3.0), 2.8))
		var t0 := 0.0
		while t0 < 6.0:
			var hepsi := true
			for p in kisiler:
				if (p as Node3D).position.z < 2.9:
					hepsi = false
			if hepsi:
				break
			await get_tree().process_frame
			t0 += get_process_delta_time()
		if OS.get_environment("DIZI_MUHAFIZ") != "":
			(kisiler[2] as Person).emote("bow")
		var gecen := 0.0
		for hedef in [0.3, 0.6, 0.9, 1.5]:
			while gecen < hedef:
				await get_tree().process_frame
				gecen += get_process_delta_time()
			kam.look_at_from_position(Vector3(-1.65, 1.0, 6.5), Vector3(-1.65, 0.7, 3.0), Vector3.UP)
			await _cek("dur_%d" % int(hedef * 10))
		get_tree().quit()
		return
	if OS.get_environment("DIZI_YURU") != "":
		for p in kisiler:
			Walker.go(p, p.position + Vector3(0, 0, 6.0), 1.3)
		for i in 40:
			await get_tree().process_frame
		var o: Vector3 = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(0.3, 1.1, 3.0), o + Vector3(0, 0.8, 0), Vector3.UP)
		await _cek("yuru_on")
		o = (kisiler[0] as Node3D).global_position
		kam.look_at_from_position(o + Vector3(-3.0, 1.0, 0.3), o + Vector3(0, 0.8, 0), Vector3.UP)
		await _cek("yuru_yan")
		get_tree().quit()
		return
	for p in kisiler:
		p.set_activity(OS.get_environment("DIZI_ETK") if OS.get_environment("DIZI_ETK") != "" else "sit_ground")
	for i in 90:
		await get_tree().process_frame
	if OS.get_environment("DIZI_KEMIK") != "":
		# Tanı: oturuşta bacak kemiklerinin dünya konumu (kişinin ayak tabanına göre, metre)
		for p in kisiler:
			var g = p.get_node_or_null("GDeri")
			if g == null:
				continue
			var sk: Skeleton3D = g.skel
			var o: Vector3 = (p as Node3D).global_position
			var sat := "KEMIK %s" % g.ad
			for nm in ["Pelvis", "L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Foot", "Spine01"]:
				var bi := sk.find_bone(nm)
				if bi >= 0:
					var w: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin - o
					sat += " %s=(%.2f,%.2f,%.2f)" % [nm, w.x, w.y, w.z]
			print(sat)
	if OS.get_environment("DIZI_KANAT") != "":
		_kanat(kisiler[0] as Person)
	if OS.get_environment("DIZI_YAKIN") != "":
		var o: Vector3 = (kisiler[0] as Node3D).global_position
		if OS.get_environment("DIZI_ISARET") != "":
			# Tanı: sopanın ucu (kisi._tip, mor) ve kökü (camgöbeği) dünyada işaret
			var tip = (kisiler[0] as Person).get("_tip")
			var tl = (kisiler[0] as Person).get("_tools")
			for spec in [[tip, Color(1, 0, 1)], [tl[1] if tl is Array and tl.size() > 1 else null, Color(0, 1, 1)]]:
				if spec[0] is Node3D:
					var s := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = 0.03
					sm.height = 0.06
					s.mesh = sm
					var mt := StandardMaterial3D.new()
					mt.albedo_color = spec[1]
					mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mt.no_depth_test = true
					s.material_override = mt
					kok.add_child(s)
					s.global_position = (spec[0] as Node3D).global_position
					print("ISARET %s" % str(s.global_position))
			if OS.get_environment("DIZI_SOPA_GIZLE") != "" and tl is Array and tl.size() > 1:
				if OS.get_environment("DIZI_SOPA_GIZLE") == "kirmizi":
					for c in (tl[1] as Node3D).get_children():
						if c is MeshInstance3D:
							var mr := StandardMaterial3D.new()
							mr.albedo_color = Color(1, 0, 0)
							mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
							(c as MeshInstance3D).material_override = mr
				else:
					(tl[1] as Node3D).visible = false
				# orta nokta işareti (sarı)
				var s2 := MeshInstance3D.new()
				var sm2 := SphereMesh.new()
				sm2.radius = 0.025
				sm2.height = 0.05
				s2.mesh = sm2
				var mt2 := StandardMaterial3D.new()
				mt2.albedo_color = Color(1, 1, 0)
				mt2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt2.no_depth_test = true
				s2.material_override = mt2
				kok.add_child(s2)
				s2.global_position = (tl[1] as Node3D).global_transform * Vector3(0, 0.22, 0)
				# aynı dönüşümle taze silindir (yeşil): çizim bayat mı
				for c in (tl[1] as Node3D).get_children():
					if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh:
						var yc := MeshInstance3D.new()
						yc.mesh = (c as MeshInstance3D).mesh
						var mt3 := StandardMaterial3D.new()
						mt3.albedo_color = Color(0, 1, 0)
						mt3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
						yc.material_override = mt3
						kok.add_child(yc)
						yc.global_transform = (c as MeshInstance3D).global_transform
						print("ISARET yesil %s" % str(yc.global_transform))
		for ad in [["yakin_on", Vector3(0.2, 1.0, 1.4)], ["yakin_yan", Vector3(1.4, 0.9, 0.3)], ["yakin_ust", Vector3(0.3, 1.6, 0.6)]]:
			kam.look_at_from_position(o + (ad[1] as Vector3), o + Vector3(0, 0.55, 0.15), Vector3.UP)
			await _cek(ad[0])
		get_tree().quit()
		return
	kam.look_at_from_position(Vector3(0, 1.3, 4.6), Vector3(0, 0.3, 0), Vector3.UP)
	await _cek("oturan_on")
	kam.look_at_from_position(Vector3(0, 1.3, -4.6), Vector3(0, 0.3, 0), Vector3.UP)
	await _cek("oturan_arka")
	for p in kisiler:
		print("DIZI %s ad=%s" % [p.get_meta("spk"), str(p.get_node("GDeri").ad) if p.get_node_or_null("GDeri") else "-"])
	get_tree().quit()


## Tanı: oturuşta deri dönüşümü işlemcide; kucağın üstünde (kişi yerelinde önde, y 0,22–0,5) kalan köşelerin baskın kemikleri
func _kanat(p: Person) -> void:
	var g = p.get_node_or_null("GDeri")
	var sk: Skeleton3D = g.skel
	var inv: Transform3D = p.global_transform.affine_inverse()
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin == null or mi.mesh == null:
			continue
		var bind_m: Array = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			bind_m.append([bi, sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b)])
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / v.size()
		var say := {}
		var n := 0
		var ornek := 0
		for k in v.size():
			var q := Vector3.ZERO
			var enb := -1
			var enw := 0.0
			for j in bpv:
				var w := we[k * bpv + j]
				if w <= 0.0:
					continue
				var bm: Array = bind_m[bo[k * bpv + j]]
				q += ((bm[1] as Transform3D) * v[k]) * w
				if w > enw:
					enw = w
					enb = bm[0]
			var l: Vector3 = inv * q
			var bnm := sk.get_bone_name(enb)
			if bnm.contains("Calf") or bnm.contains("Thigh") or bnm == "Pelvis":
				var kova := "%s_y%d" % [bnm.substr(0, 6), int(l.y * 10.0)]
				say[kova] = int(say.get(kova, 0)) + 1
			if OS.get_environment("DIZI_KANAT") == "on" and l.z > float(OS.get_environment("DIZI_KANAT_Z")) if OS.get_environment("DIZI_KANAT_Z") != "" else false:
				n += 1
				if ornek < 25:
					ornek += 1
					var ws2 := ""
					for j in bpv:
						if we[k * bpv + j] > 0.02:
							ws2 += "%s:%.2f " % [sk.get_bone_name(bind_m[bo[k * bpv + j]][0]), we[k * bpv + j]]
					print("KANAT on yerel=%s dinlenme=%s %s" % [str(l), str(v[k]), ws2])
				continue
			if l.z > 0.1 and l.y > 0.22 and l.y < 0.5 and absf(l.x) < 0.3:
				n += 1
				var nm := sk.get_bone_name(enb)
				say[nm] = int(say.get(nm, 0)) + 1
				if ornek < 12 and (nm.contains("Calf") or nm.contains("Thigh") or nm == "Pelvis"):
					ornek += 1
					var ws := ""
					for j in bpv:
						if we[k * bpv + j] > 0.02:
							ws += "%s:%.2f " % [sk.get_bone_name(bind_m[bo[k * bpv + j]][0]), we[k * bpv + j]]
					print("KANAT ornek yerel=%s dinlenme=%s %s" % [str(l), str(v[k]), ws])
		print("KANAT %s yuzey0 kose=%d kucak_ustu=%d %s" % [g.ad, v.size(), n, str(say)])
