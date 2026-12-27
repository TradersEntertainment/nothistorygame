extends "res://tests/_cevre/tasi_bassiz.gd"
## İki kişilik taşımanın ve şapka selamının kareleri (pencereli): önden, yandan, el yakını; Nihat'ın eli siperde
##   k17_kos_sirali.sh kare tasi tasi_kare.tscn --kare=C:/oyun/kare/ajan/tasi
var yer := "C:/oyun/kare/ajan/tasi"
var cam: Camera3D


func _kos() -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--kare="):
			yer = q.substr(7)
	DirAccess.make_dir_recursive_absolute(yer)
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	pl.frozen = true
	var isik := DirectionalLight3D.new()
	add_child(isik)
	isik.rotation_degrees = Vector3(-42, 35, 0)
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var ni := Canli.kisi_yap(ch, "nihat", 7)
	ni.position = Vector3(6, 0, -4)
	var yuk := Node3D.new()
	ch.add_child(yuk)
	yuk.position = Vector3(0, 0, -4.0)
	Props.cyl(yuk, 0.22, 0.04, Vector3(0, 0.44, 0), Color("8a6a3c"), Vector3.ZERO, 16)
	for i in 4:
		Props.cyl(yuk, 0.02, 0.44, Vector3(0.17 * (1 if i % 2 else -1), 0.22, 0.17 * (1 if i < 2 else -1)), Color("6a4d2c"), Vector3.ZERO, 8)
	var ust := Canli.kisi_yap(yuk, "napolyon", 1769)
	ust.position = Vector3(0, 0.45, 0.02)
	for i in 2:
		var p := Canli.kisi_yap(ch, ["fr_topcu", "fr_topcu2"][i], 300 + i * 17)
		p.position = Vector3(0.6 - 1.2 * i, 0, -2.0 - 4.0 * i)
		kis.append(p)
	await get_tree().create_timer(4.0).timeout
	if ch.get("hud"):
		ch.hud.visible = false
	for c: Node in ch.find_children("*", "CanvasLayer", true, false) + get_tree().root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var o := WorldEnvironment.new()
	o.environment = Environment.new()
	o.environment.background_mode = Environment.BG_COLOR
	o.environment.background_color = Color("9fb0bd")
	o.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	o.environment.ambient_light_color = Color("c8ced6")
	o.environment.ambient_light_energy = 0.7
	add_child(o)
	cam.make_current()
	ni.emote("hat")
	for i in 8:
		await get_tree().create_timer(0.25).timeout
		await _foto("sapka_%d" % i, ni.global_position + Vector3(0.75, 1.5, 1.7), ni.global_position + Vector3(0, 1.35, 0))
	tk = Tasi.kur(yuk, kis)
	tk.binen = ust
	_boy("once", yuk)
	await tk.kaldir()
	_boy("kalkti", yuk)
	var t := 0.0
	var n := 0
	while t < 4.0:
		var d := get_process_delta_time()
		t += d
		yuk.position = Vector3(0, tk.yuksek, -4.0 + t * 1.15)
		tk.bas(tk.yuksek)
		await get_tree().process_frame
		if t > 0.5 * (n + 1):
			var h := yuk.global_position
			var b: Array = [[Vector3(3.4, 1.5, 0.3), 0.95], [Vector3(2.2, 1.6, 3.0), 0.95], [Vector3(0.3, 1.6, 4.2), 0.95], [Vector3(1.5, 0.95, 1.5), 0.55]][n % 4]
			await _foto("tasima_%d" % n, h + (b[0] as Vector3), h + Vector3(0, float(b[1]), 0.5 if n % 4 == 3 else 0.0))
			n += 1
			if n % 3 == 1:
				_boy("t%d" % n, yuk)
	print("K15 TASI el %.0f %.0f mm" % [_el(0) * 1000.0, _el(1) * 1000.0])
	_son()


func _boy(ad: String, yuk: Node3D) -> void:
	for i in 2:
		var s: Skeleton3D = kis[i].get_node("GDeri").skel
		var ad_k := []
		for b in s.get_bone_count():
			if "Foot" in s.get_bone_name(b) or s.get_bone_name(b) in ["Head", "Hips", "LeftArm", "L_Upperarm"]:
				ad_k.append("%s %.2f" % [s.get_bone_name(b), (s.global_transform * s.get_bone_global_pose(b).origin).y])
		var gd: Node = kis[i].get_node("GDeri")
		print("K15 GOVDE %s %d bebek=%.2f bebekg=%.2f model=%.2f modelg=%.2f iskelet=%.2f is=%s kilit=%d zemin=%.2f" % [ad, i, kis[i].rig.body.position.y, kis[i].rig.body.global_position.y,
			gd.model.position.y, gd.model.global_position.y, s.global_position.y, kis[i].rig.activity, kis[i].rig.lock, Unclip.floor_y(kis[i], kis[i].global_position, 0.6, 1.2)])
		print("K15 BOY %s %d yuk=%.2f sirik=%.2f kisi=%.2f govde=%.2f %s" % [ad, i, yuk.global_position.y, tk._s.global_position.y, kis[i].global_position.y, kis[i].get_node("GDeri").global_position.y if kis[i].get_node("GDeri") is Node3D else 0.0, ad_k])


func _foto(ad: String, goz: Vector3, bak: Vector3) -> void:
	cam.global_position = goz
	cam.look_at(bak)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [yer, ad], 0.9)
