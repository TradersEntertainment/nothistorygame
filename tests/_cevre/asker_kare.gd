extends Node3D
## Asker stüdyosu: Tripo'dan gelen dört askeri silahlarıyla yan yana dizer, önden/yandan/arkadan ve elden kare alır.
## Kullanım: res://tests/_cevre/asker_kare.tscn -- --out=<klasör> [--grup=a|b|c|d]
##   d: --kim=<ad,ad,ad,ad> kadrodan verilen dört kişi, eli boş (durur; yakın plan yüz ve el)
##   a: dördü dik durur (mızrak, mızrak+kalkan, yay, yay) · b: yürüyüş ve iş (nişan, dürtme) · c: kalabalık pişirme (Crowd)

var MODEL := ["biz_mizrakci2", "biz_muhafiz2", "biz_okcu2", "osm_okcu"]
var out := ""
var grup := "a"
const KALKANLI := ["biz_muhafiz2", "biz_muhafiz", "biz_mizrakci", "biz_mizrakci2"]
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--grup="): grup = a.substr(7)
		elif a.begins_with("--kim="): MODEL = Array(a.substr(6).split(","))
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9aa4ac")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d0dc")
	e.ambient_light_energy = 0.55
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 34, 0)
	g.light_energy = 1.25
	g.shadow_enabled = true
	add_child(g)
	Props.solid(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("a89c88"))
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	var k := 0
	for m: String in MODEL:
		var arm: String = ["spear", "spear_shield", "bow", "bow"][k]
		var x := -2.7 + k * 1.8
		if grup == "e":      # kalkan tutan sol el, dört model
			Garrison.man(self, Vector3(x, 0, 0), 0.0, 20 + k, "spear_shield", "", KALKANLI[k]).name = m
		elif grup == "f":      # silahlı kişi konuşurken: 0-1 sohbet, 2-3 replik; mızrak dik kalmalı
			var f := Person.new({"coat": Color("7a5a3a"), "hat": "helm", "mustache": true})
			f.set_meta("gderi_model", KALKANLI[k])
			f.name = m
			f.position = Vector3(x, 0, 0)
			add_child(f)
			f.equip("spear_shield" if k == 3 else "spear")
		elif grup == "d":
			var kisi := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": true})
			kisi.set_meta("gderi_model", m)
			kisi.name = m
			kisi.position = Vector3(x, 0, 0)
			add_child(kisi)
			if m.begins_with("hamal"):
				kisi.carry("sack")
		elif grup == "c":
			for j in 2:
				var mi := MeshInstance3D.new()
				if k == 3:
					mi.mesh = Crowd.ottoman(Color("b3262d"), "turban", "bow", "aim" if j == 1 else "")
				else:
					mi.mesh = Crowd.byzantine(Crowd.BYZ_COATS[[1, 1, 1][k]], arm, "aim" if j == 1 and arm == "bow" else "")
				mi.position = Vector3(x + j * 0.9 - 0.45, 0, 0)
				mi.material_override = Crowd.mat_for(mi.mesh)
				add_child(mi)
		else:
			var p := Garrison.man(self, Vector3(x, 0, 0), 0.0, 20 + k, arm, "", m)
			p.name = m
			if k == 3:
				p.remove_from_group("garrison")
			if grup == "b":
				if arm == "bow":
					p.add_child(preload("res://scripts/npc/archer_loop.gd").new())
				elif k == 0:
					p.add_child(preload("res://scripts/npc/spear_loop.gd").new())
		k += 1
	_cek.call_deferred()


func _bak(at: Vector3, to: Vector3, f: float) -> void:
	cam.fov = f
	cam.look_at_from_position(at, to)


func _kaydet(ad: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, ad], 0.9)
	print("ASKERKARE ", ad)


func _cek() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for i in 60:
		await get_tree().process_frame
	for m: String in MODEL:
		var n := get_node_or_null(NodePath(m))
		var gd = n.get_node_or_null("GDeri") if n else null
		print("ASKER ", m, " gdModel=", gd.ad if gd else "-")
	_bak(Vector3(0, 1.35, 8.2), Vector3(0, 1.05, 0), 34.0)
	await _kaydet(grup + "_on")
	_bak(Vector3(6.4, 1.7, 5.6), Vector3(0, 1.0, 0), 34.0)
	await _kaydet(grup + "_capraz")
	_bak(Vector3(0, 1.35, -8.2), Vector3(0, 1.05, 0), 34.0)
	await _kaydet(grup + "_arka")
	if grup in ["a", "d"]:
		for k in 4:
			var x := -2.7 + k * 1.8
			_bak(Vector3(x + 0.5, 1.45, 2.3), Vector3(x, 1.25, 0), 34.0)
			await _kaydet("%s_yakin%d" % [grup, k])
	elif grup == "e":
		for k in 4:
			var x := -2.7 + k * 1.8 - 0.35
			_bak(Vector3(x + 0.55, 1.25, -1.0), Vector3(x, 0.92, 0.05), 30.0)
			await _kaydet("e_ic%d" % k)
			_bak(Vector3(x - 0.1, 1.15, -1.1), Vector3(x, 0.88, 0.05), 30.0)
			await _kaydet("e_ust%d" % k)
	elif grup == "f":
		for i in 8:
			for k in 4:
				var f := get_node(NodePath(MODEL[k])) as Person
				if k < 2:
					f._chat_t = 4.0
					f.chatting = true
					f._chat_with = get_node(NodePath(MODEL[1 - k])) as Person
				else:
					f.talking = true
			for j in 16:
				await get_tree().process_frame
			_bak(Vector3(1.2, 1.5, 7.6), Vector3(0, 1.1, 0), 34.0)
			await _kaydet("f_an%d" % i)
	elif grup == "b":
		for i in 5:
			for j in 24:
				await get_tree().process_frame
			_bak(Vector3(1.2, 1.5, 7.6), Vector3(0, 1.1, 0), 34.0)
			await _kaydet("b_an%d" % i)
	get_tree().quit()
