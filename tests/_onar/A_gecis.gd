extends Node3D
## g_deri onarım sınaması (A ekibi). godot --headless --fixed-fps 60 --path . res://tests/_onar/A_gecis.tscn -- kip=canli|gecis|kolayri|dis|seyrek|uzakyuru|kalkan|tasi|pisir [model=nihat2] [hiz=1.2] [iz=1]
const GD := preload("res://scripts/npc/g_deri.gd")
var _arg := {"kip": "canli", "model": "nihat2", "hiz": "1.2", "iz": "", "uzak": "4", "tetik": "kilit", "esya": "sack"}
var _t := 0.0
var _s: Node3D
var _on := {}
var _dl := {}      # olay -> {ad: en büyük kare farkı}
var _d := {}
var _say := 0


func _ready() -> void:
	GameState.autotest = true
	process_priority = -1000      # kişilerden önce: iskelette son çizilen poz var (başsızda aktarım kare başında)
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	var z := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(200, 1, 200)
	kb.shape = bx
	z.add_child(kb)
	z.position.y = -0.5
	add_child(z)
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(float(_arg["uzak"]), 1.6, 0)
	c.rotation.y = PI * 0.5
	c.current = true
	_s = Person.new({"coat": Color("6a5a4a")})
	_s.set_meta("gderi_model", str(_arg["model"]))
	_s.set_meta("no_chat", true)
	add_child(_s)


func _kemik(g) -> Dictionary:
	# dünyada, kişinin köküne göre (cm)
	var sk: Skeleton3D = g.skel
	var o := {}
	for n in ["Hip", "Spine02", "Head", "L_Upperarm", "R_Upperarm", "L_Hand", "R_Hand"]:
		var t := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))
		o[n] = [Quaternion(t.basis.orthonormalized()), (t.origin - _s.global_position) * 100.0]
	return o


func _fark(g, olay: String) -> Dictionary:
	var k := _kemik(g)
	var r := {}
	if not _on.is_empty():
		var d: Dictionary = _dl.get(olay, {})
		for n: String in k:
			var a := rad_to_deg((k[n][0] as Quaternion).angle_to(_on[n][0]))
			var c := ((k[n][1] as Vector3) - (_on[n][1] as Vector3)).length()
			r[n] = [a, c]
			var e: Array = d.get(n, [0.0, 0.0])
			d[n] = [maxf(e[0], a), maxf(e[1], c)]
		_dl[olay] = d
	_on = k
	return r


func _satir(r: Dictionary) -> String:
	var s := ""
	for n: String in r:
		s += " %s %.1f°/%.1f" % [n.replace("Upperarm", "Ua"), r[n][0], r[n][1]]
	return s


func _process(dt: float) -> void:
	_t += dt
	var g = _s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return
	call("_" + str(_arg["kip"]), g, dt)


func _bitir() -> void:
	for o: String in _dl:
		print("ENCOK %-10s %s" % [o, _satir(_dl[o])])
	get_tree().quit()


## Duran kişi: nefes ve omuz inişi çalışıyor mu, dönüş sonunda sıçrıyor mu, ağırlık bacağının omzu iniyor mu
func _canli(g, _dt: float) -> void:
	var sk: Skeleton3D = g.skel
	var olay := "dur" if _t < 14.0 else ("don" if _t < 14.8 else ("donsonu" if _t < 17.0 else "sonra"))
	if _t < 2.0:
		return
	if _t > 14.0 and not _d.has("don"):
		_d["don"] = 1
		_s.rotation.y += deg_to_rad(90.0)
	var r := _fark(g, olay)
	var gx := sk.global_transform
	var bb: Basis = g.rig.body.global_basis.orthonormalized()
	var P := {}
	for n in ["L_Upperarm", "R_Upperarm", "L_Foot", "R_Foot", "Hip", "L_Thigh", "R_Thigh"]:
		P[n] = gx * sk.get_bone_global_pose(sk.find_bone(n)).origin
	# omuz farkı: gövdenin +x yanındaki omuz eksi öbürü (cm); ağırlık: hangi x'teki ayağa yakın
	var ox: float = ((P["L_Upperarm"] as Vector3) - P["R_Upperarm"]).dot(bb.x)
	var od: float = ((P["L_Upperarm"] as Vector3).y - (P["R_Upperarm"] as Vector3).y) * (1.0 if ox > 0.0 else -1.0) * 100.0
	var fo: Vector3 = ((P["L_Foot"] as Vector3) + P["R_Foot"]) * 0.5
	var kx: float = ((P["Hip"] as Vector3) - fo).dot(bb.x) * 100.0
	var tx: float = ((P["L_Thigh"] as Vector3) - P["R_Thigh"]).dot(bb.x)
	var ld: float = ((P["L_Thigh"] as Vector3).y - (P["R_Thigh"] as Vector3).y) * (1.0 if tx > 0.0 else -1.0) * 100.0
	(_d.get_or_add("ko", []) as Array).append([float(g._durus_u), od, kx, ld])
	if int(_t * 60.0) % 60 == 0 or (_t > 13.95 and _t < 14.1) or (_arg["iz"] != "" and olay == "donsonu" and int(_t * 60.0) % 6 == 0):
		print("CANLI t=%.2f an=%s w2=%.2f kip=%s can_w=%.2f u=%.2f omuz(+x)=%.2f legen(+x)=%.2f kalca_x=%.2f ofs=%.2f |%s" % [_t, g._anim, g._w2, str(g._ga.kip) if g._ga else "-", g._can_w, g._durus_u, od, ld, kx, g._don_ofs, _satir(r)])
	if _t > 19.0:
		var l: Array = _d["ko"]
		var o := [[0.0, 0.0, 0.0, 0], [0.0, 0.0, 0.0, 0]]
		for e: Array in l:
			if absf(e[0]) > 0.6:
				var q: Array = o[0 if e[0] > 0.0 else 1]
				for i in 3:
					q[i] += e[1 + i]
				q[3] += 1
		for i in 2:
			var n := maxf(float(o[i][3]), 1.0)
			print("YAN u%s n=%d omuz(+x)=%.2f cm kalca_x=%.2f cm legen(+x)=%.2f cm" % ["+" if i == 0 else "-", o[i][3], o[i][0] / n, o[i][1] / n, o[i][2] / n])
		_bitir()


## Yürürken/koşarken katman 1 -> 2 -> 1: gövde ve kollar tek karede sıçrıyor mu
func _gecis(g, dt: float) -> void:
	if _t < 1.0:
		return
	_s.position.z += float(_arg["hiz"]) * dt
	get_viewport().get_camera_3d().position.z = _s.position.z
	if _t > 4.0 and not _d.has("a"):
		_d["a"] = 1
		if _arg["tetik"] == "kilit":
			g.rig.lock += 1
		else:
			_s.set("talking", true)
	if _t > 6.0 and not _d.has("b"):
		_d["b"] = 1
		if _arg["tetik"] == "kilit":
			g.rig.lock -= 1
		else:
			_s.set("talking", false)
	var olay := "k1" if _t < 4.0 else ("k1-2" if _t < 5.0 else ("k2" if _t < 6.0 else ("k2-1" if _t < 8.0 else "k1son")))
	if _t < 2.5:
		return
	var once: float = _d.get("w2", 0.0)
	var r := _fark(g, olay)
	var hz: float = (r["Hip"][1]) if r.has("Hip") else 0.0
	if _arg["iz"] == "2" and _t > 4.0 and _t < 7.4:
		print("PEL t=%.3f %.2f cm wa=%.2f w2=%.2f model_y=%.4f pel=%.4f hip_y=%.4f ayak_y %.3f %.3f ayak_z %.3f %.3f bas=%s" % [_t, hz, g._wa, g._w2, g.model.position.y, float(g._ga.pel), (g.skel.global_transform * g.skel.get_bone_global_pose(g._hip_i)).origin.y,
				(g.skel.global_transform * g.skel.get_bone_global_pose(g._b["L_Foot"])).origin.y, (g.skel.global_transform * g.skel.get_bone_global_pose(g._b["R_Foot"])).origin.y,
				(g.skel.global_transform * g.skel.get_bone_global_pose(g._b["L_Foot"])).origin.z - _s.position.z, (g.skel.global_transform * g.skel.get_bone_global_pose(g._b["R_Foot"])).origin.z - _s.position.z, str(g._ga.bas)])
	if r.has("R_Hand") and maxf(r["R_Hand"][0], r["L_Hand"][0]) > 14.0:
		print("EL t=%.3f an=%s w2=%.2f w2k=%.2f slw=%.2f kosdur=%s |%s" % [_t, g._anim, g._w2, g._w2k, g._sl_w, str(g._kos_dur), _satir(r)])
	if hz > 0.9:
		print("KALCA t=%.3f olay=%s %.2f cm an=%s wa=%.2f kip=%s model_y=%.4f ek=%.4f pel=%.4f hip=%s" % [_t, olay, hz, g._anim, g._wa, str(g._ga.kip) if g._ga != null else "-", g.model.position.y, g._ayak_ek, float(g._ga.pel) if g._ga != null and "pel" in g._ga else 0.0, str(g.skel.get_bone_pose_position(g._hip_i))])
	if _arg["iz"] != "" and (absf(g._w2k - once) > 1e-5 or (_t > 3.95 and _t < 4.02)):
		print("GECIS t=%.3f an=%s w2=%.2f w2k=%.2f slw=%.2f |%s" % [_t, g._anim, g._w2, g._w2k, g._sl_w, _satir(r)])
	_d["w2"] = g._w2k
	if _t > 9.0:
		_bitir()


## Konuşarak yürüyüp duran (kol ayrı) kişide gövde katılımı (rig.gk) uygulanıyor mu
func _kolayri(g, dt: float) -> void:
	if _t > 1.0 and _t < 4.0:
		_s.position.z += float(_arg["hiz"]) * dt
	if _t > 2.0:
		_s.set("talking", _t < 12.0)
	get_viewport().get_camera_3d().position.z = _s.position.z
	var ka: bool = g._w2 <= 0.0 and g._w2k > 0.0
	var o: Dictionary = _d.get_or_add("ayri" if ka else "obur", {"n": 0, "rig": 0.0, "gk": 0.0, "q": 0.0})
	o["n"] += 1
	o["rig"] = maxf(o["rig"], (g.rig.gk as Vector3).length())
	o["gk"] = maxf(o["gk"], (g._gk as Vector3).length())
	var r := _fark(g, "ayri" if ka else "obur")
	var dq: float = (g._gk as Vector3).distance_to(_d.get("gk0", Vector3.ZERO))
	o["q"] = maxf(o["q"], dq)
	_d["gk0"] = g._gk
	if _arg["iz"] != "" and (int(_t * 60.0) % 20 == 0 or dq > 0.02):
		print("KOLAYRI t=%.2f w2=%.2f w2k=%.2f rig.gk=%s _gk=%s |%s" % [_t, g._w2, g._w2k, str((g.rig.gk as Vector3).snappedf(0.001)), str((g._gk as Vector3).snappedf(0.001)), _satir(r)])
	if _t > 14.0:
		for k in ["ayri", "obur"]:
			if _d.has(k):
				print("KOLAYRI %s n=%d en çok rig.gk=%.3f _gk=%.3f kare adımı=%.3f rad" % [k, _d[k]["n"], _d[k]["rig"], _d[k]["gk"], _d[k]["q"]])
		_bitir()


## Yürüyüş biter bitmez gövdenin yerini başkası yazar (chapter3 tepsi_koy3): yerinde adım, kalan öteleme
func _dis(g, dt: float) -> void:
	var b: Node3D = g.rig.body
	if _t > 1.0 and _t < 4.0:
		_s.position.z += float(_arg["hiz"]) * dt
	elif _t >= 4.0 and not _d.has("tw"):
		_d["tw"] = 1
		var p0 := b.position
		_d["p0"] = p0
		g.rig.lock += 1
		var tw := create_tween()
		tw.tween_property(b, "position:z", p0.z - 0.12, 0.8)
		tw.tween_interval(1.0)
		tw.tween_property(b, "position:z", p0.z, 0.7)
		tw.tween_callback(func():
			b.position.x = p0.x
			b.position.z = p0.z
			g.rig.lock -= 1)
	if _t > 9.5 and _t < 12.0:
		_s.position.z += float(_arg["hiz"]) * dt
	get_viewport().get_camera_3d().position.z = _s.position.z
	var r := _fark(g, "yuru" if _t < 4.0 else ("dis" if _t < 6.6 else ("birak" if _t < 9.5 else "yuru2")))
	if int(_t * 60.0) % 12 == 0 and _t > 3.7 or (_arg["iz"] != "" and _t > 6.4 and _t < 7.3):
		var gx: Transform3D = g.skel.global_transform
		var a: Vector3 = gx * g.skel.get_bone_global_pose(g._b["L_Foot"]).origin
		var c: Vector3 = gx * g.skel.get_bone_global_pose(g._b["R_Foot"]).origin
		print("DIS t=%.2f an=%s hiz=%.2f govde_z=%.3f yolda=%s dur_t=%.2f v34=%.2f ayak z %.3f %.3f y %.3f %.3f |%s" % [_t, g._anim, g.ap.speed_scale, b.position.z, str(g._yolda()), g._ey_dur_t, g._v34, a.z - _s.position.z, c.z - _s.position.z, a.y, c.y, _satir(r)])
	if _t > 13.0:
		_bitir()


## Uzakta (seyrek) yürüyen: basan ayağın dünyadaki kayması (cm; hesaplanan kareler arasında, alçaktaki ayak)
func _uzakyuru(g, dt: float) -> void:
	if _t > 1.0 and _t < 8.0:
		_s.position.z += float(_arg["hiz"]) * dt
	get_viewport().get_camera_3d().position.z = _s.position.z
	if _t < 2.5:
		return
	var gx: Transform3D = g.skel.global_transform
	var a: Vector3 = gx * g.skel.get_bone_global_pose(g._b["L_Foot"]).origin
	var c: Vector3 = gx * g.skel.get_bone_global_pose(g._b["R_Foot"]).origin
	if _t < 8.0 and _d.has("a"):
		var k := 0.0
		if g._ga != null and g._ga.kip == 2 and (g._ga.bas[0] or g._ga.bas[1]):
			var kl := (a - (_d["a"] as Vector3)) if a.y < c.y else (c - (_d["c"] as Vector3))
			kl.y = 0.0
			k = kl.length() * 100.0
		_d["n"] = int(_d.get("n", 0)) + 1
		_d["top"] = float(_d.get("top", 0.0)) + k
		(_d.get_or_add("l", []) as Array).append(k)
		_d["sy%d" % g._seyrek] = int(_d.get("sy%d" % g._seyrek, 0)) + 1
	_d["a"] = a
	_d["c"] = c
	if _t > 8.0 and _t < 9.5 and int(_t * 60.0) % 6 == 0 and _arg["iz"] != "":
		print("UZAK t=%.2f sy=%d an=%s v34=%.2f vel=%.2f ayak %.3f %.3f" % [_t, g._seyrek, g._anim, g._v34, (g._ga.vel as Vector3).length(), a.z - _s.position.z, c.z - _s.position.z])
	if _t > 10.0:
		var l: Array = _d.get("l", [0.0])
		l.sort()
		print("UZAKYURU uzak=%s hiz=%s n=%d kayma ort=%.2f ortanca=%.2f p90=%.2f en=%.2f cm/kare seyrek %s" % [_arg["uzak"], _arg["hiz"], l.size(), float(_d.get("top", 0.0)) / maxf(l.size(), 1), l[l.size() / 2], l[int(l.size() * 0.9)], l[-1], str([1, 2, 3, 6, 10].map(func(x): return _d.get("sy%d" % x, 0)))])
		get_tree().quit()


## Seyreltilen kişi yerinde dönerken öncülük her karede duruyor mu (uzak=30: seyrek 3)
func _seyrek(g, _dt: float) -> void:
	if _t > 4.0 and not _d.has("don"):
		_d["don"] = 1
		_s.rotation.y += deg_to_rad(90.0)
	if _t < 3.9:
		return
	var r := _fark(g, "don")
	var q: Quaternion = g.skel.get_bone_pose_rotation(g.skel.find_bone("Head"))
	if _t < 5.6:
		print("SEYREK t=%.3f sy=%d gun=%s ofs=%.3f on_a=%s yaz=%d bas=%.2f |%s" % [_t, g._seyrek, str(g._guncel), g._don_ofs, str((g._on_a as Vector2).snappedf(0.001)), (g._on_yaz as Array).size(), rad_to_deg(q.get_angle()), _satir({"Head": r["Head"]} if r.has("Head") else {})])
	if _t > 6.5:
		_bitir()


## Kalkan kaldırma yarıda kesilip yeniden başlarsa: ilk karede sıçrama ve kalkışın süresi (uzak=30: seyrek)
func _kalkan(g, _dt: float) -> void:
	const BE := preload("res://scripts/level/battle_extras.gd")
	if not _d.has("n"):
		_d["n"] = BE.arm_shield(_s, Color("8a2a2a"))
	var n: Node3D = _d["n"]
	for e: Array in [[2.0, "kaldir"], [2.2, "indir"], [4.0, "kaldir"]]:
		if _t >= e[0] and not _d.has("k%.1f" % e[0]):
			_d["k%.1f" % e[0]] = 1
			if e[1] == "kaldir":
				BE.kalkan_kaldir(_s)
			else:
				BE.kalkan_indir(_s)
			_d["son_kaldir"] = _t
			print("KALKAN t=%.3f %s metalar=%s" % [_t, e[1], str(n.get_meta_list())])
	var y := n.global_position - _s.global_position
	if _t > 3.9 and _t < 6.5 and _d.has("y"):
		var f := y.distance_to(_d["y"]) * 100.0
		_d["en"] = maxf(float(_d.get("en", 0.0)), f)
		if f > 0.05 and _t < 4.8:
			print("KALKAN t=%.3f sy=%d guncel=%s fark=%.1f cm yer=%s kt=%s" % [_t, g._seyrek, g._guncel, f, str(y.snappedf(0.001)), str(n.get_meta("kalkan_t", "-"))])
		if _d.has("k4.0") and not n.has_meta("kalkan_kalk") and not _d.has("bit"):
			_d["bit"] = 1
			print("KALKAN bitti: kalkış %.2f sn sürdü" % (_t - float(_d["son_kaldir"])))
	_d["y"] = y
	if _t > 7.0:
		print("KALKAN en büyük kare farkı %.1f cm" % float(_d.get("en", 0.0)))
		get_tree().quit()


## Yük taşırken konuşan: gövde jeste katılırken yük köke göre basamaklı oynuyor mu
func _tasi(g, _dt: float) -> void:
	if not _d.has("c"):
		_d["c"] = 1
		_s.carry(str(_arg["esya"]))
	if _t > 2.0:
		_s.set("talking", true)
	if _t < 4.0:
		return
	var yuk: Node3D = g._kuc_d.get("yuk") if not g._kuc_d.is_empty() else null
	if yuk == null:
		if _t > 5.0:
			print("TASI yük yok")
			get_tree().quit()
		return
	var y := (yuk.global_position.y - _s.global_position.y) * 100.0
	if _d.has("y"):
		var f := absf(y - float(_d["y"]))
		_d["en"] = maxf(float(_d.get("en", 0.0)), f)
		if f > 0.4:
			_d["bas"] = int(_d.get("bas", 0)) + 1
	_d["y"] = y
	_d["gk"] = maxf(float(_d.get("gk", 0.0)), (g._gk as Vector3).length())
	_d["mn"] = minf(float(_d.get("mn", 1e9)), y)
	_d["mx"] = maxf(float(_d.get("mx", -1e9)), y)
	if _t > 16.0:
		print("TASI %s basamak(>0,4 cm)=%d en büyük kare farkı=%.2f cm yükseklik %.1f..%.1f cm _gk=%.3f" % [_arg["esya"], int(_d.get("bas", 0)), float(_d["en"]), float(_d["mn"]), float(_d["mx"]), float(_d["gk"])])
		get_tree().quit()


## Kalabalık pişirme: poz_aktar'ın tek yazımında gövde katılımı hedefte mi
func _pisir(_g, _dt: float) -> void:
	var s := Soldier.new(Color("8a3a2e"), "stand", "azap")
	s.set_meta("gderi_model", str(_arg["model"]))
	s.visible = str(_arg["iz"]) != ""      # Crowd._bake: görünmez kurulur (iz=1: görünür kurulan)
	add_child(s)
	Crowd._pose(s, "hammer")
	var g2 = preload("res://scripts/npc/g_deri_pisir.gd").hazirla(s)
	print("PISIR rig.gk=%s _gk=%s" % [str((s.rig as Rig).gk), str(g2._gk if g2 != null else null)])
	get_tree().quit()
