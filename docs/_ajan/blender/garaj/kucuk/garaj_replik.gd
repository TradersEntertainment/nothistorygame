extends Node3D
## garaj_replik.tscn -- out=<dizin> : bölüm 3'ün D3_H_17 anı, oyuncunun gözünden (chapter3.gd: _load_garage + _garage_intro).
## Kişi 640 kare boyunca konuşur (--fixed-fps 60); dört anda yakın (yüz + yaka) ve bir anda tam kare çekilir. ISIK=1: yüzdeki parlaklık dilimleri.

func _ready() -> void:
	var out := "/root/is/lab/r"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var g := Garage.new()
	add_child(g)
	g.spin = 0.3
	g._flicker_t = 1e9
	g.fluoro_light.light_energy = 1.3
	g.fluoro_tube.material_override = Props.mat(Color("e8f4ff"), 2.5)
	var goz := Node3D.new()
	goz.position = Garage.SPAWN_POS + Vector3(0.6, 0, 0.3)
	add_child(goz)
	var h := Hikmet.new()
	h.position = Garage.HIKMET_POS
	add_child(h)
	h.look_target = goz
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.global_position = goz.position + Vector3(0, 1.62, 0)
	c.look_at(Garage.HIKMET_POS + Vector3(0, 1.3, 0))
	c.make_current()
	for i in 12:
		await get_tree().process_frame
	get_viewport().disable_3d = true
	for i in 300:
		await get_tree().process_frame
	h.talking = true
	if h.rig.has_method("_jplan_metin"):
		h.rig.call("_jplan_metin", tr("D3_H_17"), 9.0, "D3_H_17")
	for k in 4:
		get_viewport().disable_3d = true
		for i in 110:
			await get_tree().process_frame
		get_viewport().disable_3d = false
		c.fov = 72.0 if k == 0 else 20.0
		if k == 0:
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out + "/tam.jpg", 0.92)
			c.fov = 20.0
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/yakin%d.png" % [out, k])
		print("KARE replik ", k)
	for l in g.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if li.light_cull_mask & 1:
			print("KARE lamba ", li.name, " golge=", li.shadow_enabled, " guc=%.2f" % li.light_energy)
	get_tree().quit()
