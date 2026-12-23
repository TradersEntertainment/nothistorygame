extends Node3D
## G38 (A3): Hikmet'in çay tepsisini tezgâhtan alışı ve yürüyüşe geçişi, kare kare. TA satırı: evre, tepsinin yüksekliği ve
## eğimi, her elde tabanla parmaklar arası (bos, cm; tutarken ~0), tepsinin üstüne çıkan köşe (ust), tezgâha giren köşe (tez).
## kareler=<dizin> verilirse (ekranlı) her 2 karede bir görüntü (aci=yan|on34|ust).
const Ch3 := preload("res://scripts/chapter3.gd")
const Deri := preload("res://tests/_fxe/deri.gd")


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	Props.solid(self, Vector3(0.9, 0.08, 3.8), Vector3(-3.5, 0.86, 0.0), Color("8a6440"))
	var h := Hikmet.new()
	add_child(h)
	h.position = Ch3.TEPSI_AL_DUR
	h.rotation.y = -PI / 2
	var tepsi: Node3D = Ch3.tepsi_kur(self, [_b(), _b()])
	for i in 60:
		await get_tree().process_frame
	var g = h.get_node("GDeri")
	var dir := _arg("kareler", "")
	var kam := Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	var bak := Vector3(-2.95, 1.0, -0.9)
	kam.global_position = bak + {"yan": Vector3(0.0, 0.25, 2.3), "on34": Vector3(-1.4, 0.7, 1.7), "ust": Vector3(-0.6, 1.8, 0.9)}[_arg("aci", "yan")]
	kam.look_at(bak, Vector3.UP)
	var bitti := [false]
	var is_: Callable = func():
		await Ch3.tepsi_al3(self, h, tepsi)
		var dur: Vector3 = Ch3.tepsi_dur()
		h.face_toward(Vector3(dur.x, h.global_position.y, dur.z))
		var tw := create_tween()
		tw.tween_property(h, "position", dur, (dur - h.position).length() / Ch3.TEPSI_HIZ)
		await get_tree().create_timer(0.7).timeout
		bitti[0] = true
	is_.call()
	var t := 0.0
	var k := 0
	while not bitti[0]:
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if dir != "" and k % 2 == 0:
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("ta_%03d.jpg" % k), 0.9)
			continue
		if k % 2:
			continue
		var s := "TA t=%.3f y=%.3f egim=%.1f olcek=%.2f" % [t, tepsi.global_position.y, rad_to_deg(tepsi.global_basis.y.normalized().angle_to(Vector3.UP)), tepsi.global_basis.get_scale().x]
		for y in ["l", "r"]:
			var d: Array = Deri.koseler(g, func(ad: String) -> bool: return Deri.onkol(ad, y))
			var inv := Transform3D(tepsi.global_basis.orthonormalized(), tepsi.global_position).affine_inverse()
			var ust := 0
			var bos := 9.0
			var tez := 0
			for q: Vector3 in (d[0] as PackedVector3Array):
				var l := inv * q
				if Vector2(l.x, l.z).length() < Ch3.TEPSI_R * 1.05 + 0.004:
					if l.y > 0.004 and l.y < 0.2:
						ust += 1
					if l.y <= 0.004:
						bos = minf(bos, -l.y)
				if q.x < Ch3.TEZGAH_ON - 0.01 and q.y < Ch3.TEZGAH_Y - 0.01 and q.y > Ch3.TEZGAH_Y - 0.07:
					tez += 1
			s += " %s:bos=%.1f ust=%d tez=%d" % [y, bos * 100.0, ust, tez]
		print(s)
	get_tree().quit()


func _b() -> Node3D:
	var b: Node3D = Ch3.cay_bardagi()
	add_child(b)
	return b
