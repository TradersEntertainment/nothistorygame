extends Node3D
## 0.99.144 tanı: modelin bağ (dinlenme) pozunda bilek ve manşet; GDeri yok, GLB olduğu gibi. Bileğin dört yanından yakın.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1200x900 res://tests/_karakter/dinlenme_bilek.tscn --
##   kareler=<dizin> [model=nihat2]

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/dinlenme_bilek")
	DirAccess.make_dir_recursive_absolute(dir)
	var ad := _arg("model", "nihat2")
	var sc := load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
	var m := sc.instantiate() as Node3D
	add_child(m)
	m.position = Vector3(0, 0, 0)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	for c in m.find_children("*", "AnimationPlayer", true, false):
		(c as AnimationPlayer).stop()
	sk.reset_bone_poses()
	_kam = Camera3D.new()
	_kam.near = 0.01
	add_child(_kam)
	for i in 4:
		await get_tree().process_frame
	for y in ["L_", "R_"]:
		var h := sk.find_bone(y + "Hand")
		var f := sk.find_bone(y + "Forearm")
		var hw := sk.global_transform * sk.get_bone_global_pose(h).origin
		var fw := sk.global_transform * sk.get_bone_global_pose(f).origin
		var ax := (hw - fw).normalized()
		var L := hw.distance_to(fw)
		var yan := ax.cross(Vector3.UP).normalized()
		if yan.length() < 0.1:
			yan = Vector3.FORWARD
		var ust := yan.cross(ax).normalized()
		var hedef := hw - ax * L * 0.05
		for i in 8:
			var d := ust.rotated(ax, TAU * i / 8.0)
			await _cek(dir, "%s_%s_%d" % [ad, y.trim_suffix("_"), i], hedef + (d - ax * 0.15).normalized() * L * 1.1, hedef)
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.fov = 40.0
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP if absf((hedef - goz).normalized().y) < 0.95 else Vector3.FORWARD)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
