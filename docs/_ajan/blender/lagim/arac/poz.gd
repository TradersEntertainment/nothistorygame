extends SceneTree
var kam: Camera3D
func _initialize() -> void:
	var kok := Node3D.new()
	root.add_child(kok)
	root.size = Vector2i(1920, 1080)
	await process_frame
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.35, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.7)
	we.environment = e
	kok.add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-45, 30, 0)
	kok.add_child(g)
	kam = Camera3D.new()
	kok.add_child(kam)
	kam.position = Vector3(0, 1.4, 9.5)
	kam.fov = 42
	kam.make_current()
	var l: Array = OS.get_cmdline_user_args()[1].split(",")
	for i in l.size():
		var pr := {"coat": Color("7a6a58"), "pants": Color("3a3028"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")}
		var ad: String = l[i]
		if ad.begins_with("d:"):
			pr = {"coat": Color("6a5a48"), "pants": Color("3a3028"), "hat": "none", "beard": true, "mustache": true, "apron": Color("4a3a2a"), "skin": Color("d9a07a")}
			ad = ad.substr(2)
		if ad.begins_with("g:"):
			pr = {"coat": Color("5a5a62"), "pants": Color("3a3a40"), "hat": "none", "beard": true, "hair": Color("8a5a2a")}
		var P: Script = load("res://scripts/npc/person.gd")
		var p: Node3D = P.new(pr)
		if (l[i] as String).begins_with("d:"):
			p.set_meta("spk", "SPK_MINER")
		if ad.begins_with("g:"):
			p.set_meta("spk", "SPK_GRANT")
			ad = ad.substr(2)
		kok.add_child(p)
		p.position = Vector3(-5.0 + 10.0 * i / maxf(1.0, l.size() - 1), 0, 0)
		if ad.begins_with("e:"):
			p.call("equip", ad.substr(2))
		elif ad.begins_with("t:"):
			p.call("give_tool", ad.substr(2), {"activity": "hands_behind"} if ad.length() > 20 else {})
		elif ad != "-":
			p.call("set_activity", ad)
	for q in kok.get_children():
		if "look_target" in q:
			q.look_target = kam
	for i in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
