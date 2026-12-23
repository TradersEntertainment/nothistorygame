extends Node3D
## Kalkanlı her tür × gerçek hâl (Duelist'in kendi durum makinesi; Soldier/Person'ın kendi Rig'i): ölçü (olcer.gd) + kareler.
## godot --headless ... res://tests/_kalkan/kal_olc.tscn -- --autotest --gderi=1 turler=hizir,leon haller=bekle,siper [kareler=dizin]
## KAL2 tur model hal f on(cm2) on_d(cm) gom gom_d kg kg_d sg sg_d bosluk | SIC: hâl boyunca kare başına en çok sıçrama
const Olcer := preload("res://tests/_kalkan/olcer.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const TURLER := {
	"hizir": ["D", {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false}, "kilij"],
	"yeniceri": ["D", {"coat": Color("8a2b22"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true}, "kilij"],
	"sarikli": ["D", {"coat": Color("6a4a3a"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true}, "kilij"],
	"bizans": ["D", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true}, "spathion"],
	"leon": ["D", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "spk": "SPK_LEON"}, "spathion"],
	"ceneviz": ["D", {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm", "spk": "SPK_GENOESE"}, "spathion"],
	"s_muhafiz": ["S", "biz_muhafiz", "sword_shield"],
	"s_mizrakci": ["S", "biz_mizrakci", "spear_shield"],
	"s_ceneviz": ["S", "ceneviz_asker", "sword_shield"],
	"s_yeniceri": ["S", "asker_yeniceri", "sword_shield"],
	"p_biz": ["P", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm"}, "spear_shield", "biz_asker"],
	"e_biz": ["E", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm"}, false, "biz_asker"],
	"e_osm": ["E", {"coat": Color("8a3a2e"), "pants": Color("5a4630"), "hat": "azap", "mustache": true}, true, "osm_asker"],
	"p_osm": ["P", {"coat": Color("8a2b22"), "pants": Color("e8e0d0"), "hat": "turban"}, "shield", "osm_asker"],
}
const HAL_D := ["bekle", "siper", "yuru", "kos", "sal0", "sal1", "sal2", "sersem", "savus", "tekme", "darbe", "yer", "olum"]
const HAL_S := ["bekle", "yuru", "kos", "comel"]
const HAL_E := ["bekle", "kos", "kaldir", "indir", "comel"]
var _kam: Camera3D
var _dir := ""
var _hedef: Duelist
var _uzak := 0.0                   # LOD ölçüsü: kamera bu kadar geride (m)


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	_dir = _arg("kareler")
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
	_kam = Camera3D.new()
	_kam.fov = 30.0
	add_child(_kam)
	_kam.current = true
	_kam.position = Vector3(0, 1.5, 4)
	get_viewport().disable_3d = DisplayServer.get_name() != "headless"      # yalnız çekilen kare çizilir (yazılım GL yavaş)
	var turler := _arg("turler", "hizir").split(",", false)
	if turler[0] == "hepsi":
		turler = PackedStringArray(TURLER.keys())
	var haller := _arg("haller", "").split(",", false)
	for t in turler:
		var e := _kur(t)
		for f in 30:
			_kam_koy(e[1])
			await get_tree().process_frame
		if _arg("bilgi") != "":
			_bilgi(e)
		var hl: Array = (HAL_D if TURLER[t][0] == "D" else (HAL_E if TURLER[t][0] == "E" else HAL_S)) if haller.is_empty() else Array(haller)
		for h: String in hl:
			await _hal(t, e, h)
		(e[0] as Node3D).queue_free()
		if _hedef:
			_hedef.queue_free()
			_hedef = null
		await get_tree().process_frame
	print("KAL2 SON")
	get_tree().quit()


func _kur(t: String) -> Array:
	var d: Array = TURLER[t]
	if d[0] == "D":
		var look: Dictionary = (d[1] as Dictionary).duplicate()
		var spk := str(look.get("spk", ""))
		look.erase("spk")
		var u := Duelist.new(look, d[2], 0.4, true)
		if spk != "":
			u.body.set_meta("spk", spk)
		u.drill = true
		u.drill_guard = 2
		add_child(u)
		_hedef = Duelist.new({"coat": Color.GRAY}, "kilij", 0.4, false)
		_hedef.drill = true
		add_child(_hedef)
		_hedef.set_process(false)
		_hedef.position = Vector3(0, 0, 1.9)
		_hedef.visible = false
		_hedef.dir = 2
		_hedef.pinned = true
		u.target = _hedef
		u.hp = 1e6
		u.max_hp = 1e6
		return [u, u.body]
	var k: Node3D
	if d[0] == "S":
		k = Soldier.new(Color("6a4030"), "stand", "bork" if d[1] == "asker_yeniceri" else "helm")
		k.set_meta("gderi_tip", d[1])
		add_child(k)
		k.call("equip", d[2])
	elif d[0] == "E":
		k = Person.new(d[1])
		k.set_meta("gderi_tip", d[3])
		add_child(k)
		BattleExtras.arm_shield(k, Color("7a2a24"), d[2])
	else:
		k = Person.new(d[1])
		k.set_meta("gderi_tip", d[3])
		add_child(k)
		k.call("equip", d[2])
	return [k, k]


func _kam_koy(k: Node3D, v := Vector3(0.5, 1.4, 3.8)) -> void:
	var y: float = (k.get_parent() as Node3D).rotation.y if k.get_parent() is Duelist else k.rotation.y
	var b := Basis(Vector3.UP, y)
	if _uzak > 0.0:
		v = Vector3(0.1, 0.05, 1.0) * _uzak
	_kam.global_position = k.global_position * Vector3(1, 0, 1) + b * v
	_kam.look_at(k.global_position * Vector3(1, 0, 1) + Vector3(0, 1.08, 0) + b * Vector3(0, 0, 0.1))


func _hal(t: String, e: Array, h: String) -> void:
	var k: Node3D = e[1]
	var g = k.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("KAL2 tur=%s MODELSIZ" % t)
		return
	var olc_f: Array = [24, 40]
	var uz := 41
	var rig: Rig = k.get("rig")
	if e[0] is Duelist:
		var u := e[0] as Duelist
		u.state = Duelist.St.IDLE
		u._t = 0.0
		_hedef.state = Duelist.St.IDLE
		_hedef.global_position = u.global_position + u.global_basis.z * 1.9
		for f in 14:
			_kam_koy(k)
			await get_tree().process_frame
		match h:
			"siper":
				_hedef.state = Duelist.St.WINDUP
			"uzak":
				_uzak = 40.0
				uz = 60
				olc_f = [10, 30, 50]
			"dusur":
				u.drop_weapons()
				uz = 30
				olc_f = [4, 12, 28]
			"yuru", "kos":
				uz = 60
				olc_f = range(30, 60, 5)
			"sal0", "sal1", "sal2":
				u.drill_attack(int(h.substr(3)), 0.7)
				uz = 45
				olc_f = [5, 10, 15, 19, 21, 23, 26, 30, 36]
			"sersem":
				u.hp = 1e6
				u.kicked(u.global_position + u.global_basis.z)
				uz = 46
				olc_f = [2, 5, 9, 14, 20, 28, 36, 44]
			"savus":
				u.parried()
				uz = 34
				olc_f = [3, 8, 16, 26]
			"tekme":
				u.state = Duelist.St.KICK
				u._t = 0.0
				uz = 24
				olc_f = [4, 7, 10, 16]
			"darbe":
				u.state = Duelist.St.FLINCH
				u._t = 0.0
				uz = 14
				olc_f = [3, 6, 10]
			"yer":
				u.knock_down(-u.global_basis.z * 2.0)
				uz = 110
				olc_f = [6, 14, 40, 70, 80, 90, 100]
			"olum":
				u.kill()
				u.collapse()
				uz = 60
				olc_f = [6, 14, 30, 58]
	else:
		if h == "indir" and is_instance_valid(rig.arm_shield):
			BattleExtras.kalkan_kaldir(k)
			for f in 20:
				_kam_koy(k)
				await get_tree().process_frame
		match h:
			"comel":
				k.call("set_activity", "crouch") if k.has_method("set_activity") else rig.set("activity", "crouch")
			"yuru", "kos":
				uz = 60
				olc_f = range(30, 60, 5)
			"kaldir":
				BattleExtras.kalkan_kaldir(k)
				olc_f = [2, 5, 8, 11, 20, 40]
			"indir":
				BattleExtras.kalkan_indir(k)
				olc_f = [2, 5, 8, 11, 20, 40]
			"uzak":
				_uzak = 40.0
				uz = 60
				olc_f = [10, 30, 50]
			_:
				rig.activity = ""
		if h not in ["kaldir", "indir"]:
			for f in 14:
				_kam_koy(k)
				await get_tree().process_frame
	var son := {}
	var bur := [0.0, 0.0, 0.0]      # omuz, dirsek, bilek burulması (VISAUDIT_ADAY burulma'nın ölçüsü), en çok
	var sic := [0.0, 0.0, 0.0, 0.0]      # kalkan cm, derece, el cm, derece (kare başına en çok; kişi uzayında)
	var en := {}
	for f in uz:
		if h in ["yuru", "kos"]:
			var v := 1.5 if h == "yuru" else 3.6
			if e[0] is Duelist:
				_hedef.global_position = (e[0] as Node3D).global_position + (e[0] as Node3D).global_basis.z * (2.6 if h == "yuru" else 6.0)
			else:
				k.global_position.z += v / 30.0
				rig.speed = v
				rig.yuruyor = true
		_kam_koy(k)
		await get_tree().process_frame
		if h == "bekle" and f < 6:
			continue
		var n := Olcer.kalkan_dugumu(rig)
		if n != null and h == "dusur":
			n = null
		var ki := k.global_transform.affine_inverse()
		var gz: Dictionary
		for z: Dictionary in g._zincir:
			if z["tur"] == "kol" and z["yan"] == "l":
				gz = z
		var el: Transform3D = ki * (g.skel as Skeleton3D).global_transform * (g.skel as Skeleton3D).get_bone_global_pose(gz["kem"][2])
		var kt: Transform3D = ki * n.global_transform if n != null else Transform3D()
		if son.has("el"):
			if _arg("iz") != "":
				print("IZ %s f=%d el=%s d=%.1f  bilek_govde=%s klip=%s" % [h, f, (el.origin * 100.0).round(), el.origin.distance_to((son["el"] as Transform3D).origin) * 100.0,
					((rig.body.global_transform.affine_inverse() * k.global_transform * el.origin) * 100.0).round(), ("%s %.2f %s" % [(e[0] as Duelist).anim.clip, (e[0] as Duelist).anim.t, Duelist.St.keys()[(e[0] as Duelist).state]]) if e[0] is Duelist else ""],
					" omuz=%s egik=%.0f" % [((ki * (g.skel as Skeleton3D).global_transform * (g.skel as Skeleton3D).get_bone_global_pose(gz["kem"][0]).origin) * 100.0).round(), rad_to_deg(rig.body.global_basis.y.angle_to(k.global_basis.y))])
			sic[2] = maxf(sic[2], el.origin.distance_to((son["el"] as Transform3D).origin) * 100.0)
			sic[3] = maxf(sic[3], rad_to_deg(Quaternion(el.basis.orthonormalized()).angle_to(Quaternion((son["el"] as Transform3D).basis.orthonormalized()))))
			if n != null:
				sic[0] = maxf(sic[0], kt.origin.distance_to((son["kt"] as Transform3D).origin) * 100.0)
				sic[1] = maxf(sic[1], rad_to_deg(Quaternion(kt.basis.orthonormalized()).angle_to(Quaternion((son["kt"] as Transform3D).basis.orthonormalized()))))
		son = {"el": el, "kt": kt}
		if f in olc_f:
			var sk: Skeleton3D = g.skel
			var yb := sk.get_bone_name(gz["kem"][0]).substr(0, 2)
			var bl := [g._burulma(gz["kem"][0]), g._burulma(sk.find_bone(yb + "ForearmTwist01"), sk.find_bone(yb + "UpperarmTwist02")), g._burulma(gz["kem"][2], sk.find_bone(yb + "ForearmTwist02"))]
			for bi in 3:
				bur[bi] = maxf(bur[bi], absf(rad_to_deg(bl[bi])))
			if _dir == "" or _arg("olc") != "":
				var o := Olcer.olc(g, n)
				var kv := "-"
				if gz.has("kv_P") and gz.has("kv_b"):
					var q: Array = g.kavrama_olc(gz, gz.get("kv_gx", (g.skel as Skeleton3D).global_transform))
					kv = "%.1f/%.1f" % [float(q[0]) * 100.0, float(q[1]) * 100.0]
				print("KAL2 tur=%s model=%s hal=%s f=%d on=%.0f/%.1f gom=%.0f/%.1f kg=%.0f/%.1f sg=%.0f/%.1f bos=%.1f kv=%s uzat=%.2f sy=%d" % [t, g.ad, h, f, o["on"], o["on_d"], o["gom"], o["gom_d"],
					o["kg"], o["kg_d"], o["sg"], o["sg_d"], o["bosluk"], kv, float(gz.get("uzat", 1.0)), g._seyrek])
				for a in ["on", "on_d", "gom", "gom_d", "kg", "kg_d", "sg", "sg_d"]:
					en[a] = maxf(float(en.get(a, 0.0)), float(o[a]))
			if _dir != "":
				await _cek(k, "%s_%s_%02d" % [t, h, f])
	_uzak = 0.0
	if _arg("hiz") != "" and g.get("_kk") != null:
		var t0 := Time.get_ticks_usec()
		for i in 1000:
			g._kk.uygula()
		print("KAL2HIZ %s %.4f ms/cagri" % [g.ad, (Time.get_ticks_usec() - t0) / 1e6])
	if _arg("hiz") != "" and g._kk != null:      # bütün son yazım (bebek pozundan ekrana): aynı süreçte yeni/eski dönüşümlü, net maliyet
		var KK = load("res://scripts/npc/kol_kalkan.gd")
		var su := [0.0, 0.0]
		for tur_ in 6:
			for y in 2:
				KK.ACIK = y == 0
				if y == 1:
					g._kk = null
					g.rig.kalkan_modelde = false
				g._son_imza = INF
				g._son()
				var t1 := Time.get_ticks_usec()
				for i in 60:
					g._son_imza = INF
					g._son()
				su[y] += Time.get_ticks_usec() - t1
		KK.ACIK = true
		print("KAL2SON %s %s yeni=%.4f eski=%.4f net=%.4f ms/cagri" % [g.ad, h, su[0] / 360.0e3, su[1] / 360.0e3, (su[0] - su[1]) / 360.0e3])
	print("KAL2OZ tur=%s model=%s hal=%s %s SIC kalkan=%.1fcm/%.1f el=%.1fcm/%.1f BUR=%.0f/%.0f/%.0f" % [t, g.ad, h, " ".join(en.keys().map(func(a): return "%s=%.1f" % [a, en[a]])), sic[0], sic[1], sic[2], sic[3], bur[0], bur[1], bur[2]])


func _cek(k: Node3D, ad: String) -> void:
	var i := 0
	var im := Image.create(0, 0, false, Image.FORMAT_RGB8) if false else null
	var bak: Array = []
	for s in _arg("bakis", "on,yan,arka").split(",", false):
		bak.append({"on": Vector3(0.5, 1.4, 3.8), "yan": Vector3(-3.7, 1.35, 0.7), "arka": Vector3(-1.6, 1.7, -3.2), "sag": Vector3(3.7, 1.35, 0.7), "ust": Vector3(-0.8, 3.6, 1.7),
			"yakin": Vector3(-0.9, 1.75, -0.55), "yakin2": Vector3(0.55, 1.9, -0.1), "onsol": Vector3(-2.0, 1.4, 3.2)}[s])
	get_tree().paused = true
	get_viewport().disable_3d = false
	for v: Vector3 in bak:
		_kam_koy(k, v)
		if v.length() < 2.2:
			var hd := k.get("rig") as Rig
			var n := Olcer.kalkan_dugumu(hd)
			if n:
				_kam.look_at(n.global_position)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var r := get_viewport().get_texture().get_image()
		r.convert(Image.FORMAT_RGB8)
		if im == null:
			im = Image.create(r.get_width() * bak.size(), r.get_height(), false, Image.FORMAT_RGB8)
		im.blit_rect(r, Rect2i(0, 0, r.get_width(), r.get_height()), Vector2i(i * r.get_width(), 0))
		i += 1
	get_tree().paused = false
	get_viewport().disable_3d = true
	im.save_jpg("%s/%s.jpg" % [_dir, ad], 0.9)


func _bilgi(e: Array) -> void:
	var k: Node3D = e[1]
	var g = k.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return
	var rig: Rig = k.get("rig")
	var ki := k.global_transform.affine_inverse()
	var gx: Transform3D = g.skel.global_transform
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol" and z["yan"] == "l":
			var sk: Skeleton3D = g.skel
			print("BILGI %s kem=%s olc=%.3f a=%.3f b=%.3f S=%s bebek omuz=%s dirsek=%s el=%s" % [g.ad, sk.get_bone_name(z["kem"][0]), gx.basis.get_scale().x,
				float(z["a"]) * gx.basis.get_scale().x, float(z["b"]) * gx.basis.get_scale().x, ki * gx * (z["s"] as Vector3),
				ki * rig.arm_l.global_position, ki * rig.elbow_l.global_position, ki * (rig.elbow_l.global_transform * Vector3(0, -0.27, 0))])
