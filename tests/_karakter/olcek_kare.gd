extends Node3D
## G27 Faz 0 boy/en kareleri: Nihat (Büro), yeniçeri sırası, Bizans mızrakçıları, Galata kalabalığı; her grup bir eski bebeğin
## (gderi_yok) ve bir kapının (HalicKit.door, 2,2 m) yanında; göz hizasından (1,6 m) 3 m'den ve 3/4 açıdan.
## Önce (G25b ölçeği): GDERI_OLCEK0=1. Sonra: yeni boy ve en.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/olcek_kare.tscn --
##   kareler=<dizin> --gderi=1 [ek=once|sonra]
## Satır: OLCEKKARE kisi=<ad> model=<model> olcek=<olcek> tepe_model=<m> tepe_bebek=<m> omuz=<m>

const GDeri := preload("res://scripts/npc/g_deri.gd")
const HalicKit := preload("res://scripts/world/ist/halic_kit.gd")

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _kisi(tur: String, i: int, bebek: bool) -> Node3D:
	var n: Node3D
	match tur:
		"nihat":
			n = Person.new({"face": "nihat", "hat": "fedora", "coat": Color("4a4a52")})
			n.set_meta("spk", "SPK_NIHAT")
		"yeniceri":
			n = Soldier.new(Crowd.OTT_COATS[i % 6], "stand", "bork")
		"mizrakci":
			n = Soldier.new(Color("6a4030"), "stand", "helm")
		"galata":
			n = Person.new({"hat": ["plume", "berretta", "", "helm"][i % 4], "coat": [Color("7a2a2a"), Color("2a4a6a"), Color("5a5a3a"), Color("6a6a70")][i % 4]})
			n.set_meta("gderi_tip", "latin_sivil")
	if bebek:
		n.set_meta("gderi_yok", true)
	return n


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_aa27/kare/faz0")
	DirAccess.make_dir_recursive_absolute(dir)
	var ek := _arg("ek", "once" if OS.has_environment("GDERI_OLCEK0") else "sonra")
	_kam = Camera3D.new()
	_kam.fov = 50.0
	add_child(_kam)
	var gruplar := {"nihat": 1, "yeniceri": 4, "mizrakci": 3, "galata": 4}
	var x0 := 0.0
	var merkez := {}
	var kisiler: Array = []
	for g: String in gruplar:
		var say: int = gruplar[g]
		var kapi := Node3D.new()
		add_child(kapi)
		HalicKit.door(kapi, Vector3(x0 - 1.4, 0, -0.6), 1.0)
		var bb := _kisi(g, 0, true)
		add_child(bb)
		bb.position = Vector3(x0 - 0.2, 0, 0)
		for i in say:
			var n := _kisi(g, i, false)
			add_child(n)
			n.position = Vector3(x0 + 0.7 + i * 0.75, 0, 0)
			if g == "mizrakci":
				n.equip("spear")
			kisiler.append([g, n, bb])
		if g == "mizrakci":
			bb.equip("spear")
		merkez[g] = x0 + 0.35 * say - 0.4
		x0 += 3.0 + say * 0.75 + 2.5
	for i in 30:
		await get_tree().process_frame
	for e: Array in kisiler:
		var n: Node3D = e[1]
		var bb: Node3D = e[2]
		var gd := n.get_node_or_null("GDeri")
		if gd == null or not gd.giyili():
			print("OLCEKKARE kisi=%s model=YOK" % e[0])
			continue
		var o: Dictionary = GDeri.model_olcu(gd.skel, gd.ad)
		var sc: float = gd.olcek * n.scale.x
		var r: Rig = bb.get("rig")
		print("OLCEKKARE kisi=%s model=%s olcek=%.3f tepe_model=%.3f tepe_bebek=%.3f omuz_model=%.3f omuz_bebek=%.3f" % [e[0], gd.ad,
			gd.olcek, gd.model.position.y + (o["tepe_kafa"] as float) * sc, r.head.position.y + 0.2 * 1.06,
			(o["omuz"] as float) * sc * gd.en_carpan(), absf(r.arm_l.position.x - r.arm_r.position.x)])
	for g: String in merkez:
		var x: float = merkez[g]
		await _cek(dir, "olcek_%s_goz3m_%s" % [g, ek], Vector3(x, 1.6, 3.6), Vector3(x, 1.1, 0))
		await _cek(dir, "olcek_%s_capraz_%s" % [g, ek], Vector3(x + 2.6, 1.6, 2.6), Vector3(x, 1.0, 0))
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 4:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
