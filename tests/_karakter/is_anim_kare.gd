extends Node3D
## G25b: işçi modellerinin kendi iş animasyonları (dig, shovel, chop, lift_heavy, sit) zaman dizisi; yandan.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/is_anim_kare.tscn -- kareler=<dizin>

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_karakter25b/kare/is_anim")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var ad := _arg("model", "osmanli_isci")
	var anims := _arg("anim", "dig,shovel,chop,lift_heavy,sit").split(",")
	var modeller: Array = []
	for k in anims.size():
		var m: Node3D = (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate()
		add_child(m)
		m.position = Vector3(k * 2.2, 0, 0)
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		ap.play(anims[k])
		ap.pause()
		modeller.append(ap)
		print("ANIM %s %s uzunluk=%.2f" % [ad, anims[k], ap.current_animation_length])
	for f in 6:
		for k in anims.size():
			var ap: AnimationPlayer = modeller[k]
			ap.seek(ap.current_animation_length * f / 6.0, true)
		await get_tree().process_frame
		await _cek(dir, "%s_t%d" % [ad, f], Vector3(anims.size() * 1.1 - 1.1, 1.3, 7.5), Vector3(anims.size() * 1.1 - 1.1, 0.8, 0))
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
