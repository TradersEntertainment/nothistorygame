extends Node3D
## W20 FX-E (#5): Bölüm 3 çay servisi stüdyoda. Hikmet (kadro modeli) iki bardaklı tepsiyi taşır, sandık masanın önünde
## Chapter3.tepsi_koy ile masaya koyar. Kareler oyun zamanıyla (--fixed-fps ile her koşuda aynı anlar) çekilir; her anda
## bütün açılar (kamera aynı karede taşınır, oyun durdurulur). TEPSIKARE satırları: tepsi tabanının masa üstüne yüksekliği,
## avucun tepsi tabanına göre yeri (altında +), tepsinin eğimi. TEPSIPOZ (W20 FX-E onarım): dizlerin/uylukların sandığa
## işaretli uzaklığı (içindeyse eksi), gövdenin dikeyden açısı (kalça → boyun), iki elin kişinin önüne/yanına/yere göre yeri.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 res://tests/_fxe/tepsi_kare.tscn --
##   kareler=<dizin> [acilar=yan,on34,arka34] [ek=sonra]

const Ch3 := preload("res://scripts/chapter3.gd")

const MASA := Ch3.TEA_TABLE
const ANLAR := [0.0, 0.3, 0.6, 0.85, 0.95, 1.05, 1.15, 1.25, 1.35, 1.5, 1.7, 2.0, 2.4]

var _kam: Camera3D
var _h: Node3D
var _tray: Node3D
var _t := 0.0
var _say := false
var _masa: Node3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


static func bardak() -> Node3D:
	var g := Node3D.new()
	Props.cyl(g, 0.045, 0.006, Vector3(0, 0.003, 0), Color("e8e0d0"), Vector3.ZERO, 14)
	Props.cyl(g, 0.02, 0.07, Vector3(0, 0.04, 0), Color("9a2a14"), Vector3.ZERO, 10, 0.016)
	var glass := Props.cyl(g, 0.023, 0.085, Vector3(0, 0.048, 0), Color(1, 1, 1, 0.25), Vector3.ZERO, 12, 0.018)
	glass.material_override = Props.mat(Color(0.9, 0.95, 1.0, 0.25), 0.0, true, "", false)
	return g


func _process(delta: float) -> void:
	if _say:
		_t += delta


## Noktanın sandığa işaretli uzaklığı (m; içindeyse eksi, en sığ yüzden)
func _sandik(q: Vector3) -> float:
	var yari := Vector3(0.25, Ch3.masa_y() * 0.5, 0.25)
	var d := (_masa.global_transform.affine_inverse() * q).abs() - yari
	var dis := Vector3(maxf(d.x, 0.0), maxf(d.y, 0.0), maxf(d.z, 0.0)).length()
	return dis if dis > 0.0 else maxf(d.x, maxf(d.y, d.z))


func _olc(etiket: String) -> void:
	var g := _h.get_node_or_null("GDeri")
	var ty := _tray.global_position.y - Ch3.masa_y()
	var egim := rad_to_deg(_tray.global_basis.y.normalized().angle_to(Vector3.UP))
	var av_s := "avuc=-"
	var poz := ""
	if g and g.giyili():
		var av: Array = g.avuc("r")
		var palm: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		var lp: Vector3 = _tray.global_transform.affine_inverse() * palm
		av_s = "avuc_alt=%.3f avuc_yatay=%.3f" % [-lp.y, Vector2(lp.x, lp.z).length()]
		var sk: Skeleton3D = g.skel
		var kem := func(ad: String) -> Vector3:
			var i := sk.find_bone(ad)
			return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.INF
		var kok := _h.global_transform
		var yerel := func(q: Vector3) -> String:
			var l := kok.affine_inverse() * q
			return "(%.2f,%.2f,%.2f)" % [l.x, l.y, l.z]
		var hip: Vector3 = kem.call("Hip")
		var boyun: Vector3 = kem.call("Neck")
		if boyun == Vector3.INF:
			boyun = kem.call("Head")
		var gov := rad_to_deg((boyun - hip).angle_to(Vector3.UP))
		var diz_l: Vector3 = kem.call("L_Calf")
		var diz_r: Vector3 = kem.call("R_Calf")
		var uy_l: Vector3 = (diz_l + (kem.call("L_Thigh") as Vector3)) * 0.5
		var uy_r: Vector3 = (diz_r + (kem.call("R_Thigh") as Vector3)) * 0.5
		poz = "TEPSIPOZ an=%s govde=%.0f diz_l=%.3f diz_r=%.3f uyluk_l=%.3f uyluk_r=%.3f kalca=%s el_l=%s el_r=%s diz_lp=%s" % [
			etiket, gov, _sandik(diz_l), _sandik(diz_r), _sandik(uy_l), _sandik(uy_r), yerel.call(hip),
			yerel.call(kem.call("L_Hand")), yerel.call(kem.call("R_Hand")), yerel.call(diz_l)]
	if g and g.giyili():
		poz += "\nTEPSIUST an=%s%s" % [etiket, preload("res://tests/_fxe/tasi_kare.gd").Ch3TepsiOlc.olc(g, _tray, Ch3.TEPSI_R * 1.05)]
	print("TEPSIKARE an=%s t=%.2f tepsi_masa=%.3f egim=%.1f %s ust=%s" % [etiket, _t, ty, egim, av_s, _tray.get_parent().name])
	if poz != "":
		print(poz)


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/tepsi_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var ek := _arg("ek", "sonra")
	var acilar := _arg("acilar", _arg("aci", "yan")).split(",", false)
	_masa = Ch3.masa_kur(self, Ch3.tepsi_dur())
	_h = Hikmet.new()
	add_child(_h)
	_h.position = Ch3.tepsi_dur() if Ch3.FXE_TEPSI else Vector3(-1.2, 0, 0.2)
	_h.face_toward(MASA)
	_tray = Node3D.new()
	add_child(_tray)
	if Ch3.FXE_TEPSI:
		_tray.add_child(Ch3.tepsi_model())
	else:
		Props.box(_tray, Vector3(0.3, 0.012, 0.18), Vector3.ZERO, Color("b8bcc4"))
	for i in 2:
		var b := bardak()
		_tray.add_child(b)
		b.position = Vector3(-0.07 + i * 0.14, 0.003 if Ch3.FXE_TEPSI else 0.006, 0)
	_kam = Camera3D.new()
	_kam.fov = 34.0
	add_child(_kam)
	_kam.current = true
	for i in 6:
		await get_tree().process_frame
	if Ch3.FX3E_TEPSI:
		_tray.set_meta("iki_el_tepsi", Ch3.TEPSI_R * 1.05)
	_h.rig.hold_item(_tray, false, false)
	for i in 48:
		await get_tree().process_frame
	_olc("tasir")
	await _kareler(dir, acilar, ek, "00tasir")
	_t = 0.0
	_say = true
	var yer := Ch3.tepsi_yeri(_h.global_position)
	for r: float in [0.05, 0.1, 0.14, 0.173]:
		print(r, " ", _masa_ustu(yer, r))
	if Ch3.FXE_TEPSI:
		Ch3.tepsi_koy(self, _h, _tray, yer)
	else:
		_tray.reparent(self)
		_h.rig.release_item()
		_h.emote("lean")
		var put := create_tween()
		put.tween_property(_tray, "global_position", MASA + Vector3(0, 0.46, 0), 0.35).set_trans(Tween.TRANS_SINE)
		put.parallel().tween_property(_tray, "global_rotation", Vector3.ZERO, 0.35)
	var k := 1
	for an: float in ANLAR:
		while _t < an:
			await get_tree().process_frame
		_olc("%.2f" % an)
		await _kareler(dir, acilar, ek, "%02d_%03d" % [k, int(an * 100)])
		k += 1
	get_tree().quit()


## Bu anı bütün açılardan çeker (oyun duraklar: aynı poz)
func _kareler(dir: String, acilar: PackedStringArray, ek: String, son: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_say = false
	get_tree().paused = true
	var p := _h.global_position
	var ileri := _h.global_basis.z
	var sag := -_h.global_basis.x
	for aci in acilar:
		var goz: Vector3 = {"yan": p + sag * 2.6 + ileri * 0.35 + Vector3(0, 1.05, 0),
			"on34": p + ileri * 2.3 + sag * 1.5 + Vector3(0, 1.25, 0),
			"arka34": p - ileri * 1.6 + sag * 1.9 + Vector3(0, 1.5, 0),
			"sol34": p + ileri * 1.9 - sag * 1.9 + Vector3(0, 1.3, 0)}.get(aci, p + sag * 2.6 + Vector3(0, 1.05, 0))
		_kam.global_position = goz
		_kam.look_at(p + ileri * 0.35 + Vector3(0, 0.7, 0), Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("tepsi_%s_%s_%s.jpg" % [aci, ek, son]), 0.88)
	get_tree().paused = false
	_say = true


## Masanın tepsinin altındaki gerçek üstü (model üçgenleri; m)
func _masa_ustu(m: Vector3, r: float) -> String:
	var en := -INF
	var ort := 0.0
	var n := 0
	for c in _masa.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			for w: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5), Vector3.ONE / 3.0]:
				var q := mi.global_transform * (f[i] * w.x + f[i + 1] * w.y + f[i + 2] * w.z)
				if Vector2(q.x - m.x, q.z - m.z).length() < r and q.y > 0.4:
					if q.y > en:
						en = q.y
					ort += q.y
					n += 1
	return "MASAUSTU en=%.4f n=%d" % [en, n]
