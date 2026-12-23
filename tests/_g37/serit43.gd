extends Node3D
## G37 yan şerit sahnesi: her kişi kendi şeridinde (z boyunca) yürür/koşar/durur/döner/oturur; kişi başına iki kamera:
##   tam  : yandan tam boy, ayak: yandan diz altı. İkisi de DÜNYAYA SABİT (yürüyüşte çekimin ortasına kurulur): basan taban karede
##   yerinde kalmıyorsa kayıyordur. Kareler <kare>/<kip>_<model>/{tam,ayak}_<kk>.jpg; montaj tools/hareket37/serit43.py
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- kare=<dizin> \
##   modeller=nihat2,H:hikmet kip=yuru|kos|kalkis|durus|don|otur|kalk|dur|konus [hiz=1.3] [fps=15] [n=12] [aci=90] [egim=0]
## Ayrıca her karede tabanın yere göre kayması ölçülür (KAY43): basan (yerden 1,2 cm'den alçak) taban noktasının dünyadaki hızı
var _arg := {"modeller": "nihat2", "kip": "yuru", "hiz": "1.3", "fps": "15", "n": "12", "kare": "", "aci": "90", "egim": "0", "bas": "", "boy": "640x480"}
var _k: Array = []
var _t := 0.0
var _f := 0
var _al := 0
var _adim := 4
var _t0 := 3.6        # çekimin başı
var _olay := 2.0      # hareketin başı
var _w := 640
var _h := 480
var _bitti := false


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	var b := str(_arg["boy"]).split("x")
	_w = int(b[0])
	_h = int(b[1])
	_adim = maxi(1, roundi(60.0 / float(_arg["fps"])))
	get_window().size = Vector2i(320, 180)
	get_viewport().disable_3d = true      # yalnız alt kameralar çizilir
	_dunya()
	var ms: PackedStringArray = str(_arg["modeller"]).split(",")
	var i := 0
	for m in ms:
		var s: Node3D
		if m.begins_with("H:"):
			s = Hikmet.new()
		else:
			s = Person.new({"coat": Color("6a5a4a")})
			s.set_meta("gderi_model", m)
			s.set_meta("no_chat", true)
		s.name = m.replace(":", "_")
		add_child(s)
		var x := (i - (ms.size() - 1) * 0.5) * 3.0
		s.position = Vector3(x, 0, 0)
		s.rotation.y = deg_to_rad(float(_arg.get("bak", 0.0)))      # eğimli zeminde bakış yönü
		if str(_arg["kip"]) == "devriye":
			s.rotation.y = PI * 0.5
		if str(_arg.get("silah", "")) != "" and s.has_method("equip"):
			s.call("equip", str(_arg["silah"]), Color("5a6a7a"))
		if _arg.has("tut") and s.has_method("hold_item"):      # iki elle kâğıt okur (10a Nihat)
			s.call("hold_item", preload("res://scripts/level/handover.gd").form_model(), true, false)
		_k.append({"ad": m.replace("H:", ""), "k": s, "x": x, "sub": [], "i": i, "son": {}, "kay": []})
		i += 1
	var kip := str(_arg["kip"])
	match kip:
		"yuru", "kos":
			_t0 = _olay + 1.2
		"kalkis", "don", "otur", "devriye":
			_t0 = _olay - 0.02
		"kalk":
			_t0 = _olay + 3.0 - 0.02
		"kose":
			_t0 = _olay + 1.1
		"durus", "duregil":
			_t0 = _olay + 1.6 - 0.27
		_:
			_t0 = 3.0
	if str(_arg["bas"]) != "":
		_t0 = float(_arg["bas"])


func _dunya() -> void:
	var zemin := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(200, 1, 200)
	kb.shape = bx
	zemin.add_child(kb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	# Kaldırım taşı: 25 cm'lik taşlar, derz ve benek (basan ayağın yeri taşa göre okunur)
	sh.code = """shader_type spatial; varying vec3 w;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 p = w.xz * 4.0; p.x += 0.5 * mod(floor(p.y), 2.0); vec2 c = floor(p); vec2 f = abs(fract(p) - 0.5);
 float d = smoothstep(0.445, 0.485, max(f.x, f.y)); float t = h(c);
 vec3 a = mix(vec3(0.42,0.38,0.32), vec3(0.55,0.51,0.45), t) * (0.8 + 0.4 * n(w.xz * 60.0));
 ALBEDO = mix(a, vec3(0.16,0.14,0.12), d); ROUGHNESS = 1.0; }"""
	mat.shader = sh
	mi.material_override = mat
	mi.layers = 1
	zemin.add_child(mi)
	var eg := deg_to_rad(float(_arg["egim"]))
	zemin.rotation.x = eg
	zemin.position = Vector3(0, -0.5 / cos(eg), 0)
	add_child(zemin)
	# Gündüz ordugâhının göğü ve ışığı (scripts/level/camp_day.gd); güneş kameranın arkasından yandan
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-46, 55, 0)
	g.light_color = Color("ffe9c7")
	g.light_energy = 1.25
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 30.0
	add_child(g)
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a7fc4")
	sm.sky_horizon_color = Color("c4dceb")
	sm.ground_horizon_color = Color("cfc4aa")
	sm.ground_bottom_color = Color("7a6a50")
	sm.sky_energy_multiplier = 0.95
	var e := Environment.new()
	e.sky = Sky.new()
	e.sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.88
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var c := Camera3D.new()
	add_child(c)
	c.current = true
	c.position = Vector3(0, 1.6, 5.0)


func _y(z: float) -> float:
	return -z * tan(deg_to_rad(float(_arg["egim"])))


func _kamera_kur() -> void:
	if str(_arg["kare"]) == "":
		return
	var h := float(_arg["hiz"])
	var sure := (int(_arg["n"]) - 1) * _adim / 60.0
	var kip := str(_arg["kip"])
	for e: Dictionary in _k:
		var s: Node3D = e["k"]
		var bit := 2 + int(e["i"])
		var yol := 0.0
		if kip in ["yuru", "kos"]:
			yol = h * sure
		elif kip == "kalkis":
			yol = h * (sure - 0.02)
		elif kip in ["durus", "duregil"]:
			yol = h * 0.27
		elif kip == "devriye":
			yol = float(_arg.get("mes", 0.8))
		elif kip == "kose":
			yol = h * 0.5
		var orta := s.position + Vector3(0, 0, yol * 0.5 - (0.1 if kip in ["yuru", "kos"] else 0.0))
		if kip in ["durus", "duregil"]:
			orta = s.position + Vector3(0, 0, yol * 0.6)
		orta.y = _y(orta.z)
		for ad: String in (["tam", "ayak", "on34"] if str(_arg.get("on34", "")) != "" else ["tam", "ayak"]):
			var sv := SubViewport.new()
			# Koşu/yürüyüş yolu uzunsa diz altı kadrajı yatık: ayak yine büyük görünür
			var ew := yol + 1.0
			sv.size = Vector2i(_w, _h) if ad != "ayak" or ew * _h / _w <= 0.75 else Vector2i(int(_w * 1.6), int(_w * 1.6 * 0.72 / ew))
			sv.msaa_3d = Viewport.MSAA_4X
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
			sv.world_3d = get_world_3d()
			var kam := Camera3D.new()
			sv.add_child(kam)
			add_child(sv)
			kam.cull_mask = 1 | (1 << bit)
			kam.current = true
			var en := yol + (1.35 if ad != "ayak" else 1.0)
			var bo := en * float(sv.size.y) / float(sv.size.x)
			if ad != "ayak":
				bo = maxf(bo, 2.05)
			else:
				bo = maxf(bo, 0.72)
			kam.fov = 22.0
			var u := bo * 0.5 / tan(deg_to_rad(11.0))
			kam.position = orta + Vector3(u, bo * 0.5 - (0.08 if ad == "tam" else 0.10) * bo + (0.35 if ad == "ayak" else 0.0), 0)
			if ad == "on34":
				kam.position = orta + Vector3(u * 0.5, 1.7, u * 0.95)
			kam.look_at(orta + Vector3(0, bo * 0.5 - (0.10 if ad != "on34" else 0.16) * bo, 0), Vector3.UP)
			(e["sub"] as Array).append([ad, sv, kam])


## emo=koy: Hikmet'in tepsi koyuşu gibi (diz + kalça, chapter3.tepsi_koy3'ün pozu); yoksa Rig'in jesti (bow, lean)
func _egil(e: Dictionary, s: Node3D) -> void:
	if e.has("eg"):
		return
	e["eg"] = true
	var emo := str(_arg.get("emo", "koy"))
	if emo == "ver":      # sahne betiğinin eğdirmesi (Rig.egil): eg=açı (eksi: geriye), g=giriş c=çıkış süresi
		(s.get("rig") as Rig).egil(float(_arg.get("eg", 0.18)), float(_arg.get("g", 0.6)), float(_arg.get("c", 0.6)))
		return
	if emo != "koy":
		s.call("emote", emo)
		return
	var rg: Rig = s.get("rig")
	rg.lock += 1
	var h := rg.leg_l.position.y
	var L := -rg.knee_l.position.y * 2.0
	var eg := float(_arg.get("eg", 0.36))
	var iy := float(_arg.get("iy", 0.08))
	var a := acos(clampf(1.0 - iy / maxf(L, 0.1), -1.0, 1.0))
	var once: Array = rg.dik_poz(rg.body)
	for gir: bool in [true, false]:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var k := 1.0 if gir else 0.0
		tw.tween_property(rg.body, "position", (once[0] as Vector3) + Vector3(0, h * (1.0 - cos(eg)) - iy, -h * sin(eg) * 1.35) * k, 0.6)
		tw.tween_property(rg.body, "rotation:x", eg * k, 0.6)
		for l: Node3D in [rg.leg_l, rg.leg_r]:
			tw.tween_property(l, "rotation:x", -(a + eg) * k, 0.6)
		for l: Node3D in [rg.knee_l, rg.knee_r]:
			tw.tween_property(l, "rotation:x", 2.0 * a * k, 0.6)
		await tw.finished
		if gir:
			await get_tree().create_timer(0.5).timeout
	rg.lock = maxi(0, rg.lock - 1)


func _katman(n: Node, bit: int) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 1 << bit
	for c in n.get_children(true):
		_katman(c, bit)


func _process(dt: float) -> void:
	_t += dt
	var kip := str(_arg["kip"])
	var h := float(_arg["hiz"])
	for e: Dictionary in _k:
		var s: Node3D = e["k"]
		_olc(e, dt)      # kök kıpırdamadan önce: poz ile kök aynı kareden
		if _t > _olay:
			match kip:
				"yuru", "kos", "kalkis":
					s.position.z += h * dt
				"durus":
					if _t <= _olay + 1.6:
						s.position.z += h * dt
				"yavasla":      # koşudan yürüyüşe iner, sonra durur (v1: yürüyüş hızı)
					if _t <= _olay + 1.2:
						s.position.z += h * dt
					elif _t <= _olay + 1.2 + float(_arg.get("ys", 0.6)):
						s.position.z += float(_arg.get("v1", 1.3)) * dt
				"donyuru":      # durduğu yerde döner, aynı karede yeni yöne yürür
					if not e.has("dn"):
						e["dn"] = true
						s.rotation.y += deg_to_rad(float(_arg["aci"]))
					s.position += s.basis.z * h * dt
				"devriye":      # nöbetçinin yer değiştirmesi (spear_loop): düz tween, yola dönüş, varınca eski yönüne dönüş
					var ds := float(_arg.get("dsure", 0.9))
					if _t <= _olay + ds:
						s.position.z += float(_arg.get("mes", 0.8)) / ds * dt
						s.rotation.y = lerp_angle(s.rotation.y, 0.0, clampf(dt * 8.0, 0.0, 1.0))
					else:
						s.rotation.y = lerp_angle(s.rotation.y, PI * 0.5, clampf(dt * 5.0, 0.0, 1.0))
				"itki":      # yanından geçen itti: kök mes kadar geriye (aci yönüne) kayar, sonda yavaşlar
					if not e.has("it"):
						e["it"] = s.position + Vector3.BACK.rotated(Vector3.UP, s.rotation.y + deg_to_rad(float(_arg["aci"]))) * float(_arg.get("mes", 0.28))
					var yer := s.position.move_toward(e["it"], minf(h, 0.05 + 7.0 * s.position.distance_to(e["it"])) * dt)
					if s.has_method("discount_move"):
						s.call("discount_move", yer - s.position)
					s.position = yer
					if _arg.has("itdon"):      # itilirken aynı anda başkasına döner (10a Nihat)
						s.rotation.y = lerp_angle(s.rotation.y, deg_to_rad(float(_arg["itdon"])), 1.0 - exp(-dt * 8.0))
				"kose":      # yürürken köşe: kök tek karede aci kadar döner, yeni yönde yürümeyi sürdürür
					if _t > _olay + 1.2 and not e.has("dn"):
						e["dn"] = true
						s.rotation.y += deg_to_rad(float(_arg["aci"]))
					s.position += s.basis.z * h * dt
				"don":
					# yumusak=8: sahne betiği gibi lerp_angle(dt * 8); yoksa tek karede
					if not e.has("dn"):
						e["dn"] = s.rotation.y + deg_to_rad(float(_arg["aci"]))
						if not _arg.has("yumusak"):
							s.rotation.y = e["dn"]
					elif _arg.has("yumusak"):
						s.rotation.y = lerp_angle(s.rotation.y, e["dn"], 1.0 - exp(-dt * float(_arg["yumusak"])))
				"otur", "kalk":
					var ot := str(_arg.get("is", "sit_ground")) if kip == "otur" or _t < _olay + 3.0 else ""
					if s.has_method("set_activity") and str(s.get("activity")) != ot:
						s.call("set_activity", ot)
				"konus":
					s.set("talking", true)
				"calis":      # ayakta iş (is=hammer alet=hammer): el hareketine bacağın yanıtı
					if not e.has("ci"):
						e["ci"] = true
						# 20'nin işçisi gibi: önünde kazık ya da kütük (WallFight.is_yeri), tokmak/balta onun üstüne iner
						var al := str(_arg.get("alet", "mallet"))
						s.call("give_tool", al, {"sap_aci": WallFight.TOKMAK_SAP if al == "mallet" else WallFight.BALTA_SAP, "sap_don": WallFight.SAP_DON})
						s.call("set_activity", str(_arg.get("is", "hammer")))
						var iy: Node3D = WallFight.is_yeri(al)
						add_child(iy)
						iy.transform = s.transform
						for c: Node3D in iy.get_children():
							c.position.y += _y((iy.transform * Vector3(c.position.x, 0, c.position.z)).z) - iy.position.y
						s.call("is_hedefi", s.global_transform * WallFight.is_ustu(iy))
				"egil":
					_egil(e, s)
				"duregil":      # yürürken durur, aynı karede öne eğilir (tepsi koyma, selam)
					if _t <= _olay + 1.6:
						s.position.z += h * dt
					else:
						_egil(e, s)
		s.position.y = _y(s.position.z)
	var z0 := 0.0
	for e: Dictionary in _k:
		z0 = (e["k"] as Node3D).position.z
	get_viewport().get_camera_3d().position = Vector3(0, 1.6, z0 + 5.0)
	if _bitti:
		return
	if _t >= _t0 and _al == 0 and _f == 0:
		_kamera_kur()
	if _t >= _t0:
		if _f % _adim == 0 and _al < int(_arg["n"]):
			var k := _al
			_al += 1
			if str(_arg["kare"]) != "":
				for e: Dictionary in _k:
					_katman(e["k"], 2 + int(e["i"]))
					for sb in e["sub"]:
						(sb[1] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				for e: Dictionary in _k:
					var d := "%s/%s_%s" % [_arg["kare"], kip, str(e["ad"])]
					DirAccess.make_dir_recursive_absolute(d)
					for sb in e["sub"]:
						(sb[1] as SubViewport).get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [d, sb[0], k], 0.93)
			if _arg.has("mesh") and k % 3 == 2:
				for e: Dictionary in _k:
					print("MESH43 %s t=%.2f%s" % [e["ad"], _t - _olay, _mesh_alt(e)])
			if k == int(_arg["n"]) - 1:
				_bitti = true
				_yaz()
				get_tree().quit()
		_f += 1


## mesh=1: çizilen derinin (CPU'da bükülür) zemine göre en alçak yeri, başat kemiğe göre (oturuş, bağdaş: et ve kumaş zemine giriyor mu)
func _mesh_alt(e: Dictionary) -> String:
	var g = (e["k"] as Node).get_node_or_null("GDeri")
	var sk: Skeleton3D = g.skel
	var alt := {}
	for mi: MeshInstance3D in g.model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var bm: Array[Transform3D] = []
		var ad: Array[String] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			bm.append(sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
			ad.append(sk.get_bone_name(bi))
		for si in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bs = ar[Mesh.ARRAY_BONES]
			var ws = ar[Mesh.ARRAY_WEIGHTS]
			var nb: int = bs.size() / vs.size()
			for i in vs.size():
				var p := Vector3.ZERO
				var ew := 0.0
				var eb := 0
				for j in nb:
					var w: float = ws[i * nb + j]
					if w > 0.0:
						p += (bm[bs[i * nb + j]] * vs[i]) * w
						if w > ew:
							ew = w
							eb = bs[i * nb + j]
				var y := p.y - _y(p.z)
				var r: Array = alt.get_or_add(ad[eb], [9.0, 0, 0])
				r[0] = minf(r[0], y)
				r[1] += 1
				if y < -0.01:
					r[2] += 1
	var ks := alt.keys()
	ks.sort_custom(func(x, y): return alt[x][0] < alt[y][0])
	var o := ""
	for k in ks.slice(0, 9):
		o += " %s=%.0f(%d/%d)" % [k, alt[k][0] * 100.0, alt[k][2], alt[k][1]]
	return o


## Basan taban noktalarının dünyadaki kayması (çekim penceresinden önce de): yerden < 1,2 cm nokta iki ardışık karede yerdeyse
## yatay hızı; kare başına en az kayan noktaya göre (yuvarlanan tabanda hep bir nokta yerindedir)
func _olc(e: Dictionary, dt: float) -> void:
	var g = (e["k"] as Node).get_node_or_null("GDeri")
	if g == null or not g.giyili() or _t < _olay - 0.3 or dt <= 0.0:
		return
	var ga = g._ga
	if ga == null:
		return
	# Basan bacağın dizi, başın ve gövdenin eğimi (çizilen pozdan)
	var sk: Skeleton3D = g.skel
	if _t > _olay + 0.8:
		for s in 2:
			var y := "R_" if s == 0 else "L_"      # s = 0: kişinin solu = modelin R_ kemikleri
			var a := sk.get_bone_global_pose(sk.find_bone(y + "Thigh")).origin
			var b := sk.get_bone_global_pose(sk.find_bone(y + "Calf")).origin
			var c := sk.get_bone_global_pose(sk.find_bone(y + "Foot")).origin
			# Salınan bacağın uyluğu öne en çok kaç derece (koşuda diz kalkışı)
			if not bool(ga.bas[s]):
				var uy := rad_to_deg(atan2((b - a).dot(g._dik_on), a.y - b.y))
				if uy > float((e.get("uy", [-99.0, 0.0]) as Array)[0]):
					e["uy"] = [uy, float(ga.sal_u[s])]
			if absf((c - a).dot(g._dik_on)) < 0.08 and bool(ga.bas[s]):
				(e.get_or_add("diz", []) as Array).append(rad_to_deg((b - a).angle_to(c - b)))
		var hi := sk.find_bone("Head")
		var f: Vector3 = Quaternion(sk.get_bone_global_pose(hi).basis.orthonormalized()) * Quaternion(sk.get_bone_global_rest(hi).basis.orthonormalized()).inverse() * g._dik_on
		(e.get_or_add("bas", []) as Array).append(rad_to_deg(asin(clampf(f.y, -1.0, 1.0))))
		var gv := sk.get_bone_global_pose(sk.find_bone("NeckTwist01")).origin - sk.get_bone_global_pose(sk.find_bone("Hip")).origin
		(e.get_or_add("gvd", []) as Array).append(rad_to_deg(atan2(gv.dot(g._dik_on), gv.y)))
	# Yerinde adımda (kip 1, bir ayak havada) kalçanın basan bileğin 3,5 cm önüne yatay uzaklığı: ağırlık ayağın üstünde mi
	if ga.kip == 1 and (float(ga.adim[0]) >= 0.0) != (float(ga.adim[1]) >= 0.0):
		var bs := 1 if float(ga.adim[0]) >= 0.0 else 0
		var tb: Array = ga.taban_dunya(bs)
		if not tb.is_empty():
			var ort: Vector3 = ((tb[0] as Vector3) + (tb[tb.size() - 1] as Vector3)) * 0.5
			var kl: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hip")).origin
			if str(_arg.get("iz2", "")) == str(e["ad"]):      # adım ve ağırlık izi (cm, dünya)
				var by: Vector3 = ga.hedef_w(bs) * 100.0
				print("AG43 t=%.3f basan=%d u=%.2f/%.2f kalca=(%.1f %.1f) bilek=(%.1f %.1f) taban=(%.1f %.1f) kay=(%.1f %.1f) don=%.2f yon=%.2f" % [_t, bs, ga.adim[0], ga.adim[1],
					kl.x * 100.0, kl.z * 100.0, by.x, by.z, ort.x * 100.0, ort.z * 100.0, g._adim_yuk_v.x * 100.0, g._adim_yuk_v.z * 100.0, g.don_kalan(), g.rig.body.global_rotation.y])
			var hb: Vector3 = ga.hedef_w(bs)
			var ko: Vector3 = Vector3(ort.x - hb.x, 0.0, ort.z - hb.z).normalized() * 0.035      # ağırlık bileğin 3,5 cm önünden iner
			(e.get_or_add("agr", []) as Array).append(Vector2(kl.x - hb.x - ko.x, kl.z - hb.z - ko.z).length() * 100.0)
			var bz: Vector3 = g.rig.body.global_basis.z
			e["geri"] = minf(float(e.get("geri", 99.0)), (kl - hb - ko).dot(Vector3(bz.x, 0.0, bz.z).normalized()) * 100.0)
	if str(_arg.get("don", "")) in [str(e["ad"]), "hepsi"]:
		# Dönüş: ayak ucunun ve dizin yönü gövdeye göre (derece, + dışa), bilek köke göre önde/yanda (cm)
		var gz: Vector3 = g.rig.body.global_basis.z
		var gy := atan2(gz.x, gz.z)
		var yz := "DON43 %s t=%.3f gy=%4.0f kok=%4.0f v=%.2f" % [e["ad"], _t, rad_to_deg(gy), rad_to_deg((e["k"] as Node3D).global_rotation.y), Vector2(ga.vel.x, ga.vel.z).length()]
		for s in 2:
			var y5 := "R_" if s == 0 else "L_"
			var a5: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y5 + "Thigh")).origin
			var b5: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y5 + "Calf")).origin
			var c5: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y5 + "Foot")).origin
			var dv := b5 - (a5 + (c5 - a5) * clampf((b5 - a5).dot(c5 - a5) / (c5 - a5).length_squared(), 0.0, 1.0))
			var tb5: Array = ga.taban_dunya(s)
			var fv: Vector3 = (tb5[tb5.size() - 1] as Vector3) - (tb5[0] as Vector3) if not tb5.is_empty() else gz
			var isr := -1.0 if s == 0 else 1.0
			var r5 := (c5 - g.govde_kok() as Vector3).rotated(Vector3.UP, -gy) * 100.0
			var k5 := sk.find_bone(y5 + "Thigh")
			var k6 := sk.find_bone(y5 + "Calf")
			var qt := Quaternion(sk.get_bone_global_pose(k5).basis.orthonormalized()) * Quaternion(sk.get_bone_global_rest(k5).basis.orthonormalized()).inverse()
			var qc := Quaternion(sk.get_bone_global_pose(k6).basis.orthonormalized()) * Quaternion(sk.get_bone_global_rest(k6).basis.orthonormalized()).inverse()
			var gr := qt.inverse() * qc      # görünen diz: dinlenmeye göre bükülme (+ öne kırılan diz) ve yan kırılma
			if gr.w < 0.0:
				gr = -gr
			var gv := gr.get_axis() * rad_to_deg(gr.get_angle()) if gr.get_angle() > 0.0001 else Vector3.ZERO
			yz += " | s%d gor=%3.0f/%3.0f" % [s, gv.dot(Vector3.UP.cross(g._dik_on)), gv.dot(g._dik_on)]
			yz += " ayak=%4.0f diz=%4.0f buk=%3.0f on=%4.0f yan=%4.0f yuk=%3.0f bas=%d u=%.2f" % [isr * rad_to_deg(wrapf(atan2(fv.x, fv.z) - gy, -PI, PI)), isr * rad_to_deg(wrapf(atan2(dv.x, dv.z) - gy, -PI, PI)),
				rad_to_deg((b5 - a5).angle_to(c5 - b5)), r5.z, r5.x, r5.y, int(ga.bas[s]), float(ga.adim[s]) if ga.kip == 1 else float(ga.sal_u[s])]
		print(yz)
	if str(_arg["kip"]) in ["calis", "dur"] and str(_arg.get("iz", "")) == str(e["ad"]):
		var kl3: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hip")).origin - (e["k"] as Node3D).global_position
		var el3: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("R_Hand")).origin - (e["k"] as Node3D).global_position
		var dz := []
		for y3: String in ["R_", "L_"]:
			var a3 := sk.get_bone_global_pose(sk.find_bone(y3 + "Thigh")).origin
			var b3 := sk.get_bone_global_pose(sk.find_bone(y3 + "Calf")).origin
			var c3 := sk.get_bone_global_pose(sk.find_bone(y3 + "Foot")).origin
			dz.append(snappedf(rad_to_deg((b3 - a3).angle_to(c3 - b3)), 0.1))
		var ta := []
		for y4: String in ["R_", "L_"]:
			ta.append((sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y4 + "Thigh")).origin * 100.0).snapped(Vector3.ONE * 0.1))
			ta.append((sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y4 + "Foot")).origin * 100.0).snapped(Vector3.ONE * 0.1))
		print("CAL43 t=%.3f kalca=%s el=%s diz=%s neden=%s kip=%d w2=%.2f egim=%.2f diz_h=%s pel=%.3f dpel=%s kemik=%s hedef=%s boy=%s" % [_t, str((kl3 * 100.0).snapped(Vector3.ONE * 0.1)), str((el3 * 100.0).snapped(Vector3.ONE * 0.1)), str(dz), g._bacak_neden, ga.kip, g._w2, g.rig.body.rotation.x, ga.diz_h, ga.pel, ga.dbg_pel, ta, [(ga.hedef_w(0) * 100.0).snapped(Vector3.ONE * 0.1), (ga.hedef_w(1) * 100.0).snapped(Vector3.ONE * 0.1)], ga.boy])
	# Parmak ucunda asılı kalma: yere değen TEK ayağın topuğu > 5 cm kalkık ve kalça bileği daha 8 cm geçmemiş (sn);
	# iki topuk birden kalkık: bir ayak yerde, ikisinin de topuğu > 5 cm ve öbürünün ucu < 5 cm (sn)
	var tp: Array = [ga.taban_dunya(0), ga.taban_dunya(1)]
	if _t > _olay and not (tp[0] as Array).is_empty() and not (tp[1] as Array).is_empty():
		var alc := [INF, INF]
		var topu := [0.0, 0.0]
		for s in 2:
			for v: Vector3 in tp[s]:
				alc[s] = minf(alc[s], v.y - _y(v.z))
			topu[s] = (tp[s][0] as Vector3).y - _y((tp[s][0] as Vector3).z)
		var kl2: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hip")).origin
		var vz: Vector3 = Vector3(ga.vel.x, 0.0, ga.vel.z)
		var ybas: Vector3 = (g.rig.body.global_basis.z as Vector3) if vz.length() < 0.15 else vz
		ybas = Vector3(ybas.x, 0.0, ybas.z).normalized()
		for s in 2:
			if alc[s] < 0.012 and alc[1 - s] > 0.012 and topu[s] > 0.05 and (kl2 - (ga.hedef_w(s) as Vector3)).dot(ybas) < 0.08:
				e["uc_sn"] = float(e.get("uc_sn", 0.0)) + dt
		if minf(alc[0], alc[1]) < 0.012 and maxf(alc[0], alc[1]) < 0.05 and minf(topu[0], topu[1]) > 0.05:
			e["ikitop"] = float(e.get("ikitop", 0.0)) + dt
	for s in 2:
		var p: Array = tp[s]
		if p.is_empty():
			continue
		var on: Array = (e["son"] as Dictionary).get(s, [])
		e["son"][s] = p
		if on.size() != p.size():
			continue
		var en := INF
		var alt := INF
		for i in p.size():
			var a: Vector3 = p[i]
			var b: Vector3 = on[i]
			var yy := _y(a.z)
			alt = minf(alt, a.y - yy)
			if a.y - yy < 0.012 and b.y - _y(b.z) < 0.012:
				en = minf(en, Vector2(a.x - b.x, a.z - b.z).length())
		(e["kay"] as Array).append([_t, s, en if en < INF else -1.0, alt])
		if str(_arg.get("iz", "")) == str(e["ad"]):
			var kk: Vector3 = (g as Node).get_parent().global_position
			var gk: Vector3 = g.govde_kok()
			var on2: Vector3 = p[p.size() - 1]
			print("IZ43 t=%.3f s=%d %s u=%.2f v=%.2f hz=%.2f fa=%.2f kay=%5.2f alt=%5.1f top=%6.1f/%5.1f uc=%6.1f/%5.1f bas=%d piv=%d sal=%.2f ek=%.2f kop=%5.1f pel=%5.1f gvd=%5.1f tf=%.2f eg=%.2f gec=%.1f blk=%.2f/%.2f kk=%.2f ik=%.1f va=%.2f sv=%.2f" % [_t, s, g._anim, g.ap.current_animation_position / maxf(g.ap.current_animation_length, 0.01), g._v34, g.ap.speed_scale, g._f_adim,
				(en if en < INF else -0.01) * 100.0, alt * 100.0, ((p[0] as Vector3).z - gk.z) * 100.0, (p[0] as Vector3).y * 100.0, (on2.z - gk.z) * 100.0, on2.y * 100.0, int(ga.bas[s]), int(ga.piv[s]), float(ga.sal_u[s]), float(ga.ek_u[s]),
				((ga.hedef[s] as Vector3).z - gk.z) * 100.0, ga.pel * 100.0, (gk.z - kk.z) * 100.0,
				float(ga._tf_son[s]), _egim_cizim(ga, s), ((ga._pt * ga._kc as Vector3) - (ga.hedef_w(s) as Vector3)).z * 100.0 if ga._kc != Vector3.INF else 0.0, g.ayak_konumu("l" if s == 0 else "r").z * 100.0, g.ayak_konumu("l" if s == 0 else "r").y * 100.0, kk.z * 100.0, float(ga.ik_hata[s]) * 100.0, ga._varis_pay(s), float(ga.sal_v[s])])


func _yaz() -> void:
	for e: Dictionary in _k:
		var top := 0.0
		var enk := 0.0
		var hiz := 0.0
		var gom := 0.0
		var ucan := 0
		var a: Array = e["kay"]
		var yer := {}
		for r: Array in a:
			if float(r[2]) >= 0.0:
				top += float(r[2])
				enk = maxf(enk, float(r[2]))
				hiz = maxf(hiz, float(r[2]) * 60.0)
			gom = minf(gom, float(r[3]))
			yer[r[0]] = minf(float(yer.get(r[0], INF)), float(r[3]))
		for t in yer:
			if float(yer[t]) > 0.02:
				ucan += 1
		# Destek payı: düzenli yürüyüşte (kalkıştan 1 sn sonra) iki taban birden yerde / tek / hiçbiri (yerden < 1,5 cm). İnsanda
		# çift destek 0,5 m/sn'de %35, 1,3'te %22, 2'de %12
		var dst := {}
		for r: Array in a:
			if float(r[0]) > _olay + 1.0:
				dst[r[0]] = int(dst.get(r[0], 0)) + (1 if float(r[3]) < 0.015 else 0)
		var ds := [0, 0, 0]
		for t in dst:
			ds[int(dst[t])] += 1
		var gd = (e["k"] as Node).get_node_or_null("GDeri")
		var dg := ""
		if gd != null and gd.giyili():
			var ol: float = gd._dunya_olcek()
			for ol2: String in ["diz", "bas", "gvd"]:
				var o3: Array = e.get(ol2, [])
				var tp := 0.0
				for x: float in o3:
					tp += x
				dg += " %s=%.0f" % [ol2, tp / maxf(o3.size(), 1.0)]
			if e.has("agr"):
				var ag: Array = e["agr"]
				ag.sort()
				dg += " agr=%.0f/%.0f geri=%.0f" % [ag[ag.size() / 2], ag[ag.size() - 1], e["geri"]]
			if e.has("uy"):
				dg += " uyluk=%.0f@%.2f" % [e["uy"][0], e["uy"][1]]
			dg += " uc=%.2f ikitop=%.2f" % [e.get("uc_sn", 0.0), e.get("ikitop", 0.0)]
			dg += " cift=%%%d hic=%%%d" % [100 * ds[2] / maxi(dst.size(), 1), 100 * ds[0] / maxi(dst.size(), 1)]
			dg += " vy=%.2f vk=%.2f klip=%s hz=%.2f fa=%.2f" % [gd._v_walk * ol, gd._v_run * ol, gd._anim, gd.ap.speed_scale, gd._f_adim]
			for an: String in ["walk", "run"]:
				if gd.ap.has_animation(an):
					dg += " %s=%.2fs" % [an, gd.ap.get_animation(an).length]
				for z: Dictionary in gd._zincir:
					if z["tur"] == "bacak":
						var mk: PackedByteArray = gd._hip_ort.get("@basma_%s_%d" % [an, z["kem"][2]], PackedByteArray())
						dg += "/" + str(Array(mk)).replace(", ", "").replace("[", "").replace("]", "")
		print("KAY43 %-18s %-7s toplam=%.1fcm enk=%.2fcm/kare gomuk=%.1fcm ikiayakhavada=%d kare=%d%s" % [e["ad"], _arg["kip"], top * 100.0, enk * 100.0, -gom * 100.0, ucan, yer.size(), dg])


## Tabanın çizimden önceki (hedef) eğimi: topuk → parmak eklemi (rad)
func _egim_cizim(ga, s: int) -> float:
	var vs: Array = ga._taban_v(s, ga.hedef_q[s])
	var d: Vector3 = (vs[0] as Vector3) - (vs[vs.size() / 2 + 1] as Vector3)
	return atan2(d.y, Vector2(d.x, d.z).length())
