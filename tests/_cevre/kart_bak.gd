extends Node
## KONUŞMA KARTI: verilen konuşanın kartını, sahne akarken ilk göründüğünde (ve kılığı her değiştiğinde) çeker.
##   ET=kart_1 bash C:/oyun/arac/kapak.sh 1 --adet=0 --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/kart_bak.gd").new().basla(ch, pl, {"kim": "SPK_TOLGA", "sn": 120, "sonra": "ch._dress_up()"})'
func basla(ch: Node, _pl: Node3D, o := {}) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	var kim: String = o.get("kim", "SPK_TOLGA")
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/kart")
	# Açılış yazısı ve kapak: tuşa basılır, sahne gelene dek beklenir
	for i in int(o.get("tus", 0)):
		await get_tree().create_timer(1.5).timeout
		for bas in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_SPACE
			e.physical_keycode = KEY_SPACE
			e.pressed = bas
			Input.parse_input_event(e)
			await get_tree().process_frame
	await get_tree().create_timer(float(o.get("once", 0.0))).timeout
	for tur in 2:
		if tur == 1:
			if not o.has("sonra"):
				break
			var e := Expression.new()
			if e.parse(str(o["sonra"]), ["ch"]) == OK:
				e.execute([ch], self)
			await get_tree().create_timer(1.0).timeout
		# Sahnenin sözünü beklemez: kartı kendisi açar
		var st: Variant = ch.hud._studio
		print("KART gorunus ", load("res://scripts/ui/portrait_looks.gd").look(kim), " hazir=", st._cache.keys())
		ch.hud.say(kim, str(o.get("soz", "D1_T_03")))
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kart/%s_%d.jpg" % [kim, tur], 0.92)
		await get_tree().create_timer(6.0).timeout
	print("KART bitti")
	get_tree().quit()
