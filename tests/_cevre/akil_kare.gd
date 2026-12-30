extends Node
## Asker aklı karesi: bölümü botla açar, bir nişancı oyuncuyu fark edince oyuncunun gözünden (dürbünle) o askeri çeker.
##   sahne_kare.sh akil akil_kare.tscn --autotest bolum=32o kareler=C:/oyun/kare/akil
class Gozcu extends Node:
	var yer := ""
	var sv: SubViewport
	var cam: Camera3D
	var kim: Node
	var t := 0.0
	var i := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		sv = SubViewport.new()
		sv.size = Vector2i(960, 540)
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(sv)
		cam = Camera3D.new()
		sv.add_child(cam)
	func _process(dt: float) -> void:
		var pl: Node3D = null
		if kim == null or not is_instance_valid(kim):
			kim = null
			for n in get_tree().get_nodes_in_group("nisanci"):
				if n.pay > 0.0 and n._fark > 0.15 and n._fark < 1.0 and n._goruyor:
					kim = n
					t = 0.0
					break
			if kim == null:
				return
			sv.world_3d = get_viewport().find_world_3d()
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		pl = kim.oyuncu
		var c := get_viewport().get_camera_3d()
		if c == null or kim.kisi == null:
			return
		cam.global_position = c.global_position
		cam.fov = 3.2
		cam.look_at(kim.kisi.global_position + Vector3(0, 1.55, 0))
		t += dt
		if t > i * 0.6 + 0.1:
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_jpg("%s/d_%02d.jpg" % [yer, i])
			if i % 4 == 0:
				get_viewport().get_texture().get_image().save_jpg("%s/o_%02d.jpg" % [yer, i])
			print("AKILKARE %d fark=%.2f goruyor=%s ara=%.1f durum=%s silah=%s aci=%.0f" % [i, kim._fark, kim._goruyor, kim._ara_t, kim.durum, kim.silah,
				rad_to_deg(angle_difference(kim.kisi.global_rotation.y, atan2(pl.global_position.x - kim.kisi.global_position.x, pl.global_position.z - kim.kisi.global_position.z)))])
			i += 1
			if i >= 24:
				get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	var b := "32o"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			g.yer = a.substr(8)
		if a.begins_with("bolum="):
			b = a.substr(6)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % b)
