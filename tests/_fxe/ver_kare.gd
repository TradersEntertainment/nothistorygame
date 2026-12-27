extends Node3D
## W20 FX-E (3. tur, #3d): oyuncunun elinden kişiye devir (Handover.pass_to) stüdyoda. Her karede oyuncunun karesi ("ekran") ve
## alanın yanı/önü. VER satırları: eşya ortası - alan eli (Hand), eşya - oyuncunun başparmak ucu, bilek açısı (ön kol - el).
## kareler=<dizin> alan=<model> esya=kart|mektup|<items id> n= ara= acilar=ekran,yan,on34 kol=tolga|hikmet|nihat uzak=1.5
const Deri := preload("res://tests/_fxe/deri.gd")

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	GameState.pace = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/root/is/w20/fx3/E/stu/v")
	DirAccess.make_dir_recursive_absolute(dir)
	var hud := Hud.new()
	add_child(hud)
	hud.visible = false
	var pl := Player.new()
	pl.hand_style = _arg("kol", "tolga")
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, 0)
	var s := Person.new({"coat": Color("2f5a4a"), "pants": Color("2a3a30"), "hat": "turban", "beard": true, "n": 7})
	s.set_meta("gderi_model", _arg("alan", "ismail_hamza"))
	s.set_meta("no_chat", true)
	add_child(s)
	s.global_position = Vector3(0, 0, -float(_arg("uzak", "1.5")))
	for i in 40:
		await get_tree().process_frame
	s.face_toward(pl.global_position)
	pl.face(s.global_position + Vector3(0, 1.5, 0))
	pl.show_remote(true)
	pl.frozen = true
	for i in 60:
		await get_tree().process_frame
	var m: Node3D
	match _arg("esya", "kart"):
		"kart":
			m = Node3D.new()
			Props.box(m, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("fbf8f0"), Vector3(90, 0, 0))
			Props.box(m, Vector3(0.006, 0.055, 0.0035), Vector3(-0.042, 0.0005, 0), Color("b3262d"), Vector3(90, 0, 0))
		"mektup": m = Handover.letter_model()
		"form": m = Handover.form_model()
		_: m = Handover.item_model(_arg("esya"))
	var g = s.get_node_or_null("GDeri")
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	Handover.pass_to(self, pl, s, m, _arg("oku", "0") == "1")
	var n := int(_arg("n", "16"))
	var ara := int(_arg("ara", "8"))
	var ciz := DisplayServer.get_name() != "headless"
	for k in n:
		for z in ara:
			await get_tree().process_frame
		if ciz:
			await RenderingServer.frame_post_draw
		var t := "VER k=%d t=%.2f" % [k, k * ara / 60.0]
		if is_instance_valid(m) and m.is_inside_tree():
			var o := Person._esya_orta(m)
			var bl := Deri.kemik(g, "L_Hand") if g else Vector3.ZERO
			var ds := Deri.kemik(g, "L_Forearm") if g else Vector3.ZERO
			var bu: Vector3 = pl.rig.palm.global_transform * pl.rig.bas_uc() if pl.rig and pl.rig.has_method("bas_uc") else Vector3.ZERO
			t += " alan_el=%.3f veren_parmak=%.3f uzan=%.2f yer=%s kam=%s elp=%s oku=%s" % [o.distance_to(bl), o.distance_to(bu), s._uzan_w,
				o.snapped(Vector3.ONE * 0.01), pl.camera.to_local(o).snapped(Vector3.ONE * 0.01), pl.hand.position.snapped(Vector3.ONE * 0.01), str(s.rig._held_read)]
		print(t)
		if ciz:
			get_tree().paused = true
			var ileri := s.global_basis.z
			var sag := -s.global_basis.x
			var od := s.global_position + Vector3(0, 1.2, 0) + ileri * 0.35
			for aci in _arg("acilar", "ekran,yan,on34").split(","):
				if aci == "ekran":
					pl.camera.current = true
				else:
					cam.current = true
					cam.global_position = {"yan": od + sag * 2.3 + Vector3(0, 0.05, 0), "yan2": od - sag * 2.3, "on34": od + ileri * 1.7 - sag * 1.5 + Vector3(0, 0.15, 0)}.get(aci, od + sag * 2.3)
					cam.look_at(od)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("ver_%s_%02d.jpg" % [aci, k]), 0.9)
			pl.camera.current = true
			get_tree().paused = false
	get_tree().quit()
