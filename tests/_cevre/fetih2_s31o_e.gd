extends RefCounted
# 31o kısa film: moloz söken yeniçeri, direk bağı ve düğüm, şerefedeki müezzin, seccade, saflar, Sultan ile imam, namaz
var o
var ch
var pl

func denge():
	var b = ch.balance
	if b.visible and absf(b.value) > 0.12:
		if b.value > 0.0:
			Input.action_press("move_left", 0.9)
			Input.action_release("move_right")
		else:
			Input.action_press("move_right", 0.9)
			Input.action_release("move_left")
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")

func birak():
	for a in ["move_left", "move_right", "move_forward", "interact"]:
		Input.action_release(a)

func e(ad := "interact") -> void:      # gerçek tuş gibi: karenin başında işlenir
	var ev := InputEventAction.new()
	ev.action = ad
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 4:
		await o.get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = ad
	ev.pressed = false
	Input.parse_input_event(ev)
	await o.get_tree().process_frame

func k(oo, c, p):
	o = oo
	ch = c
	pl = p
	o.gec = true
	o.gec_sn = 0.3
	o.ek = func(): return "bag=%d hasir=%d/%d saf=%d" % [ch.lashes, ch.mats_done, ch.MATS, ch._rows.size()]
	GameState.chapter_outcomes[39] = "39O.1"
	ch = await load("res://tests/_cevre/fetih2_nef.gd").gec(o, "nef")
	pl = ch.player
	GameState.chapter_outcomes[39] = "39O.1"
	await o.kadar(func(): return ch.phase == "scaff" and not pl.frozen, 160.0)
	o.gec_sn = 0.6
	var a = ch._aya()
	await o.git(func(): return ch.carpenter.global_position, 20.0, false, 2.9)
	await o.kadar(func(): return not pl.frozen and ch._coil != null, 30.0)
	await o.bekle(0.4)
	await o.git(ch._coil.global_position + Vector3(0.2, 0, 1.1), 10.0, false, 0.5)
	await o.bak(ch._coil.global_position + Vector3(0, 0.3, 0), 0.4)
	await e()
	await o.bekle(0.6)
	var u := 0.0
	var son := -1
	while ch.lashes < 3 and u < 150.0 and ch.phase == "scaff":
		if ch.lashes != son:
			son = ch.lashes
			birak()
			var lp: Vector3 = ch._lash_points[son]
			pl.global_position = lp + Vector3(0.1, 0.1, -0.85)
			await o.bak(lp + Vector3(0, 0.62, 0), 0.3)
		if ch.balance.visible:
			Input.action_release("interact")
			denge()
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
			Input.action_press("interact")
			if ch.meter.enabled:
				ch._strokes.append(true)
		await ch.get_tree().process_frame
		u += ch.get_process_delta_time()
	birak()
	print("FO BAG bitti=%d sure=%.0f" % [ch.lashes, u])
	await o.seri("muezzin", 13, 1.1)
	await o.kadar(func(): return ch.phase == "mats" and not pl.frozen, 90.0)
	await nef()
	if not yalniz():
		await load("C:/oyun/log/ekip/fetih2/zincir.gd").git(o, "42b", "C:/oyun/log/ekip/fetih2/s42b_c.gd")

func yalniz() -> bool:
	return "--yalniz-nef" in " ".join(OS.get_cmdline_user_args())

func nef():
	var a = ch._aya()
	var sec: Vector3 = ch._saf_yeri(0, -0.2)
	o.gec = true
	await o.kare("nef")
	await o.git(ch._saf_yeri(0.3, 2.4), 14.0, true, 0.5)
	await o.bak(sec + Vector3(0, 0.05, 0), 0.4)
	await o.kare("seccade")
	# hasırlar art arda serilir (taşıma b31o_b2'de görüldü); cemaat yürüyerek gelir
	var H = load("res://scripts/level/hasir_model.gd")
	for i in ch.MATS:
		if bool(ch._mat_slots[i][2]) or bool(ch._mat_slots[i][3]):
			continue
		var m = H.serili(2.6, 1.2, i + 1)
		ch._stage.add_child(m)
		m.global_position = (ch._mat_slots[i][0] as Vector3) + Vector3(0, 0.005, 0)
		m.rotation.y = -deg_to_rad(ch.QIBLA_DEG)
		ch._mat_slots[i][4] = m
		if i == 3:
			await o.kare("seccade_iki")
			await o.git(a + Vector3(1.0, 0, 9.0), 14.0, true, 0.5)
			await o.bak(sec + Vector3(0, 0.6, 0), 0.3)
		if i == ch.MATS - 1:
			await o.bekle(14.0)
			await o.kare("dolan")
		ch._serildi(i)
		await o.bekle(1.2)
	await o.kadar(func(): return ch.cam != null and not pl.frozen, 90.0)
	await o.bak(a + Vector3(0, 1.0, -2.0), 0.5)
	await o.kare("saflar")
	await o.bekle(0.5)
	await e("tespit")
	await o.kadar(func(): return ch.cam.done, 60.0)
	await o.seri("alay", 9, 1.0)
	await o.git(a + Vector3(1.6, 0.0, 14.4), 15.0, false, 0.6)
	await o.kadar(func(): return ch.phase == "otur", 20.0)
	await o.bak(a + Vector3(1.6, 0.4, 15.4), 0.4)
	await o.kare("otur")
	await e()
	var s := 0.0
	var n := 0
	while not ch._kamet and s < 70.0:
		await o.kare("bekle%d" % n)
		n += 1
		await o.bekle(2.0)
		s += 2.0
	print("FO ALAY otur-kamet=%.0f sn sultan=%s imam=%s" % [s, ch._alay[0].has_meta("safta"), ch._alay[1].has_meta("yerinde")])
	await o.bekle(1.9)
	await o.kare("kiyam_goz")
	Engine.time_scale = 0.4
	await o.kadar(func(): return ch._alay[0].rig.bel_egim > 1.3, 8.0)
	await o.kare("ruku_goz")
	pl.global_position = ch._saf_yeri(5.2, 4.2) + Vector3(0, 0.05, 0)
	await o.bak(ch._saf_yeri(0.6, -0.8) + Vector3(0, 0.7, 0), 0.05)
	await o.kare("ruku_yakin")
	Engine.time_scale = 1.0
	await o.seri("dogrulma", 3, 0.9)

# Kapıdan görünen havadaki baca hangi düğüm: orta kapı yönünde, yüksekte duran küçük ağlar
func baca():
	var a: Vector3 = ch._aya()
	var g := a + Vector3(0, 1.6, 17.0)
	var sat := 0
	for n in ch.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var q := n as GeometryInstance3D
		if not q.is_visible_in_tree():
			continue
		var kutular: Array = []
		if q is MultiMeshInstance3D:
			var mm = q.multimesh
			if mm == null or mm.mesh == null or mm.instance_count > 6000:
				continue
			var xs: Array = q.get_meta("xforms", [])
			var gorulen := {}
			for i in mm.instance_count:
				var xf: Transform3D = xs[i] if xs.size() == mm.instance_count else mm.get_instance_transform(i)
				if gorulen.has(xf.origin):
					continue
				gorulen[xf.origin] = true
				kutular.append(q.global_transform * xf * mm.mesh.get_aabb())
		else:
			kutular.append(q.global_transform * q.get_aabb())
		for b: AABB in kutular:
			var c := b.get_center()
			var d := c - g
			if d.z < 15.0 or d.z > 260.0 or absf(d.x) > d.z * 0.3 or b.position.y < 4.0 or b.size.x > 2.0 or b.size.z > 2.0 or b.size.y < 1.2 or b.size.y > 8.0:
				continue
			sat += 1
			if sat < 60:
				print("FO BACA u=%.0f yer=%s boy=%s aci=%.1f %s" % [d.length(), c.snapped(Vector3.ONE * 0.1), b.size.snapped(Vector3.ONE * 0.1), rad_to_deg(atan2(d.y, d.z)), str(ch.get_tree().root.get_path_to(q)).right(110)])
	print("FO BACA sayi=%d" % sat)
