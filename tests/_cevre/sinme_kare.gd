extends Node
## Gülle düşünce sinen nişancıların karesi: sindir()in olduğu an, düşen yere yakın en yakın atıcıyı dürbünle çeker (önce/sonra).
##   sahne_kare.sh sinme sinme_kare.tscn --autotest bolum=32o kareler=C:/oyun/kare/sinme
class Gozcu extends Node:
	var yer := ""
	var sv: SubViewport
	var cam: Camera3D
	var kim: Node
	var t := -1.0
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
		var bs := get_tree().current_scene
		var c := get_viewport().get_camera_3d()
		if bs == null or c == null or not "gun_crew" in bs or bs.gun_crew == null or bs.gun_crew.state != "fly" and t < 0.0:
			return
		if kim == null:
			var u0 := INF
			for n in get_tree().get_nodes_in_group("nisanci"):
				if is_instance_valid(n.kisi) and n.kisi.is_visible_in_tree():
					var u: float = n._uzak(bs.gun_crew.target.call())
					if u < u0:
						u0 = u
						kim = n
			if kim == null:
				return
			t = 0.0
			sv.world_3d = get_viewport().find_world_3d()
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		t += dt
		var k: Node3D = kim.kisi
		cam.global_position = k.global_position + Vector3(0, 2.6, 0) + ((bs.player as Node3D).global_position - k.global_position).normalized() * 9.0
		cam.fov = 42.0
		cam.look_at(k.global_position + Vector3(0, 1.0, 0))
		if t > i * 0.6:
			i += 1
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_jpg("%s/t_%02d.jpg" % [yer, i])
			print("SINKARE %d durum=%s is=%s" % [i, kim.durum, kim._rig().activity])
			if i >= 12:
				get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			g.yer = a.substr(8)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter32o.tscn")
