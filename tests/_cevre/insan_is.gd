extends Node3D
## Görüntüsüz ölçü (bassiz.sh): alet işlerinde başın kare kare adımı (25 kare/sn'ye göre cm), alkışta avuç arası, haçta elin yeri,
## tepkide meşalenin dikliği. bash arac/bassiz.sh res://tests/_cevre/insan_is.tscn [--ne=is,alkis,hac,mesale] [--kim=kadri,…]
const GDeri := preload("res://scripts/npc/g_deri.gd")
const GAyak := preload("res://scripts/npc/g_ayak.gd")
const ISL := ["stir", "hammer", "chop", "dig", "sweep", "saw", "paint", "push", "row"]
var kl: Array = []

func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and "=" in s:
			a[s.substr(2, s.find("=") - 2)] = s.substr(s.find("=") + 1)
	var ne: PackedStringArray = str(a.get("ne", "is,alkis,hac,mesale")).split(",")
	seed(1453)
	var yer := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(60, 1, 60)
	c.position.y = -0.5
	yer.add_child(c)
	add_child(yer)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.7, 9)
	cam.current = true
	var t0 := Time.get_ticks_msec()
	if a.has("ek"):      # --ek=C:/…/deneme.gd: dışarıdaki ölçü betiği (kos(sahne, seçenekler)), oyunun kendi kodu üstünde
		await load(str(a["ek"])).new().kos(self, a)
		print("EK BITTI")
		get_tree().quit()
		return
	if "is" in ne:
		for i in ISL.size():
			if a.has("is") and not ISL[i] in str(a["is"]).split(","):
				continue
			for j in 2:
				var ks := {"coat": [Color("8a6a3a"), Color("5a3a6a"), Color("6a7a5a")][(i + j) % 3], "pants": Color("4a3a2a"), "hat": "turban", "beard": i % 2 == 0, "mustache": true}
				if j == 1 and ISL[i] in ["stir", "sweep"]:
					ks = {"coat": Color("5a3a6a"), "pants": Color("4a3a2a"), "female": true, "hat": "scarf"}
				var p := _kisi(ISL[i] + str(j), ks, Vector3((i - 4) * 1.5, 0, 2.5 * j), "SPK_KADRI" if i == 0 and j == 0 else "")
				p.set_activity(ISL[i])
		await _bekle(3.0)
		Engine.time_scale = 0.8
		for v in (["yeni", "eski"] if not a.has("v") else str(a["v"]).split(",")):
			GDeri._yukyay44 = v != "eski"
			GAyak._isbek44 = v != "eski"
			GDeri._isagir43 = v != "isagir0"
			await _bekle(1.0)
			await _is_olc(v, float(a.get("sn", "12")))
		_temizle()
	Engine.time_scale = 1.0
	if "egim" in ne:
		await _egim(a)
		_temizle()
	Engine.time_scale = 0.5
	if "alkis" in ne or "hac" in ne or "mesale" in ne:
		var bak := [{"coat": Color("5a6a7a"), "pants": Color("3a3a4a"), "beard": true, "mustache": true}, {"coat": Color("8a4a48"), "pants": Color("4a4038"), "female": true},
			{"coat": Color("6a5a48"), "pants": Color("4a4038"), "hat": "turban", "mustache": true}]
		for i in 3:
			_kisi("k%d" % i, bak[i], Vector3(i * 1.5 - 1.5, 0, 0), "SPK_NIKO" if i == 0 else "")
		await _bekle(2.5)
		if "alkis" in ne:
			for k in kl:
				k[1].rig.activity = "clap"
			await _bekle(1.5)
			await _el_olc("alkis", 3.0)
			for k in kl:
				k[1].rig.activity = ""
			await _bekle(0.8)
		if "hac" in ne:
			for k in kl:
				k[1].rig.emote("cross_self")
			await _el_olc("hac", 2.9)
		if "mesale" in ne:
			for k in kl:
				k[1].equip("torch")
			await _bekle(1.5)
			for e in ["bow", "whisper", "laugh", "shrug", "point", "offer", "arms_cross", "cheer", "think", "facepalm"]:
				await _bekle(0.7)
				for k in kl:
					k[1].rig.emote(e)
				await _mesale_olc(e, 2.2)
	if "dok" in ne:
		await _dok(a)
	print("INSANIS BITTI %.0f sn" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()


func _kisi(ad: String, ks: Dictionary, yer: Vector3, spk := "") -> Person:
	var p := Person.new(ks)
	if spk != "":
		p.set_meta("spk", spk)
	elif not ks.get("female", false):
		p.set_meta("gderi_tip", "osm_isci")
	add_child(p)
	p.global_position = yer
	kl.append([ad, p])
	return p


func _temizle() -> void:
	for k in kl:
		k[1].queue_free()
	kl.clear()


func _bekle(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()


func _model(p: Node) -> String:
	var g = p.get_node_or_null("GDeri")
	return str(g.ad) + ("" if g.giyili() else "(giyilmedi)") if g else "-"


func _is_olc(v: String, sn: float) -> void:
	var once := {}
	var en := {}
	var top := {}
	var adim := {}
	var sic := {}      # 2 cm'yi geçen sıçrama sayısı
	var t := 0.0
	var n := 0
	for k in kl:
		en[k[0]] = [0.0, ""]
	while t < sn:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		n += 1
		for k in kl:
			var p: Node3D = k[1]
			var g = p.get_node_or_null("GDeri")
			if g == null or not g.giyili() or g._ga == null:
				continue
			var sk: Skeleton3D = g.skel
			var tr := p.global_transform.affine_inverse()
			var bas: Vector3 = tr * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin
			var kal: Vector3 = tr * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hip"))).origin
			var rb: Vector3 = tr * p.rig.head.global_position
			var hv: bool = float(g._ga.adim[0]) >= 0.0 or float(g._ga.adim[1]) >= 0.0
			var du := "%s wa=%.2f mx=%.3f/%.3f u=%.2f by=%.3f rx=%.3f pz=%.3f ey=%.3f ph=%.2f kn=%.2f/%.2f" % [g._bacak_neden, g._wa, g.model.position.x, g.model.position.z, g._durus_u, p.rig.body.position.y, p.rig.body.rotation.x, p.rig.body.position.z, g._ey_ofs.y, fmod(p.rig._t * 0.45, 1.0), p.rig.knee_l.rotation.x if p.rig.knee_l else 0.0, p.rig.knee_r.rotation.x if p.rig.knee_r else 0.0]
			if once.has(k[0]):
				var o: Array = once[k[0]]
				if hv and not o[2]:
					adim[k[0]] = int(adim.get(k[0], 0)) + 1
				# En az 36 ms'lik pencere: tek kareye bölünce kare süresinin titremesi 1 cm'yi 46 cm gösteriyordu
				if t - float(o[5]) < 0.036:
					o[2] = hv
					continue
				if dt > 0.0005:
					var ad: float = (bas - (o[0] as Vector3)).length() / (t - float(o[5])) * 4.0
					if ad > 2.0:
						sic[k[0]] = int(sic.get(k[0], 0)) + 1
						if (ad > 4.5 or (kal - (o[4] as Vector3)).length() / (t - float(o[5])) * 4.0 > 1.5) and int(sic[k[0]]) <= 400:
							print("ISSIC %s %s t=%.2f %.1f cm | once %s | simdi %s | kalca %.1f" % [v, k[0], t, ad, o[3], du, (kal - (o[4] as Vector3)).length() * 100.0])
					if ad > en[k[0]][0]:
						en[k[0]] = [ad, "yer=%.1f,%.1f,%.1f rig=%.1f isa=%.3f yuk=%.3f adimda=%s yaw=%.2f dt=%.3f" % [(bas.x - o[0].x) * 100, (bas.y - o[0].y) * 100, (bas.z - o[0].z) * 100,
								(rb - (o[1] as Vector3)).length() / (t - float(o[5])) * 4.0, g._isa.length(), g._adim_yuk_v.length(), hv, g._ga.yaw_hiz, dt]]
				top[k[0]] = maxf(float(top.get(k[0], 0.0)), g._adim_yuk_v.length())
			once[k[0]] = [bas, rb, hv, du, kal, t]
	for k in kl:
		print("ISOLC %-5s kare=%d %-7s %-16s en=%4.1f cm/kare adim=%d sicrama=%d yuk_en=%.3f | %s" % [v, n, k[0], _model(k[1]), en[k[0]][0], int(adim.get(k[0], 0)), int(sic.get(k[0], 0)), float(top.get(k[0], 0.0)), en[k[0]][1]])


func _avuc(p: Node3D, yan: String) -> Vector3:
	var g = p.get_node_or_null("GDeri")
	return p.to_local(g.avuc(yan)[1]) if g != null and g.giyili() else p.to_local(p.rig._em_bebek_el(p.rig.elbow_l if yan == "l" else p.rig.elbow_r))


func _el_olc(ne: String, sn: float) -> void:
	var t := 0.0
	var az := {}
	var cok := {}
	var iz := {}
	var son := -1.0
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()
		for k in kl:
			var l := _avuc(k[1], "l")
			var r := _avuc(k[1], "r")
			az[k[0]] = minf(float(az.get(k[0], 9.0)), l.distance_to(r))
			cok[k[0]] = maxf(float(cok.get(k[0], 0.0)), l.distance_to(r))
			if t - son > 0.2:
				var g = k[1].get_node_or_null("GDeri")
				var b := Vector3.ZERO
				if g:
					b = k[1].to_local((g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone("Head"))).origin)
				iz[k[0]] = str(iz.get(k[0], "")) + " %.2f,%.2f,%.2f" % [l.x - b.x, l.y - b.y, l.z - b.z]
		if t - son > 0.2:
			son = t
	for k in kl:
		print("ELOLC %s %s %-14s avuc arasi %.3f..%.3f m" % [ne, k[0], _model(k[1]), az[k[0]], cok[k[0]]], (" sol(rig) avuc-bas:" + iz[k[0]]) if ne == "hac" else "")


func _mesale_olc(ne: String, sn: float) -> void:
	var t := 0.0
	var en := {}
	var yuz := {}
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()
		for k in kl:
			for c: Node in k[1].rig.elbow_r.get_children():
				if c.has_meta("esya_tur"):
					var n := c as Node3D
					en[k[0]] = minf(float(en.get(k[0], 1.0)), n.global_basis.y.normalized().y)
					var g = k[1].get_node_or_null("GDeri")
					if g:
						var bas: Vector3 = (g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone("Head"))).origin + Vector3(0, 0.08, 0)
						yuz[k[0]] = minf(float(yuz.get(k[0], 9.0)), (n.global_transform * Vector3(0, 0.95, 0)).distance_to(bas))
	var s := "MESALE %-10s" % ne
	for k in kl:
		s += " %s dik=%.2f alev-bas=%.2f" % [_model(k[1]), float(en.get(k[0], -9.0)), float(yuz.get(k[0], -9.0))]
	print(s)


## Geriye yaslanma: kalçadan boyna eğim (derece, eksi = geri) ve başın kalçadan öne yeri (cm; en küçükler), her duruşta bütün modeller
const EGIM_DUR := ["", "goge_bak", "goge_siper", "goge_isaret", "sohbet_el", "sohbet_iki_el", "sohbet_dinle", "sohbet_gul", "arms_folded", "hands_behind", "hand_in_coat",
	"hold_paper", "nefesli", "kamera", "clap", "su_ic", "at_timar", "yuk_kaldir", "camasir", "carry", "push", "paint"]
const EGIM_TEP := ["laugh", "cheer", "surprise", "think", "facepalm", "shrug", "wave", "point", "arms_cross", "cup", "su", "phone", "bow", "whisper", "offer"]

func _egim(a: Dictionary) -> void:
	var bak := [["yesil", Scenery._H_YESIL, ""], ["kirmizi", Scenery._H_KIRMIZI, ""], ["azap", Scenery._H_AZAP, ""], ["isci", Scenery._H_ISCI, ""],
		["kadin", {"coat": Color("8a4a48"), "pants": Color("4a4038"), "female": true, "hat": "scarf"}, ""], ["biz", {"coat": Color("5a6a7a"), "pants": Color("3a3a4a"), "beard": true}, ""],
		["niko", {"coat": Color("5a6a7a")}, "SPK_NIKO"], ["hikmet", {"coat": Color("5a6a7a")}, "SPK_HIKMET"], ["nihat", {"coat": Color("5a6a7a")}, "SPK_NIHAT"], ["kadri", {"coat": Color("5a6a7a")}, "SPK_KADRI"]]
	for i in bak.size():
		_kisi(bak[i][0], (bak[i][1] as Dictionary).duplicate(), Vector3((i % 5 - 2) * 1.6, 0, 2.5 * (i / 5)), bak[i][2])
	await _bekle(3.0)
	var ds := "MODEL"
	for k in kl:
		ds += " %s=%s" % [k[0], _model(k[1])]
	print(ds)
	for d: String in EGIM_DUR:
		for k in kl:
			k[1].set_activity(d)
		await _bekle(1.4)
		await _egim_olc("dur:" + (d if d != "" else "bos"), 1.8)
	for k in kl:
		k[1].set_activity("")
	await _bekle(1.0)
	for k in kl:
		k[1].talking = true
	await _egim_olc("konusma", 5.0)
	for k in kl:
		k[1].talking = false
	await _bekle(1.0)
	for d: String in EGIM_TEP:
		for k in kl:
			k[1].rig.emote(d)
		await _egim_olc("tepki:" + d, 1.9)
		await _bekle(0.8)


func _egim_olc(ne: String, sn: float) -> void:
	var t := 0.0
	var ac := {}
	var bz := {}
	var yaz := {}
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()
		for k in kl:
			var g = k[1].get_node_or_null("GDeri")
			if g == null or not g.giyili() or g._ga == null:
				continue
			var sk: Skeleton3D = g.skel
			var y := func(n: String) -> Vector3: return k[1].to_local((sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))).origin)
			var kal: Vector3 = (y.call("L_Thigh") + y.call("R_Thigh")) * 0.5
			var boy: Vector3 = y.call("NeckTwist01")
			var e := rad_to_deg(atan2(boy.z - kal.z, boy.y - kal.y))
			var b: float = ((y.call("Head") as Vector3).z - kal.z) * 100.0
			if e < float(ac.get(k[0], 99.0)):
				ac[k[0]] = e
				yaz[k[0]] = rad_to_deg(k[1].rig.body.rotation.x)
			bz[k[0]] = minf(float(bz.get(k[0], 99.0)), b)
	var s := "EGIM %-18s" % ne
	for k in kl:
		if ac.has(k[0]):
			s += " %s %.0f(%.0f)/%.0f" % [k[0], ac[k[0]], yaz[k[0]], bz[k[0]]]
	print(s)


## Ağı ve dokuyu dosyaya yazar (arac/kadro/dok_ciz.py çizer): pişmiş oturanın kucağı (--kim=yeniceri,…), giyinmiş kişinin bileği (--spk=SPK_LUTFI)
func _dok(a: Dictionary) -> void:
	var yol := str(a.get("yol", "user://"))
	for ad: String in (str(a["kim"]).split(",") if a.has("kim") else PackedStringArray()):
		var s := Soldier.new(Color("6a4a3a"), "stand", "bork")
		s.set_meta("gderi_model", ad)
		var m: ArrayMesh = Crowd._bake(s, func(): Crowd._pose(s, str(a.get("poz", "sit_ground"))))
		var gad := str(m.get_meta("gderi", ""))
		_dok_yaz(yol + "/dok_" + ad, m, 0)
		if gad != "":
			((Crowd.mat_for(m) as BaseMaterial3D).albedo_texture as ImageTexture).get_image().save_png(yol + "/dok_" + ad + ".png")
		print("DOK ", ad, " giyen=", gad, " kose=", m.surface_get_array_len(0))
	for sp: String in (str(a["spk"] + ",SPK_ZAGANOS").split(",") if a.has("spk") else PackedStringArray()):
		var p := _kisi("spk", {"coat": Color("5a7a9a"), "pants": Color("3a3a4a"), "hat": "turban", "beard": true}, Vector3(kl.size() * 1.5, 0, 0), sp)
		await _bekle(3.0)
		var g = p.get_node_or_null("GDeri")
		for mi: MeshInstance3D in g.model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				print("DOK ", g.ad, " ", mi.name, " yuzey=", i, " kose=", mi.mesh.surface_get_arrays(i)[0].size(), " malz=", m.get_class())
				_dok_yaz(yol + "/dok_%s_%s_%d" % [g.ad, mi.name, i], mi.mesh, i)


func _dok_yaz(yol: String, m: Mesh, i: int) -> void:
	var arr := m.surface_get_arrays(i)
	var f := FileAccess.open(yol + ".bin", FileAccess.WRITE)
	f.store_32(arr[Mesh.ARRAY_VERTEX].size())
	f.store_32(arr[Mesh.ARRAY_INDEX].size())
	f.store_buffer((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
	f.store_buffer((arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
	var c := arr[Mesh.ARRAY_COLOR] as PackedColorArray if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	if c.is_empty():
		c.resize(arr[Mesh.ARRAY_VERTEX].size())
		c.fill(Color.WHITE)
	f.store_buffer(c.to_byte_array())
	f.store_buffer((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
	f.close()
