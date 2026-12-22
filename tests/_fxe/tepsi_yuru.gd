extends Node3D
## W20 FX-E (3. tur, #3a): çay servisi oyundaki sırayla (eline alır almaz yürür, dönüp masaya koyar) BAŞSIZ ölçü: her karede
## her elin tepsiye göre yeri. TY satırları: ust_n/ust_cm (tepsinin yüzeyinin üstündeki el/yen köşesi), bosluk (tabanla elin en
## yüksek köşesi arası, cm; tutarken ~0). --fixed-fps 10 (şerit adımı) ve 60 ile. TYOZET: evre başına en büyükler.
const Ch3 := preload("res://scripts/chapter3.gd")
const Tk := preload("res://tests/_fxe/tepsi_kare.gd")
const Deri := preload("res://tests/_fxe/deri.gd")

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

var _ev := ""
var _oz := {}

func _olc(g, tray: Node3D, R: float) -> String:
	var inv := tray.global_transform.affine_inverse()
	var s := ""
	for y in ["l", "r"]:
		var d: Array = Deri.koseler(g, func(ad: String) -> bool: return Deri.onkol(ad, y))
		var n := 0
		var en := 0.0
		var alt := -1.0
		for q: Vector3 in (d[0] as PackedVector3Array):
			var l := inv * q
			if Vector2(l.x, l.z).length() > R - 0.012:
				continue
			if l.y > 0.002 and l.y < 0.25:
				n += 1
				en = maxf(en, l.y)
			if l.y <= 0.004:
				alt = maxf(alt, l.y)
		var bos := -alt if alt > -1.0 else 9.0
		s += " %s:ust_n=%d ust_cm=%.1f bosluk=%.1f" % [y, n, en * 100.0, bos * 100.0]
		var k := _ev
		var o: Array = _oz.get(k, [0, 0.0, 0.0])
		_oz[k] = [maxi(o[0], n), maxf(o[1], en * 100.0), maxf(o[2], bos * 100.0)]
	return s


func _ready() -> void:
	GameState.autotest = true
	GameState.pace = true
	KumOva.kur(self)
	Ch3.masa_kur(self, Ch3.tepsi_dur())
	var h := Hikmet.new()
	var on := {}
	if _arg("izle", "") == "1":
		RenderingServer.frame_pre_draw.connect(func():
			if h.rig == null or h.get_node_or_null("GDeri") == null: return
			var gd = h.get_node("GDeri")
			on["b"] = h.rig.body.global_position
			if gd.skel: on["s"] = gd.skel.global_transform)
	add_child(h)
	h.position = Garage.HIKMET_POS
	var dur: Vector3 = Ch3.tepsi_dur()
	var once := float(_arg("once", "3.0"))
	var ts := 0.0
	while ts < once:
		await get_tree().process_frame
		ts += get_process_delta_time()
		h.talking = _arg("konus", "1") == "1" and ts > 0.5 and ts < once - float(_arg("ara", "0.3"))
	var tray := Node3D.new()
	add_child(tray)
	tray.add_child(Ch3.tepsi_model())
	for i in 2:
		var b := Tk.bardak()
		tray.add_child(b)
		b.position = Vector3(-0.07 + i * 0.14, 0.003, 0)
	if Ch3.FX3E_TEPSI:
		tray.set_meta("iki_el_tepsi", Ch3.TEPSI_R * 1.05)
	h.rig.hold_item(tray, false, false)
	h.face_toward(Vector3(dur.x, h.global_position.y, dur.z))
	var tw := create_tween()
	tw.tween_property(h, "position", dur, maxf(1.0, (dur - h.position).length() / Ch3.TEPSI_HIZ))
	var bitti := [false]
	tw.finished.connect(func(): bitti[0] = true)
	var g = h.get_node("GDeri")
	var dir := _arg("kareler", "")
	var kam := Camera3D.new()
	kam.fov = 34.0
	add_child(kam)
	kam.current = true
	var no := 0
	if _arg("izle", "") == "1":
		RenderingServer.frame_pre_draw.connect(func():
			var mi: Node3D = g.skel.find_children("*", "MeshInstance3D", true, false)[0]
			print("IZ ", no, " govde_dy=%.4f skel_dy=%.4f skel_aci=%.2f mi_dy=%.4f" % [h.rig.body.global_position.y - (on["b"] as Vector3).y, g.skel.global_position.y - (on["s"] as Transform3D).origin.y, rad_to_deg(g.skel.global_basis.get_rotation_quaternion().angle_to((on["s"] as Transform3D).basis.get_rotation_quaternion())), mi.global_position.y - g.skel.global_position.y], " ", mi.get_path()))
	if _arg("zor", "") == "1":
		RenderingServer.frame_pre_draw.connect(func():
			tray.force_update_transform()
			for c in tray.find_children("*", "VisualInstance3D", true, false):
				(c as Node3D).force_update_transform())
	if _arg("zor", "") == "2":
		RenderingServer.frame_pre_draw.connect(func():
			for c in tray.find_children("*", "VisualInstance3D", true, false):
				RenderingServer.instance_set_transform((c as VisualInstance3D).get_instance(), (c as Node3D).global_transform))
	var t := 0.0
	var tb := 0.0
	var R: float = Ch3.TEPSI_R * 1.05
	while true:
		await get_tree().process_frame
		t += get_process_delta_time()
		var p0 := h.global_position
		kam.global_position = p0 - h.global_basis.x * 1.9 + h.global_basis.z * 1.1 + Vector3(0, 1.25, 0)
		kam.look_at(p0 + h.global_basis.z * 0.3 + Vector3(0, 0.95, 0), Vector3.UP)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if dir != "" and (t < 1.0 or (tb > 0.0 and t - tb < 1.6)):
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("ty_%03d.jpg" % no), 0.9)
			no += 1
		if bitti[0] and tb == 0.0:
			tb = t
			h.face_toward(Ch3.TEA_TABLE)
			Ch3.tepsi_koy(self, h, tray, Ch3.tepsi_yeri(h.global_position))
		if t > 9.0 or (tb > 0.0 and t - tb > 2.6):
			break
		if not g.giyili():
			continue
		if tb == 0.0:
			_ev = "al" if t < 0.6 else "yuru"
		else:
			_ev = "koy" if t - tb < 1.1 else "birak"
		if t < 1.0 or tb > 0.0 and t - tb < 1.6:
			print("TY #%d %s t=%.2f%s kay=%.2f yw=%.2f y=%.3f w2=%.2f lock=%d an=%s" % [no - 1, _ev, t if tb == 0.0 else t - tb, _olc(g, tray, R), float(g.get("_kay_w")), float(g.get("_yassi_w")), tray.global_position.y, float(g.get("_w2")), h.rig.lock, str(g.get("_anim"))])
	for k in _oz:
		print("TYOZET %s ust_n=%d ust_cm=%.1f bosluk=%.1f" % [k, _oz[k][0], _oz[k][1], _oz[k][2]])
	get_tree().quit()
