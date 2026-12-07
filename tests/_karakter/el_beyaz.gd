extends Node3D
## Beyaz el kökü: gurani modeli, değnekli (r) ve değneksiz; el yakın planı (a) olduğu gibi (b) güneş kapalı (c) eldeki
## model dışı ağlar gizli. Ayrıca elin çevresindeki görünür ağları basar.
const GDeri := preload("res://scripts/npc/g_deri.gd")
var kok: Node3D
var kam: Camera3D
var gunes: DirectionalLight3D

func _ready() -> void:
	calistir.call_deferred()

func _cek(ad: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/root/is/m17/elb/%s.png" % ad)

func calistir() -> void:
	await get_tree().process_frame
	GameState.autotest = true
	kok = Node3D.new()
	add_child(kok)
	print("ELB basla")
	KumOva.kur(kok)
	print("ELB ova")
	for c in kok.find_children("*", "DirectionalLight3D", true, false):
		gunes = c
	var kisiler := []
	for i in 2:
		var p := Person.new({"coat": Color("1a1a1e"), "robe": Color("1a1a1e"), "hat": "turban", "beard": true})
		p.set_meta("spk", "SPK_GURANI")
		kok.add_child(p)
		p.position = Vector3(i * 3.0, 0, 0)
		if i == 0:
			p.call("equip", "rod")
		kisiler.append(p)
	kam = Camera3D.new()
	kam.fov = 35.0
	kok.add_child(kam)
	for i in 90:
		await get_tree().process_frame
	for i in 2:
		var p: Node3D = kisiler[i]
		var g = p.get_node_or_null("GDeri")
		var adlar := []
		for c in p.get_children():
			adlar.append(str(c.name))
		print("ELB cocuklar=%s gderi_acik=%s kapali=%s" % [str(adlar), str(GDeri.acik()), str(GDeri.kapali)])
		print("ELB kisi=%d gderi=%s giyili=%s" % [i, str(g != null), str(g.giyili() if g else false)])
		if g == null:
			continue
		var el: Vector3 = g.el_konumu("r")
		print("ELB el_r=%s" % str(el))
		for m in p.find_children("*", "GeometryInstance3D", true, false):
			var gi := m as GeometryInstance3D
			if not gi.is_visible_in_tree():
				continue
			var d := gi.global_position.distance_to(el)
			if d < 0.35:
				var yol := str(p.get_path_to(gi))
				print("ELB yakin kisi=%d d=%.3f sinif=%s layers=%d yol=%s" % [i, d, gi.get_class(), gi.layers, yol.substr(maxi(0, yol.length() - 90))])
		var ileri: Vector3 = p.global_basis.z
		kam.look_at_from_position(el + ileri * 0.55 + Vector3(0.15, 0.12, 0), el, Vector3.UP)
		await _cek("k%d_a_normal" % i)
		if gunes:
			gunes.visible = false
			await _cek("k%d_b_gunessiz" % i)
			gunes.visible = true
		var gizlenen := []
		for m in p.find_children("*", "GeometryInstance3D", true, false):
			var gi := m as GeometryInstance3D
			if gi.is_visible_in_tree() and not g.is_ancestor_of(gi) and gi.global_position.distance_to(el) < 0.35:
				gi.visible = false
				gizlenen.append(gi)
		print("ELB gizlenen=%d" % gizlenen.size())
		await _cek("k%d_c_modeldisi_gizli" % i)
		for gi in gizlenen:
			gi.visible = true
	get_tree().quit()
