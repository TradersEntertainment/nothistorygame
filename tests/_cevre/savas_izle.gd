extends Node
## Savaş ekibi: oyuncunun kendi kamerasından ardışık kare (kapak.sh --kod ile).
##   --kod='load("res://tests/_cevre/savas_izle.gd").new().bas(ch, pl, {"ad": "22o_sur", "yer": Vector3(..), "bak": Vector3(..), "n": 12, "ara": 0.5})'
## Kareler: C:/oyun/kare/kapak/izle_<ad>_NN.jpg; sonunda tek yaprak: izle_<ad>.jpg (4 sütun). "zoom": bakış açısı.
func bas(ch: Node, pl: Player, o: Dictionary) -> void:
	if not is_inside_tree():
		ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if o.has("yer"):
		pl.global_position = o["yer"]
		pl.velocity = Vector3.ZERO
	pl.frozen = bool(o.get("don", false))
	if ch.get("hud") != null and bool(o.get("hudsuz", false)):
		ch.get("hud").visible = false
	await get_tree().create_timer(float(o.get("once", 1.0))).timeout
	if o.has("cagir"):
		(o["cagir"] as Callable).call()
	var n := int(o.get("n", 12))
	var kl: Array = []
	for i in n:
		if o.has("bak") and is_instance_valid(pl):
			pl.face(o["bak"])
			pl.camera.look_at(o["bak"])
		if o.has("zoom") and is_instance_valid(pl):
			pl.camera.fov = float(o["zoom"])
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		kl.append(im)
		if i == n / 2 or bool(o.get("hepsi", false)):
			im.save_jpg("C:/oyun/kare/kapak/izle_%s_%02d.jpg" % [o["ad"], i], 0.9)
		await get_tree().create_timer(float(o.get("ara", 0.5))).timeout
	var s := int(o.get("sutun", 4))
	var w := int(o.get("en", 640))
	var h := int(w * 9.0 / 16.0)
	var y := Image.create(w * s, h * ceili(float(n) / s), false, Image.FORMAT_RGB8)
	for i in n:
		var im2: Image = kl[i]
		im2.resize(w, h, Image.INTERPOLATE_LANCZOS)
		y.blit_rect(im2, Rect2i(0, 0, w, h), Vector2i((i % s) * w, (i / s) * h))
	y.save_jpg("C:/oyun/kare/kapak/izle_%s.jpg" % o["ad"], 0.88)
	print("KAPAK izle_%s n=%d" % [o["ad"], n])
	if bool(o.get("son", true)):
		get_tree().quit()
