extends Node3D
## G37 deney sahnesi: düz (ya da eğimli) zeminde kadro modelleri boşta / yürür / konuşur. Ölçü DURUS satırları.
## godot --headless --fixed-fps 60 --path . res://tests/_g37/durus.tscn -- modeller=nihat2,H:hikmet kip=dur|yuru|konus sure=20 [egim=8] [hiz=1.2] [iz=nihat2]
## DURUS <model> <durum> diz(az/çok: iki dizden az ve çok bükük olan, ortanca ve %90), gövde öne eğikliği (kalça → omuz), omuz ve
## baş ayak bileğine göre öne (cm), leğen inişi (cm), diz titremesi (°/kare %99), kalça adımı (cm/kare %99)
const GD := preload("res://scripts/npc/g_deri.gd")
var _k: Array = []
var _arg := {"modeller": "nihat2,fatih,buro_riza,H:hikmet,saniye,hamal,asker_yeniceri", "kip": "dur", "sure": "20", "egim": "0", "hiz": "1.2", "iz": "", "dur_sn": "2.5"}
var _t := 0.0


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	var eg := deg_to_rad(float(_arg["egim"]))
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
	sh.code = "shader_type spatial; varying vec3 w; void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 g = abs(fract(w.xz*4.0)-0.5); float c = step(0.47, max(g.x,g.y)); float d = mod(floor(w.x*2.0)+floor(w.z*2.0),2.0); ALBEDO = mix(mix(vec3(0.55,0.5,0.42),vec3(0.47,0.43,0.36),d), vec3(0.2), c); ROUGHNESS=1.0; }"
	mat.shader = sh
	mi.material_override = mat
	zemin.add_child(mi)
	zemin.rotation.x = eg
	zemin.position = Vector3(0, -0.5 / cos(eg), 0)
	add_child(zemin)
	var g := DirectionalLight3D.new()
	g.rotation = Vector3(-0.9, 0.6, 0)
	g.shadow_enabled = true
	add_child(g)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.75)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var c := Camera3D.new()
	add_child(c)
	var ms: PackedStringArray = str(_arg["modeller"]).split(",")
	c.position = Vector3(0, 1.6, 7.0)
	c.current = true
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
		var x := (i - (ms.size() - 1) * 0.5) * 1.5
		s.position = Vector3(x, _y(x, 0.0), 0)
		s.rotation.y = 0.0
		_k.append({"ad": m, "k": s, "x": x, "o": {}, "yon": 1.0, "d": randf() * 0.5, "son": {}})
		i += 1


func _y(_x: float, z: float) -> float:
	return -z * tan(deg_to_rad(float(_arg["egim"])))


func _process(dt: float) -> void:
	_t += dt
	var kip := str(_arg["kip"])
	for e: Dictionary in _k:
		var s: Node3D = e["k"]
		if kip == "yuru" and _t > 2.0:
			# 4 m ileri, dur, dön, geri: kalkış, sürekli yürüyüş, duruş
			e["d"] = float(e["d"]) - dt
			if float(e["d"]) <= 0.0:
				var h := float(_arg["hiz"])
				var hd: float = -2.0 if e["yon"] < 0.0 else 2.0
				var yaw := 0.0 if e["yon"] > 0.0 else PI
				s.rotation.y = lerp_angle(s.rotation.y, yaw, clampf(dt * 8.0, 0.0, 1.0))
				# person.gd gibi: dönerken hemen yürür (180° dönüş en kötü hâl; ilk kalkış dönüşsüz)
				s.position.z = move_toward(s.position.z, hd, h * dt)
				s.position.y = _y(0.0, s.position.z)
				if absf(s.position.z - hd) < 0.001:
					e["yon"] = -float(e["yon"])
					e["d"] = float(_arg["dur_sn"])
		elif kip == "konus" and s.get("talking") != null:
			s.set("talking", fmod(_t, 9.0) > 4.0)
		_olc(e, dt)
	if _t > float(_arg["sure"]):
		_yaz()
		get_tree().quit()


func _olc(e: Dictionary, dt: float) -> void:
	var g = (e["k"] as Node).get_node_or_null("GDeri")
	if g == null or not g.giyili() or _t < (1.8 if str(_arg["iz"]) != "" else 3.0):
		return
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var P := {}
	for n in ["L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot", "L_Upperarm", "R_Upperarm", "Head"]:
		P[n] = gx * sk.get_bone_global_pose(g._b[n]).origin
	var bb: Basis = g.rig.body.global_basis.orthonormalized()
	var dl := rad_to_deg((P["L_Calf"] - P["L_Thigh"]).angle_to(P["L_Foot"] - P["L_Calf"]))
	var dr := rad_to_deg((P["R_Calf"] - P["R_Thigh"]).angle_to(P["R_Foot"] - P["R_Calf"]))
	var hp: Vector3 = (P["L_Thigh"] + P["R_Thigh"]) * 0.5
	var om: Vector3 = (P["L_Upperarm"] + P["R_Upperarm"]) * 0.5
	var an: Vector3 = (P["L_Foot"] + P["R_Foot"]) * 0.5
	var t := om - hp
	var kd := "is"
	if float(g._wa) >= 1.0:
		kd = "yuru" if g._anim in ["walk", "run"] else ("konus" if (e["k"] as Node).get("talking") == true else "dur:" + str(g._anim))
	var son: Dictionary = e["son"]
	var dtt := 0.0
	var ktt := 0.0
	if son.has("dl"):
		dtt = maxf(absf(dl - float(son["dl"])), absf(dr - float(son["dr"])))
		ktt = ((hp - (e["k"] as Node3D).global_position) - (son["hp"] as Vector3)).length() * 100.0
	e["son"] = {"dl": dl, "dr": dr, "hp": hp - (e["k"] as Node3D).global_position}
	var ga = g._ga
	var a: Array = (e["o"] as Dictionary).get(kd, [])
	a.append([minf(dl, dr), maxf(dl, dr), rad_to_deg(atan2(t.dot(bb.z), t.y)), (om - an).dot(bb.z) * 100.0, (P["Head"] - an).dot(bb.z) * 100.0,
		(hp - an).dot(bb.z) * 100.0, (ga.pel if ga != null else 0.0) * 100.0, dtt, ktt])
	e["o"][kd] = a
	if str(_arg["iz"]) != "" and str(_arg["iz"]) == str(e["ad"]):
		var ek := ""
		if ga != null:
			var kp: Vector3 = (e["k"] as Node3D).global_position
			for y in ["R", "L"]:      # s = 0 (bebeğin solu) modelin R_ kemikleri
				var si := 0 if y == "R" else 1
				var f: Vector3 = P[y + "_Foot"] - hp
				ek += " %s%s diz%5.1f on%6.1f yan%6.1f by%5.1f ta%5.1f su%5.2f aci%4.0f|" % [y, "*" if ga.bas[si] else ("~" if float(ga.adim[si]) >= 0.0 else " "), dr if y == "R" else dl, f.dot(bb.z) * 100.0, f.dot(bb.x) * 100.0,
					((P[y + "_Foot"] as Vector3).y - kp.y) * 100.0, ga.taban_alt(si) * 100.0 if ga.has_method("taban_alt") else 0.0, float(ga.sal_u[si]), rad_to_deg(float(ga.topuk_f[si])) if ga.get("topuk_f") != null else 0.0]
		print("IZ t=%.3f %s %s v=%.2f k%s pel%5.1f hy%5.1f u%.2f%s" % [_t, kd, g._anim, g._v34, str(ga.kip), ga.pel * 100.0, (hp.y - (e["k"] as Node3D).global_position.y) * 100.0, g.ap.current_animation_position / maxf(g.ap.current_animation_length, 0.01), ek])


func _yaz() -> void:
	for e: Dictionary in _k:
		for kd: String in e["o"]:
			var a: Array = e["o"][kd]
			if a.size() < 10:
				continue
			var s := "DURUS %-15s %-19s n=%-5d" % [e["ad"], kd, a.size()]
			var ad := ["dizAz", "dizCok", "govde", "omuz-ayak", "bas-ayak", "kalca-ayak", "pel", "dizTit", "kalcaAdim"]
			for i in ad.size():
				var c: Array = []
				for r: Array in a:
					c.append(r[i])
				c.sort()
				if i >= 7:
					s += " %s99=%.2f" % [ad[i], c[int(c.size() * 0.99)]]
				else:
					s += " %s=%.1f(%.1f)" % [ad[i], c[c.size() / 2], c[int(c.size() * 0.9)]]
			print(s)
