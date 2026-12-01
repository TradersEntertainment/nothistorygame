extends Node3D
## G25b poz kareleri: canlı kişide (GDeri katman 2) oturma/çömelme/uzanma işleri; önden ve yandan, önce/sonra.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/poz_kare.tscn --
##   kareler=<dizin> [--gderi=1] [isler=sit_ground,crouch,...]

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
	var dir := _arg("kareler", "docs/_kanit_karakter25b/kare/poz")
	DirAccess.make_dir_recursive_absolute(dir)
	var on := "sonra" if GDeri.acik() else "once"
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var isler := _arg("isler", "sit_ground,crouch,kneel,doze,sit,read_ground,write").split(",")
	var kisiler: Array = []
	for k in isler.size():
		var s := Soldier.new(Crowd.OTT_COATS[k % 6], "stand", "bork")
		add_child(s)
		s.position = Vector3(k * 2.5, 0, 0)
		var p := Person.new({"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a"), "robe": Color("5a2a6a")})
		p.set_meta("spk", "SPK_EMPEROR")
		add_child(p)
		p.position = Vector3(k * 2.5, 0, 3.0)
		kisiler.append([s, p])
	for i in 5:
		await get_tree().process_frame
	for k in isler.size():
		for n: Node3D in kisiler[k]:
			if n.has_method("set_activity"):
				n.set_activity(isler[k])
			else:
				(n.get("rig") as Rig).activity = isler[k]
	for i in 60:
		await get_tree().process_frame
	for k in isler.size():
		for n: Node3D in kisiler[k]:
			var g := n.get_node_or_null("GDeri")
			if g and g.giyili():
				var hip: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(g._hip_i).origin
				print("POZ %s %s body_y=%.3f kalca_m=%.3f kalca_r=%.3f olcek=%.3f model_y=%.3f hip_y=%.3f ayak_l=%s ayak_r=%s" % [isler[k], g.ad,
					g.rig.body.position.y, g._kalca_m * g.olcek, g._kalca_r, g.olcek, g.model.position.y, hip.y,
					str(g.ayak_konumu("l").snapped(Vector3.ONE * 0.01)), str(g.ayak_konumu("r").snapped(Vector3.ONE * 0.01))])
		var x := k * 2.5
		await _cek(dir, "poz_%s_on_%s" % [isler[k], on], Vector3(x, 1.1, 6.6), Vector3(x, 0.5, 1.5))
		await _cek(dir, "poz_%s_yan_%s" % [isler[k], on], Vector3(x + 4.2, 0.9, 1.5), Vector3(x, 0.45, 1.5))
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
