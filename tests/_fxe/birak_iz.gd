extends Node3D
## W20 FX-E onarım: 3 Hikmet'in tepsiyi bırakışı kare kare (--fixed-fps 60). BI satırı: bilek ve orta parmak ucunun kare başı yolu (cm),
## tepsinin eğimi, en yakın parmak köşesinin tabana uzaklığı. BIOZET: en büyükler. kareler=<dizin> verilirse her 2 karede bir görüntü.
const Ch3 := preload("res://scripts/chapter3.gd")
const Tk := preload("res://tests/_fxe/tepsi_kare.gd")
const Deri := preload("res://tests/_fxe/deri.gd")

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	Ch3.masa_kur(self, Ch3.tepsi_dur())
	var h := Hikmet.new()
	add_child(h)
	h.position = Ch3.tepsi_dur()
	h.face_toward(Ch3.TEA_TABLE)
	for i in 40:
		await get_tree().process_frame
	var tray := Node3D.new()
	add_child(tray)
	tray.add_child(Ch3.tepsi_model())
	for i in 2:
		var b := Tk.bardak()
		tray.add_child(b)
		b.position = Vector3(-0.07 + i * 0.14, 0.003, 0)
	tray.set_meta("iki_el_tepsi", Ch3.TEPSI_R * 1.05)
	h.rig.hold_item(tray, false, false)
	for i in 60:
		await get_tree().process_frame
	var g = h.get_node("GDeri")
	var dir := _arg("kareler", "")
	var kam := Camera3D.new()
	kam.fov = 34.0
	add_child(kam)
	kam.current = true
	var p0 := h.global_position
	kam.global_position = p0 - h.global_basis.x * 1.7 + h.global_basis.z * 1.5 + Vector3(0, 1.15, 0)
	kam.look_at(p0 + h.global_basis.z * 0.25 + Vector3(0, 0.75, 0), Vector3.UP)
	Ch3.tepsi_koy(self, h, tray, Ch3.tepsi_yeri(h.global_position))
	var once := {}
	var en := {}
	var t := 0.0
	var k := 0
	while t < float(_arg("sure", "3.0")):
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if dir != "" and k % 2 == 0 and t > 1.1 and t < 2.4:
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("bi_%03d.jpg" % k), 0.9)
		var s := "BI k=%d t=%.3f egim=%.1f elde=%d" % [k, t, rad_to_deg(tray.global_basis.y.normalized().angle_to(Vector3.UP)), int(h.rig._held != null)]
		for y in ["L", "R"]:
			var bl := Deri.kemik(g, y + "_Hand")
			var uc := Deri.kemik(g, y + "_Middle4")
			if uc == Vector3.INF:
				uc = Deri.kemik(g, y + "_Middle3")
			var db := bl.distance_to(once.get(y + "b", bl)) * 100.0
			var du := uc.distance_to(once.get(y + "u", uc)) * 100.0
			once[y + "b"] = bl
			once[y + "u"] = uc
			s += " %s:bilek=%.1f uc=%.1f y=%s" % [y, db, du, h.to_local(bl).snapped(Vector3.ONE * 0.01)]
			en[y] = [maxf(db, en.get(y, [0, 0])[0]), maxf(du, en.get(y, [0, 0])[1])]
			if t < 1.0 or t > 2.1:
				continue
			var d: Array = Deri.koseler(g, func(ad: String) -> bool: return Deri.onkol(ad, y.to_lower()))
			var inv := tray.global_transform.affine_inverse()
			var ust := 0
			var bos := 9.0
			var san := 0
			for q: Vector3 in (d[0] as PackedVector3Array):
				var l := inv * q
				if Vector2(l.x, l.z).length() < Ch3.TEPSI_R * 1.05 + 0.004:
					if l.y > 0.004 and l.y < 0.2:
						ust += 1
					if l.y <= 0.004:
						bos = minf(bos, -l.y)
				var sl: Vector3 = Basis(Vector3.UP, -atan2(p0.x - Ch3.TEA_TABLE.x, p0.z - Ch3.TEA_TABLE.z)) * (q - Ch3.TEA_TABLE)
				if absf(sl.x) < 0.24 and absf(sl.z) < 0.24 and q.y < Ch3.masa_y() - 0.01:
					san += 1
			s += " ust=%d bos=%.1f sandik=%d" % [ust, bos * 100.0, san]
		print(s)
	print("BIOZET ", en)
	get_tree().quit()
