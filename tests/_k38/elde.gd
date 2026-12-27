extends Node3D
## G38 B: eşya kişinin elinde. kisi=<model>|<iş> (virgüllü); iş: alet:shovel, giy:lamp, fig:shk, sol/sağ el seçimi oyunla aynı.
## Her kişi iki kare: ön 3/4 gövde, eşya eline yakın. cik=<jpg>  GDERI_ESYA380=1: önce
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var isler := _arg("kisi").split(",")
	var ks: Array = []
	for i in isler.size():
		var q := isler[i].split("|")
		var w := q[1].split(":")
		var p: Node3D
		if w[0] == "fig":
			for f in load("res://scripts/level/bureau.gd")._FG:
				if f[0] == w[1]:
					p = Person.new(f[4])
					p.set_meta("spk", f[1])
		elif w[0] == "asker":
			p = Soldier.new()
		else:
			p = Person.new({"coat": Color("6a5a4a")})
			p.set_meta("gderi_model", q[0])
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)
		add_child(p)
		p.position = Vector3(i * 4.0, 0, 0)
		match w[0]:
			"alet": Items.attach_tool(p, w[1], {"phase": 0.3})
			"giy", "asker": p.equip(w[1])
			"fig": FigCostume.dress(w[1], p)
			"tut": p.rig.hold_item({"kart": Handover.card_model.bind("sigorta"), "form": Handover.form_model, "mektup": Handover.letter_model, "tabak": Handover.tea_glass}[w[1]].call(), w.size() > 2 and w[2] == "oku", false)
			"dav": DrumBeat.attach(p, Color("c8a070"), false)
			"is": p.set_activity(w[1])
		if w.size() > 2 and w[0] != "tut":
			p.set_activity(w[2])
		ks.append(p)
	var kare := int(_arg("bekle", "70"))
	get_viewport().disable_3d = true
	for i in kare:
		await get_tree().process_frame
	for i in ks.size():
		var w := isler[i].split("|")[1].split(":")
		if w[0] == "han":
			ks[i].rig.emote(w[1])
	for i in int(_arg("bekle2", "12")):
		await get_tree().process_frame
	get_viewport().disable_3d = false
	get_window().size = Vector2i(420, 560)
	var gen := 250
	var yuk := 333
	var sut := mini(ks.size(), 6)
	var atl := Image.create(gen * sut, yuk * 2 * ((ks.size() + sut - 1) / sut), false, Image.FORMAT_RGB8)
	for i in ks.size():
		var p: Node3D = ks[i]
		var es: Node3D = null
		for c in p.find_children("*", "Node3D", true, false):
			if c.has_meta("esya_tur") or c.has_meta("tool_kind"):
				es = c
		var g = p.get_node_or_null("GDeri")
		var y := "R_"
		if es != null and p.get("rig") != null and p.rig.elbow_l != null and p.rig.elbow_l.is_ancestor_of(es):
			y = "L_"
		var el := p.global_position + Vector3(0, 1.0, 0.3)
		if g != null and g.skel != null:
			var a: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone(y + "Middle1")).origin
			var b: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(g.skel.find_bone(("L_" if y == "R_" else "R_") + "Middle1")).origin
			el = a
			if es != null and es.global_position.distance_to(b) < es.global_position.distance_to(a):
				el = b
		for k in 2:
			if k == 0:
				kam.fov = 34.0
				kam.position = p.global_position + Vector3(2.0 * float(_arg("yan", "1")), 1.5, 3.4)
				kam.look_at(p.global_position + Vector3(0, 0.95, 0.1))
			else:
				kam.fov = 26.0
				kam.position = el + Vector3((0.75 if el.x > p.global_position.x else -0.75) * float(_arg("yan", "1")), 0.25, 1.15)
				kam.look_at(el)
			for j in 2:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h := mini(im.get_height(), int(im.get_width() * yuk / float(gen)))
			var w2 := int(h * gen / float(yuk))
			im = im.get_region(Rect2i((im.get_width() - w2) / 2, (im.get_height() - h) / 2, w2, h))
			im.resize(gen, yuk, Image.INTERPOLATE_LANCZOS)
			atl.blit_rect(im, Rect2i(0, 0, gen, yuk), Vector2i((i % sut) * gen, (i / sut) * yuk * 2 + k * yuk))
	atl.save_jpg(_arg("cik", "/tmp/elde.jpg"), 0.9)
	get_tree().quit()
