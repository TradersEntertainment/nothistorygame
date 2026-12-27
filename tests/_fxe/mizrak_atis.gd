extends Node3D
## W20 FX-E (#6): mizrak_dongu'nun taş atışı (throw: throw_up → throw_down) çeşidi; başsız da çalışır (process_frame).
## Satırlar MIZRAKATIS ...; sonda MIZRAKATIS SONUC en_daci=.. en_dorta=.. en_el_sap=..
## Aşağısı mizrak_dongu'nun açıklaması (W19 FX-C):
## surdaki mızraklının döngüsü (npc/spear_loop.gd) dürtmeye girip dinlenmeye dönerken mızrak ve tutan el tek karede
## atlıyor mu. Kişi Garrison.man gibi (miğferli, biz_mizrakci, "spear"); döngü dürtmeye zorlanır, sonra kendisi "watch"a
## döner. Her fizik karesinde: sapın dikeyden açısı, karede açı değişimi, sapın orta noktasının karede yer değişimi (cm),
## sağ avuç ortasının sap doğrusuna uzaklığı (cm). Kareler: geçişlerin çevresinde.
## godot --path . --rendering-driver opengl3 res://tests/_karakter/mizrak_dongu.tscn -- kareler=<dizin> --gderi=1
## Satırlar: MIZRAKATIS f=.. durum=.. aci=.. daci=.. dorta=.. el_sap=..   ve sonda MIZRAKATIS SONUC en_daci=.. en_dorta=.. en_el_sap=..

var _kam: Camera3D


func _arg(k: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.trim_prefix(k + "=")
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/mizrak_atis")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var d := Person.new({"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true, "n": 1})
	d.set_meta("gderi_tip", "biz_mizrakci")
	d.set_meta("no_talk", true)
	add_child(d)
	d.equip("spear", Color("8a8e96"))
	var dl: Node = preload("res://scripts/npc/spear_loop.gd").new()
	d.add_child(dl)
	for i in 30:
		await get_tree().physics_frame
	# Döngü taş atışına zorlanır (1,3 sn: throw_up 0,6 sn, sonra throw_down), sonra kendisi "watch"a döner
	dl.set("_state", "watch")
	dl.set("_t", 0.0)
	dl.set("_dur", 0.4)
	await get_tree().physics_frame
	dl.set("_state", "throw")
	dl.set("_t", 0.0)
	dl.set("_dur", 1.3)
	d.rig.activity = "throw_up"
	_kam.global_position = d.global_position + d.global_basis.z * 3.0 + d.global_basis.x * 1.6 + Vector3(0, 1.5, 0)
	_kam.look_at(d.global_position + Vector3(0, 1.1, 0), Vector3.UP)
	_kam.current = true
	var onceki_aci := INF
	var onceki_orta := Vector3.INF
	var en_daci := 0.0
	var en_dorta := 0.0
	var en_el := 0.0
	var durum0 := ""
	for f in 150:
		await get_tree().process_frame
		var sp := d.find_child("Spear", true, false) as Node3D
		if sp == null:
			print("MIZRAKATIS mizrak yok")
			break
		var ax := sp.global_basis.y.normalized()
		var aci := rad_to_deg(ax.angle_to(Vector3.UP))
		var orta := sp.global_transform * Vector3(0, 0.9, 0)
		var daci := 0.0 if onceki_aci == INF else absf(aci - onceki_aci)
		var dorta := 0.0 if onceki_orta == Vector3.INF else orta.distance_to(onceki_orta) * 100.0
		onceki_aci = aci
		onceki_orta = orta
		var el_sap := -1.0
		var g := d.get_node_or_null("GDeri")
		if g and g.giyili():
			var av: Array = g.avuc("r")
			var ao: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
			var p0 := sp.global_transform * Vector3(0, -0.4, 0)
			var p1 := sp.global_transform * Vector3(0, 2.2, 0)
			el_sap = ao.distance_to(Geometry3D.get_closest_point_to_segment(ao, p0, p1)) * 100.0
		var durum := str(dl.get("_state"))
		print("MIZRAKATIS f=%d durum=%s is=%s aci=%.1f daci=%.1f dorta=%.1f el_sap=%.1f w=%.2f" % [f, durum, d.rig.activity, aci, daci,
			dorta, el_sap, float(dl.get("_w")) if dl.get("_w") != null else -1.0])
		en_daci = maxf(en_daci, daci)
		en_dorta = maxf(en_dorta, dorta)
		en_el = maxf(en_el, el_sap)
		# Kareler: dürtmenin başı ve sonu çevresinde her iki karede bir
		if durum != durum0:
			print("MIZRAKATIS gecis f=%d %s -> %s" % [f, durum0, durum])
			durum0 = durum
		if DisplayServer.get_name() != "headless" and (f % 4 == 0):
			get_viewport().get_texture().get_image().save_png(dir.path_join("mizrak_atis_%03d.png" % f))
	print("MIZRAKATIS SONUC en_daci=%.1f en_dorta=%.1f en_el_sap=%.1f" % [en_daci, en_dorta, en_el])
	get_tree().quit()
