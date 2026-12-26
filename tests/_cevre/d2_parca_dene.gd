extends Node3D
## DUVAR2: 43o'da Urban'ın kazandan çıkardığı parça elde dik ve görünür mü (sayıyla). bassiz.sh ile koşar


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 3.2)
	cam.make_current()
	var ch = load("res://scripts/chapter43o.gd").new()
	for tur in 2:
		var u := Person.new(PortraitLooks.LOOKS["SPK_URBAN"])
		add_child(u)
		u.position = Vector3(0, 0, 0)
		for i in 40:
			await get_tree().process_frame
		if tur == 1:
			u.give_tool("ladle", {"aim": Vector3(0.6, 1.2, 0.4), "aim_world": true})
			await get_tree().create_timer(1.5).timeout
			u.set_activity("")
		var p: Node3D = ch._erimis_parca()
		u.hold_item(p, false, false)
		for k in 6:
			await get_tree().create_timer(0.5).timeout
			if k == 2:
				u.talking = true
			_yaz(u, p, "tur%d t%.1f" % [tur, 0.5 * (k + 1)])
		u.queue_free()
		await get_tree().process_frame
	ch.free()
	get_tree().quit()


func _yaz(u: Person, p: Node3D, ad: String) -> void:
	var r = u.rig
	var gd := u.get_node_or_null("GDeri")
	var av = gd.avuc("r") if gd != null and gd.has_method("avuc") else []
	var uc: Vector3 = p.global_transform * Vector3(0.05, 0.25, 0.012)
	var bas: Vector3 = r.head.global_position if r.head else Vector3.ZERO
	print("PARCA ", ad, " lock=", r.lock, " govde=", r.emote_govde, " dik=%.2f" % r._held_dik, " giyili=", gd != null and gd.giyili(),
		" sap=", p.global_position.snapped(Vector3.ONE * 0.01), " motor=", uc.snapped(Vector3.ONE * 0.01), " yukari=", p.global_basis.y.snapped(Vector3.ONE * 0.01),
		" avuc=", av, " bas=", bas.snapped(Vector3.ONE * 0.01))
