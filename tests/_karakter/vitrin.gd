extends Node3D
## G25 vitrin: kadro modeli giyen kişiler (adlı + genel tip + işler) kum ovasında; önce/sonra kareleri.
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/vitrin.tscn --
##   kareler=docs/_kanit_karakter25/kare/vitrin [--gderi=0] [sahne=dizi|is|yuru]

const Props := preload("res://scripts/level/props.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_karakter25/kare/vitrin")
	DirAccess.make_dir_recursive_absolute(dir)
	var on := "sonra" if GDeri.acik() else "once"
	_kam = Camera3D.new()
	_kam.fov = 45.0
	add_child(_kam)
	var sahne := _arg("sahne", "dizi")
	if sahne == "dizi":
		var kisiler := _dizi()
		for i in 20:
			await get_tree().process_frame
		await _cek(dir, "dizi_goz_%s" % on, Vector3(0, 1.5, 9.5), Vector3(0, 1.0, 0))
		for k in kisiler.size():
			var n: Node3D = kisiler[k]
			var c := n.global_position + Vector3(0, 1.45, 0)
			await _cek(dir, "yakin_%02d_%s_%s" % [k, n.get_meta("vitrin", ""), on], c + Vector3(0.25, 0.05, 1.7), c)
	elif sahne == "is":
		var kisiler := _isler()
		for i in 40:
			await get_tree().process_frame
		for n: Node3D in kisiler:
			var g := n.get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			for yan in ["l", "r"]:
				var el: Node3D = g.rig.elbow_l if yan == "l" else g.rig.elbow_r
				var h: Vector3 = el.global_transform * (el.get_meta("hand") as Vector3)
				var m: Vector3 = g.el_konumu(yan)
				print("ELDBG %s %s katman=%d hedef=%s model=%s fark=%.3f" % [n.get_meta("vitrin"), yan, g.katman(), h, m, h.distance_to(m)])
		await _cek(dir, "is_goz_%s" % on, Vector3(0, 1.6, 7.5), Vector3(0, 0.8, 0))
		await _cek(dir, "is_yan_%s" % on, Vector3(6.5, 1.6, 4.0), Vector3(0, 0.8, 0))
		for k in kisiler.size():
			var n: Node3D = kisiler[k]
			var c := n.global_position + Vector3(0, 1.0, 0)
			await _cek(dir, "is_%02d_%s_%s" % [k, n.get_meta("vitrin", ""), on], c + Vector3(1.4, 0.4, 2.2), c)
	elif sahne == "jest":
		# Tween'li tepkiler (Rig.emote: pivotlar Rig.update'ten SONRA tween'le yazılır) ve konuşma: aktarım kare sonunda
		var kisiler: Array = []
		var x := -3.0
		for e in ["surprise", "wave", "facepalm", "shrug", "cheer"]:
			var p: Node3D = Soldier.new(Color("b3262d"), "stand", "bork") if e in ["cheer", "shrug"] else Person.new({"hat": "helm", "coat": Color("6a4030")})
			_koy(p, x, 0.0, e)
			kisiler.append(p)
			x += 1.5
		for i in 30:
			await get_tree().process_frame
		print("JEST kuruldu")
		for k in kisiler.size():
			kisiler[k].emote(["surprise", "wave", "facepalm", "shrug", "cheer"][k])
		print("JEST emote verildi")
		for i in 9:
			await get_tree().process_frame
		await _cek(dir, "jest_goz_%s" % on, Vector3(0, 1.5, 6.5), Vector3(0, 1.1, 0))
	elif sahne == "yuru":
		var p := Person.new({"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a"), "robe": Color("5a2a6a")})
		p.set_meta("spk", "SPK_EMPEROR")
		add_child(p)
		p.position = Vector3(-4, 0, 0)
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		add_child(s)
		s.position = Vector3(-4, 0, 2)
		for i in 10:
			await get_tree().process_frame
		var tw := create_tween()
		tw.tween_property(p, "position:x", 6.0, 10.0 / 1.0)
		var tw2 := create_tween()
		tw2.tween_property(s, "position:x", 6.0, 10.0 / 2.4)
		for f in 8:
			for i in 6:
				await get_tree().process_frame
			await _cek(dir, "yuru_%d_%s" % [f, on], p.global_position + Vector3(0.5, 1.0, 4.5), p.global_position + Vector3(0, 0.8, 0))
	print("VITRIN BITTI")
	get_tree().quit()


func _koy(n: Node3D, x: float, z: float, ad: String) -> Node3D:
	n.set_meta("vitrin", ad)
	add_child(n)
	n.position = Vector3(x, 0, z)
	return n


func _dizi() -> Array:
	var l: Array = []
	var x := -6.0
	var tanim := [
		["imparator", {"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a"), "robe": Color("5a2a6a"), "beard": true}, "SPK_EMPEROR"],
		["giustiniani", {"face": "giustiniani", "hat": "condottiero", "coat": Color("8a8f96")}, "SPK_GIUST"],
		["urban", {"face": "urban", "coat": Color("6a4a2a"), "apron": Color("3a2a1c"), "beard": true}, "SPK_URBAN"],
		["lutfi", {"face": "lutfi", "hat": "turban", "coat": Color("7fa0c8"), "robe": Color("7fa0c8")}, "SPK_LUTFI"],
		["tolga", {"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez", "skin": Color("e6ad88")}, "SPK_TOLGA"],
		["nihat", {"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true}, "SPK_NIHAT"],
		["halil", {"face": "candarli", "hat": "vizier", "coat": Color("7a2020"), "robe": Color("7a2020"), "beard": true}, "SPK_HALIL"],
		["isidoros", {"face": "cardinal", "hat": "galero", "coat": Color("a02020"), "robe": Color("a02020"), "beard": true}, "SPK_ISIDORE"],
		["notaras", {"hat": "skiadion", "coat": Color("2a3a6a"), "robe": Color("2a3a6a"), "beard": true}, "SPK_NOTARAS"],
		["zaganos", {"hat": "turban", "coat": Color("2a4a8a"), "beard": true}, "SPK_ZAGANOS"],
	]
	for t: Array in tanim:
		var p := Person.new(t[1])
		p.set_meta("spk", t[2])
		l.append(_koy(p, x, 0.0, t[0]))
		x += 1.2
	for h in [["yeniceri", "bork"], ["azap_s", "azap"], ["sipahi", "helmet"], ["biz_s", "helm"]]:
		l.append(_koy(Soldier.new(Color("b3262d") if h[1] != "helm" else Color("6a4030"), "stand", h[1]), x, 0.0, h[0]))
		x += 1.2
	return l


func _isler() -> Array:
	var l: Array = []
	var a := Soldier.new(Color("b3262d"), "stand", "bork")
	_koy(a, -3.0, 0.0, "kazma")
	a.give_tool("shovel")
	l.append(a)
	var b := Person.new({"hat": "bork", "coat": Color("b3262d")})
	_koy(b, -1.5, 0.0, "tasima")
	b.carry("crate")
	l.append(b)
	var c := Person.new({"hat": "helm", "coat": Color("6a4030")})
	_koy(c, 0.0, 0.0, "mizrak")
	c.equip("spear_shield")
	l.append(c)
	var d := Person.new({"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a"), "robe": Color("5a2a6a")})
	d.set_meta("spk", "SPK_EMPEROR")
	_koy(d, 1.5, 0.0, "oturan")
	d.set_activity("sit")
	l.append(d)
	var e := Person.new({"face": "urban", "coat": Color("6a4a2a"), "apron": Color("3a2a1c")})
	e.set_meta("spk", "SPK_URBAN")
	_koy(e, 3.0, 0.0, "cekic")
	e.give_tool("hammer")
	l.append(e)
	var f := Person.new({"face": "lutfi", "hat": "turban", "coat": Color("7fa0c8"), "robe": Color("7fa0c8")})
	f.set_meta("spk", "SPK_LUTFI")
	_koy(f, 4.5, 0.0, "konusan")
	f.talking = true
	l.append(f)
	return l


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(ad + ".png"))
