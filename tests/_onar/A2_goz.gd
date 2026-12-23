extends Node3D
## g_deri onarımının ikinci gözü: birkaç model yan yana, aynı senaryo; olay başına kemiklerin en büyük kare farkı (ayak, diz, el/ön kol dahil).
## godot --headless --fixed-fps 60 --path . res://tests/_onar/A2_goz.tscn -- sen=gecis|konus|dur|sakla|sil|maliyet [hiz=1.2] [modeller=a,b] [uzak=5]
const KEM := ["Hip", "Waist", "Spine02", "Head", "L_Upperarm", "R_Upperarm", "L_Forearm", "R_Forearm", "L_Hand", "R_Hand", "L_Calf", "R_Calf", "L_Foot", "R_Foot"]
var _arg := {"sen": "gecis", "modeller": "nihat2,fatih,hikmet,asker_yeniceri", "hiz": "1.2", "uzak": "5", "iz": ""}
var _t := 0.0
var _ps: Array = []
var _on := {}
var _enc := {}
var _d := {}
var _cam: Camera3D


func _ready() -> void:
	GameState.autotest = true
	process_priority = -1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	var z := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 1, 400)
	kb.shape = bx
	z.add_child(kb)
	var gm := MeshInstance3D.new()      # ayak ışını yalnız görünen zemini kabul eder: ağsız zeminde ayak yedek düzleme basıyordu
	var bm := BoxMesh.new()
	bm.size = bx.size
	gm.mesh = bm
	z.add_child(gm)
	z.position.y = -0.5
	add_child(z)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.position = Vector3(float(_arg["uzak"]), 1.6, 0)
	_cam.rotation.y = PI * 0.5
	_cam.current = true
	var ls: PackedStringArray = str(_arg["modeller"]).split(",")
	for i in ls.size():
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", ls[i])
		s.set_meta("no_chat", true)
		s.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(s)
		s.position = Vector3(-1.6 * i, 0, 0)
		s.name = ls[i]
		_ps.append(s)


func _poz(g, s: Node3D) -> Dictionary:
	var sk: Skeleton3D = g.skel
	var o := {}
	for n in KEM:
		var t := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))
		o[n] = [Quaternion(t.basis.orthonormalized()), (t.origin - (Vector3.ZERO if n.ends_with("Foot") and str(_arg["dunya"] if _arg.has("dunya") else "") != "" else s.global_position)) * 100.0]
	# el, ön kola göre
	for y in ["L", "R"]:
		o[y + "_bilek"] = [((o[y + "_Forearm"][0] as Quaternion).inverse() * (o[y + "_Hand"][0] as Quaternion)).normalized(), Vector3.ZERO]
	return o


func _olc(olay: String, esik := 9.0, esik_cm := 6.0) -> void:
	for s: Node3D in _ps:
		if not is_instance_valid(s):
			continue
		var g = s.get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var k := _poz(g, s)
		if _on.has(s.name):
			var e: Dictionary = (_enc.get_or_add(str(s.name), {}) as Dictionary).get_or_add(olay, {})
			for n: String in k:
				var a := rad_to_deg((k[n][0] as Quaternion).angle_to(_on[s.name][n][0]))
				var c := ((k[n][1] as Vector3) - (_on[s.name][n][1] as Vector3)).length()
				var q: Array = e.get(n, [0.0, 0.0, 0.0, 0.0])
				if a > q[0]:
					q[0] = a
					q[2] = _t
				if c > q[1]:
					q[1] = c
					q[3] = _t
				e[n] = q
				if _arg["iz"] != "" and (a > esik or c > esik_cm or (n in ["Spine02", "Head"] and _arg["iz"] == "g" and a > 1.4)):
					print("IZ %s %s t=%.3f %s %.1f°/%.1f cm w2=%.2f w2k=%.2f wa=%.2f an=%s slw=%.2f gk=%.4f canw=%.2f rgk=%.3f slk=%s" % [s.name, olay, _t, n, a, c, g._w2, g._w2k, g._wa, g._anim, g._sl_w, (g._gk as Vector3).length(), g._can_w, (g.rig.gk as Vector3).length(), str(g._on_a)])
		_on[s.name] = k


func _yaz() -> void:
	for m: String in _enc:
		for o: String in _enc[m]:
			var st := ""
			for n: String in _enc[m][o]:
				var q: Array = _enc[m][o][n]
				st += " %s %.1f/%.1f" % [n.replace("Upperarm", "Ua").replace("Forearm", "Fa"), q[0], q[1]]
			print("EN %-14s %-8s%s" % [m, o, st])
	get_tree().quit()


func _bir(ad: String, t: float) -> bool:
	if _t >= t and not _d.has(ad):
		_d[ad] = _t
		return true
	return false


func _yuru(dt: float, hiz: float) -> void:
	for s in _ps:
		if is_instance_valid(s):
			s.position.z += hiz * dt
			_cam.position.z = s.position.z


func _process(dt: float) -> void:
	_t += dt
	if _t < 1.0:
		return
	call("_" + str(_arg["sen"]), dt)


## yürü/koş; 4-6 kilit (katman 2), sonra geri
func _gecis(dt: float) -> void:
	_yuru(dt, float(_arg["hiz"]))
	if _bir("a", 4.0):
		for s in _ps:
			s.rig.lock += 1
	if _bir("b", 6.0):
		for s in _ps:
			s.rig.lock -= 1
	if _t < 2.5:
		return
	_olc("k1" if _t < 4.0 else ("k1-2" if _t < 5.0 else ("k2" if _t < 6.0 else ("k2-1" if _t < 8.0 else "k1son"))))
	if _t > 9.0:
		_yaz()


## duran kişi: konuş, sus, kilit, bırak, yürü, dur
func _dur(dt: float) -> void:
	if _arg.has("bas") and _t < float(_arg["bas"]):      # konuşma ve kilit bölümünü atla
		_t = float(_arg["bas"])
		for a in ["k", "s", "l", "lb"]:
			_d[a] = 1
	if _bir("k", 4.0):
		for s in _ps:
			s.set("talking", true)
	if _bir("s", 9.0):
		for s in _ps:
			s.set("talking", false)
	if _bir("l", 13.0):
		for s in _ps:
			s.rig.lock += 1
	if _bir("lb", 15.0):
		for s in _ps:
			s.rig.lock -= 1
	if _arg.has("klip") and _bir("klip", 15.6):
		for s in _ps:      # iki sürüm aynı boşta klibinin aynı anından kalksın
			var g = s.get_node("GDeri")
			g.ap.play(_arg["klip"], 0.0)
			g.ap.seek(float(_arg.get("an", "1.0")), true)
			g._anim = _arg["klip"]
			g._bos_t = 60.0
	if _t > 18.0 and _t < 21.0:
		_yuru(dt, float(_arg["hiz"]))
	if _t < 3.0:
		return
	_olc("dur" if _t < 4.0 else ("konus" if _t < 9.0 else ("sus" if _t < 13.0 else ("kilit" if _t < 15.0 else ("birak" if _t < 18.0 else ("yuru" if _t < 21.0 else "durus"))))))
	if _t > 24.0:
		_yaz()


## yürürken konuş, dur, konuşma bitsin (kol ayrı ve gövde katılımının sönmesi)
func _konus(dt: float) -> void:
	if _t < 4.0:
		_yuru(dt, float(_arg["hiz"]))
	if _bir("k", 2.0):
		for s in _ps:
			s.set("talking", true)
	if _bir("s", 9.0):
		for s in _ps:
			s.set("talking", false)
	if _t > 9.3 and _t < 12.0:
		_yuru(dt, float(_arg["hiz"]))
	if _t < 2.5:
		return
	if _arg["iz"] == "gk" and _t > 8.9 and _t < 11.0:
		var g = _ps[0].get_node("GDeri")
		print("GK t=%.3f w2=%.2f w2k=%.2f gk=%.4f rig.gk=%.4f" % [_t, g._w2, g._w2k, (g._gk as Vector3).length(), (g.rig.gk as Vector3).length()])
	_olc("yurukon" if _t < 4.0 else ("dur" if _t < 9.0 else ("sus" if _t < 9.3 else ("yuru" if _t < 12.0 else "son"))))
	if _t > 13.0:
		_yaz()


## yürürken gizlen/görün, duraklat/sürdür; dönüşte ve kilit geçişinde
func _sakla(dt: float) -> void:
	_yuru(dt, float(_arg["hiz"]) if not get_tree().paused else 0.0)
	if _bir("don", 3.0):
		for s in _ps:
			s.rotation.y += 1.2
	if _bir("giz", 3.1):
		for s in _ps:
			s.visible = false
	if _bir("gor", 4.0):
		for s in _ps:
			s.visible = true
	if _bir("kil", 6.0):
		for s in _ps:
			s.rig.lock += 1
	if _bir("dur1", 6.08):
		get_tree().paused = true
	if _bir("dur0", 7.5):
		get_tree().paused = false
	if _bir("kil0", 9.0):
		for s in _ps:
			s.rig.lock -= 1
	if _bir("dur2", 9.1):
		get_tree().paused = true
	if _bir("dur3", 10.0):
		get_tree().paused = false
	if _t < 2.5:
		return
	_olc("once" if _t < 3.0 else ("don" if _t < 3.1 else ("gizli" if _t < 4.02 else ("gorun" if _t < 6.0 else ("k1-2" if _t < 6.1 else ("durak" if _t < 7.49 else ("devam" if _t < 9.0 else ("k2-1" if _t < 9.1 else ("durak2" if _t < 9.99 else "devam2")))))))))
	if _t > 12.0:
		_yaz()


## maliyet: duran N kişi, GDeri._tum süresi
func _maliyet(_dt: float) -> void:
	const GD := preload("res://scripts/npc/g_deri.gd")
	if _t < 4.0:
		return
	(_d.get_or_add("us", []) as Array).append(GD.son_us)
	if _t > 14.0:
		var l: Array = _d["us"]
		l.sort()
		print("MALIYET kisi=%d kare=%d _tum p10=%d ortanca=%d us p90=%d us" % [_ps.size(), l.size(), l[l.size() / 10], l[l.size() / 2], l[int(l.size() * 0.9)]])
		get_tree().quit()


## dönüş ve geçiş ortasında silinen kişi; yeni kişi
func _sil(_dt: float) -> void:
	if _bir("don", 3.0):
		for s in _ps:
			s.rotation.y += 1.2
			s.rig.lock += 1
	if _bir("sil", 3.1):
		_ps[0].queue_free()
	if _bir("sil2", 3.3):
		remove_child(_ps[1])
	if _bir("ek", 3.6):
		add_child(_ps[1])
	if _bir("sil3", 4.2):
		for s in _ps:
			if is_instance_valid(s):
				s.free()
		_ps = []
	if _t > 5.0:
		print("SIL bitti")
		get_tree().quit()


## duran kişide iş/poz (is=hand_in_coat; boş: iş yok) varken yürü, dur, işi kaldır, yeniden koy; poz=işin adı
func _isli(dt: float) -> void:
	if _bir("is", 1.2):
		for s in _ps:
			s.set_activity(str(_arg.get("is", "hand_in_coat")))
	if (_t > 4.0 and _t < 6.5) or (_t > 11.0 and _t < 13.0):
		_yuru(dt, float(_arg["hiz"]))
	if _bir("kalk", 9.0):
		for s in _ps:
			s.set_activity("")
	if _bir("koy", 12.0):      # yürürken iş verilir
		for s in _ps:
			s.set_activity(str(_arg.get("is", "hand_in_coat")))
	if _t < 3.0:
		return
	_olc("dur" if _t < 4.0 else ("basla" if _t < 4.6 else ("yuru" if _t < 6.5 else ("durus" if _t < 9.0 else ("kaldir" if _t < 11.0 else ("bosyuru" if _t < 12.0 else ("koy" if _t < 13.0 else "son")))))))
	if _t > 15.0:
		_yaz()


## düz koşu: klibin döngü eki (Hip sıçraması)
func _kos(dt: float) -> void:
	_yuru(dt, float(_arg["hiz"]))
	if _t < 4.0:
		return
	_olc("kos")
	if _t > 12.0:
		_yaz()
