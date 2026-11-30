extends Node3D
## G-MODEL zemin: kum ovasında yeni modellerle birlikte zemin kareleri (göz hizası, yere yakın, tepeden).
## ZEMIN_DOKU=0 ile eski görünüş. Kullanım: godot --path . --rendering-driver opengl3 --resolution 1920x1080
##   res://tests/_model/zemin_kare.tscn -- kareler=/root/is/zemin/kare_yeni

const Props := preload("res://scripts/level/props.gd")


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/root/is/zemin/kare")
	DirAccess.make_dir_recursive_absolute(dir)
	for d: Array in [["g/ordugah_ornek/cadir_subay", Vector3(-6, 0, -10), 30.0, 7.0], ["g/ordugah_ornek/top_sahra", Vector3(3, 0, -4), -20.0, 2.6],
			["g/seri/cesme", Vector3(0.5, 0, -1.5), 160.0, 2.0]]:
		var n := Props.model(self, d[0], d[1], d[2])
		if n == null:
			continue
		var ab := _kutu(n)
		var o := float(d[3]) / (ab.size.y if String(d[0]).contains("asker") else maxf(ab.size.x, ab.size.z))
		n.scale = Vector3.ONE * o
		ab = _kutu(n)
		n.position.y -= ab.position.y
	var k := Camera3D.new()
	k.fov = 60.0
	add_child(k)
	await _cek(k, dir, "1_goz", Vector3(0, 1.7, 6), Vector3(-1, 1.0, -6))
	await _cek(k, dir, "2_yere_yakin", Vector3(0, 1.1, 2.5), Vector3(0.5, 0.0, -1.0))
	await _cek(k, dir, "3_tepeden", Vector3(8, 18, 16), Vector3(-2, 0, -6))
	print("ZEMINKARE BITTI")
	get_tree().quit(0)


func _cek(k: Camera3D, dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	k.global_position = goz
	k.look_at(hedef, Vector3.UP)
	k.make_current()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


func _kutu(n: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab
