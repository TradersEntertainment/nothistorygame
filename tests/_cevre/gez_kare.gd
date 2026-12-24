extends Node
## Bölümü kendi akışıyla açar, oyuncunun KENDİ kamerasından kare alır.
## --bolum=24o --out=<klasör> --bekle=<sn> --nokta="ad,x,z,bakx,bakz[,egim];…" (yerel dünya; y zeminden) [--dizi=N: nokta başına N kare, 0,5 sn ara]
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var b: String = a.get("bolum", "24o")
	if a.has("sonuc"):          # --sonuc=2:2.4,8:8.1
		for s: String in (a["sonuc"] as String).split(","):
			GameState.chapter_outcomes[int(s.get_slice(":", 0))] = s.get_slice(":", 1)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(0.5).timeout
	var t := 0.0
	var son := float(a.get("bekle", "9"))
	if a.has("cagir"):          # bölümün bir işlevini doğrudan oynat (ör. _dishes)
		await get_tree().create_timer(2.0).timeout
		ch.call_deferred(a["cagir"])
	while t < son:
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pl: Player = ch.get("player")
	if a.has("hudsuz"):
		ch.get("hud").visible = false
		pl.show_remote(false)
	if a.has("kod"):          # --kod="ch.day.x = 1" (bölüm hazırken bir satır)
		_kos(a["kod"], ch, pl)
		await get_tree().create_timer(float(a.get("kodbekle", "0.5"))).timeout
	var n := int(a.get("dizi", "1"))
	for s: String in (a.get("nokta", "bas") as String).split(";"):
		var p := s.split(",")
		if p.size() >= 5:
			var x := float(p[1])
			var z := float(p[2])
			var bx := float(p[3])
			var bz := float(p[4])
			var gy := func(xx: float, zz: float) -> float: return ch.call("_ground_y", xx, zz) if ch.has_method("_ground_y") else 0.0
			pl.frozen = true
			pl.global_position = Vector3(x, gy.call(x, z) + 0.05, z)
			pl.velocity = Vector3.ZERO
			pl.face(ch.get("moon").global_position if p[3] == "ay" else Vector3(bx, gy.call(bx, bz) + (float(p[5]) if p.size() > 5 else 1.2), bz))
			if p.size() > 6:      # nokta başına kod: ch, pl
				_kos(p[6], ch, pl)
			await get_tree().create_timer(0.6).timeout
		for k in n:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg((a["out"] as String).path_join("%s_%s%s.jpg" % [b, p[0], "_%d" % k if n > 1 else ""]), 0.92)
			if n > 1:
				await get_tree().create_timer(0.5).timeout
		print("GEZKARE %s ucgen=%d cizim=%d" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _kos(kod: String, ch: Node, pl: Node) -> void:
	var g := GDScript.new()
	g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + kod.replace("|", "\n\t") + "\n"
	if g.reload() == OK:
		g.k(ch, pl)
	else:
		print("GEZKARE KOD HATASI ", kod)
