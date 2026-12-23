extends Node3D
## G37 deney sahnesi: düz (ya da eğimli) zeminde kadro modelleri boşta / yürür / konuşur. Ölçü DURUS satırları.
## godot --headless --fixed-fps 60 --path . res://tests/_g37/durus.tscn -- modeller=nihat2,H:hikmet kip=dur|yuru|konus sure=20 [egim=8] [hiz=1.2] [iz=nihat2]
## DURUS <model> <durum> diz(az/çok: iki dizden az ve çok bükük olan, ortanca ve %90), gövde öne eğikliği (kalça → omuz), omuz ve
## baş ayak bileğine göre öne (cm), leğen inişi (cm), diz titremesi (°/kare %99), kalça adımı (cm/kare %99)
const GD := preload("res://scripts/npc/g_deri.gd")
var _k: Array = []
var _arg := {"modeller": "nihat2,fatih,buro_riza,H:hikmet,saniye,hamal,asker_yeniceri", "kip": "dur", "sure": "20", "egim": "0", "hiz": "1.2", "iz": "", "dur_sn": "2.5"}
var _t := 0.0
var _kare_t := 0.0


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
	if str(_arg.get("yan", "")) == "1":
		c.position = Vector3(3.0, 0.95, 0.3)
		c.fov = 50.0
		c.rotation.y = PI * 0.5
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
		elif kip == "tekme" and _t > 2.0 and not e.has("tk") and s.has_method("kick"):
			e["tk"] = true
			s.call("kick", s.position + Vector3(0, 0.6, 0.8))
		elif kip == "durgec" and _t > 2.0:
			_durgec(e, s, dt)
		elif kip == "otur" and _t > 2.0 and s.has_method("set_activity"):
			# 5 sn'de bir oturur, 3 sn sonra kalkar
			var ot := "sit_ground" if fmod(_t, 6.0) < 3.0 else ""
			if str(s.get("activity")) != ot:
				s.call("set_activity", ot)
		elif kip == "ruku" and _t > 2.0:
			# 31o'nun safı: oturur (2-4,5 sn), kalkar, 1,2 sn sonra rükûya eğilir, 1,6 sn kalır, doğrulur
			var rt := "sit_ground" if _t < 4.5 else ""
			if str(s.get("activity")) != rt:
				s.call("set_activity", rt)
			if _t > 5.7 and not e.has("rk"):
				e["rk"] = 1
				s.get("rig").lock += 1
				var tw := s.create_tween()
				tw.tween_property(s.get("rig"), "bel_egim", 1.35, 0.95).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(s.get("rig"), "bel_cok", float(_arg.get("cok", "0")), 0.95)
				tw.tween_interval(1.6)
				tw.tween_property(s.get("rig"), "bel_egim", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(s.get("rig"), "bel_cok", 0.0, 0.8)
		elif kip == "don" and _t > 2.0:
			# 2,5 sn'de bir olduğu yerde döner: face_toward gibi (kök tek karede), sıra +90, -120, +60, +150
			var dn := int((_t - 2.0) / 2.5)
			if dn != int(e.get("dn", -1)):
				e["dn"] = dn
				s.rotation.y += deg_to_rad([90.0, -120.0, 60.0, 150.0, -90.0, -150.0][dn % 6])
		elif kip == "konus" and s.get("talking") != null:
			s.set("talking", fmod(_t, 9.0) > 4.0)
		_olc(e, dt)
	if str(_arg.get("yan", "")) == "1" and _k.size() == 1:
		var kam := get_viewport().get_camera_3d()      # yandan kamera kişiyi izler (ızgara 25 cm: basan ayak karede yerinde mi)
		kam.position.z = (_k[0]["k"] as Node3D).position.z
	if _arg.has("kare") and _t > float(_arg.get("kare_t", "0")):
		# kare=<klasör> kare_t=<ilk an> kare_ar=<aralık sn>: yandan (yan=1) ya da önden kare dizisi (yalnız çizimli koşuda)
		_kare_t -= dt
		if _kare_t <= 0.0:
			_kare_t = float(_arg.get("kare_ar", "0.2"))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/k_%05d.jpg" % [_arg["kare"], int(_t * 1000.0)], 0.88)
	if _t > float(_arg["sure"]):
		_yaz()
		get_tree().quit()


## kip=durgec: düz tween gibi (tek karede tam hız, tek karede durma) değişen uzaklıklarda yürüyüş; her duruşta ölçü:
## kök durduktan sonra yerleşme süresi, ayakların ortası kalçanın 10 cm'den çok önünde geçen süre ("geriye yaslı hamle"),
## öndeki ayağın en çok geri çekilişi (cm), adım sayısı
func _durgec(e: Dictionary, s: Node3D, dt: float) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili() or g._ga == null:
		return
	if not e.has("dg"):
		e["dg"] = {"kalan": 1.0 + randf() * 1.2, "bek": 0.0, "yon": 1.0, "liste": []}
	var d: Dictionary = e["dg"]
	var h := float(_arg["hiz"])
	if float(d["kalan"]) > 0.0:
		var ad := minf(h * dt, float(d["kalan"]))
		d["kalan"] = float(d["kalan"]) - ad
		s.rotation.y = 0.0 if float(d["yon"]) > 0.0 else PI
		s.position.z += ad * float(d["yon"])
		if float(d["kalan"]) <= 0.0:
			d["bek"] = 2.0
			d["o"] = {"t": 0.0, "yer": 0.0, "geri": 0.0, "on": -INF, "cek": 0.0, "ad": 0, "once": [false, false]}
		return
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var f := s.global_basis.z.normalized()
	var hp := (gx * sk.get_bone_global_pose(g._b["L_Thigh"]).origin + gx * sk.get_bone_global_pose(g._b["R_Thigh"]).origin) * 0.5
	var a: Array = [gx * sk.get_bone_global_pose(g._b["R_Foot"]).origin, gx * sk.get_bone_global_pose(g._b["L_Foot"]).origin]
	var o: Dictionary = d["o"]
	o["t"] = float(o["t"]) + dt
	var on := [(a[0] - hp).dot(f), (a[1] - hp).dot(f)]
	if (on[0] + on[1]) * 0.5 > 0.10:
		o["geri"] = float(o["geri"]) + dt
	var od := maxf(a[0].dot(f), a[1].dot(f))
	o["on"] = maxf(float(o["on"]), od)
	o["cek"] = maxf(float(o["cek"]), float(o["on"]) - od)
	for i in 2:
		var hv: bool = not bool(g._ga.bas[i])
		if hv:
			o["yer"] = o["t"]
		if hv and not bool(o["once"][i]):
			o["ad"] = int(o["ad"]) + 1
		o["once"][i] = hv
	d["bek"] = float(d["bek"]) - dt
	if float(d["bek"]) <= 0.0:
		(d["liste"] as Array).append([o["yer"], o["geri"], float(o["cek"]) * 100.0, o["ad"]])
		d["yon"] = -float(d["yon"])
		d["kalan"] = 1.0 + randf() * 1.2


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
	if str(_arg["kip"]) == "don":
		# dizlerin ve bileklerin gövdenin yanında birbirinden ayrılığı (cm; eksi: çapraz)
		var da: float = (P["L_Calf"] - P["R_Calf"]).dot(bb.x) * 100.0
		var ba: float = (P["L_Foot"] - P["R_Foot"]).dot(bb.x) * 100.0
		var dz: Array = e.get("dz", [])
		dz.append([_t, da, ba, maxf(dl, dr)])
		e["dz"] = dz
	if str(_arg["kip"]) == "yuru" and kd == "yuru":
		# sürekli yürüyüşte omuz ve leğenin dikey eksende dönüşü (gövdeye göre, derece) ve kalçanın iniş çıkışı (cm)
		var oy: Vector3 = P["R_Upperarm"] - P["L_Upperarm"]
		var ky: Vector3 = P["R_Thigh"] - P["L_Thigh"]
		var sl: Array = e.get("sl", [])
		sl.append([rad_to_deg(atan2(oy.dot(bb.z), absf(oy.dot(bb.x)))), rad_to_deg(atan2(ky.dot(bb.z), absf(ky.dot(bb.x)))),
			(hp.y - (e["k"] as Node3D).global_position.y) * 100.0])
		e["sl"] = sl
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
	if str(_arg["kip"]) == "olcu":
		# iki ayağın bilek kemiği dinlenmede ve yürüyüş klibinde ne kadar yüksekte (cm; model ölçeğiyle)
		for e: Dictionary in _k:
			var g = (e["k"] as Node).get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			var o: float = float(g.olcek) * 100.0
			var r := []
			for b in ["R_Foot", "L_Foot"]:
				var i: int = g._b[b]
				var gr: Transform3D = g._grest[i]
				var si := 0 if b == "R_Foot" else 1
				var dip := 0.0
				if g._ga != null:
					dip = -g._ga._taban_dip(si, Quaternion(g.skel.global_transform.basis.orthonormalized()) * Quaternion(gr.basis.orthonormalized())) * 100.0
				r.append_array([gr.origin.y * o, dip, float(g._hip_ort.get("@ayak_walk_%d" % i, -1.0)) * o, float(g._hip_ort.get("@ayak_run_%d" % i, -1.0)) * o])
			print("OLCU %-18s R bilek %5.1f taban %5.1f walk %5.1f run %5.1f | L bilek %5.1f taban %5.1f walk %5.1f run %5.1f | taban farkı %5.1f" % ([e["ad"]] + r + [r[1] - r[5]]))
	if str(_arg["kip"]) == "durgec":
		var tum := []
		for e: Dictionary in _k:
			if e.has("dg"):
				var l: Array = e["dg"]["liste"]
				tum.append_array(l)
				print("DURGEC %-16s n=%d %s" % [e["ad"], l.size(), _dg(l)])
		print("DURGEC %-16s n=%d %s" % ["TUM", tum.size(), _dg(tum)])
	for e: Dictionary in _k:
		if e.has("sl"):
			var u := "SALINIM %-15s" % e["ad"]
			var or_ := [0.0, 0.0, 0.0]
			var n: int = (e["sl"] as Array).size()
			for i in 3:
				var c: Array = []
				for r: Array in e["sl"]:
					c.append(r[i])
					or_[i] += float(r[i]) / n
				c.sort()
				u += " %s=%.1f..%.1f" % [["omuz", "legen", "kalca_y"][i], c[int(n * 0.05)], c[int(n * 0.95)]]
			# omuz ile leğenin ilişkisi (-1: tam ters)
			var xy := 0.0
			var xx := 0.0
			var yy := 0.0
			for r: Array in e["sl"]:
				xy += (float(r[0]) - or_[0]) * (float(r[1]) - or_[1])
				xx += pow(float(r[0]) - or_[0], 2.0)
				yy += pow(float(r[1]) - or_[1], 2.0)
			print(u + " iliski=%.2f" % (xy / maxf(sqrt(xx * yy), 0.001)))
		if e.has("dz"):
			var u := "DON %-15s" % e["ad"]
			for dn in 6:
				var a := [INF, INF, 0.0]
				for r: Array in e["dz"]:
					if int((float(r[0]) - 2.0) / 2.5) == dn and float(r[0]) > 2.0:
						a = [minf(a[0], r[1]), minf(a[1], r[2]), maxf(a[2], r[3])]
				u += " | diz%5.1f bilek%5.1f enbuk%4.0f" % a
			print(u)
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


func _dg(l: Array) -> String:
	var ad := ["yerlesme sn", "geride sn", "geri cekme cm", "adim"]
	var r := ""
	for i in 4:
		var v := []
		for x in l:
			v.append(float(x[i]))
		v.sort()
		if not v.is_empty():
			r += "%s ort %.2f en cok %.2f | " % [ad[i], v[v.size() / 2], v[-1]]
	return r
