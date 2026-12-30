extends Node
## Asker üstünlüğü karesi: kalkanlı ere karşı dövüşen asker çiftini yandan çeker (tekme kalkanı açar, kalkan kılıcı tutar).
##   sahne_kare.sh ustun ustun_kare.tscn --autotest bolum=26 kareler=C:/oyun/kare/ustun
class Gozcu extends Node:
	const EN_COK := 4
	const KARE := 6
	var yer := ""
	var sv: SubViewport
	var cam: Camera3D
	var a: Duelist
	var b: Duelist
	var t := 0.0
	var i := 0
	var cift := 0
	var say := {}
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		sv = SubViewport.new()
		sv.size = Vector2i(720, 405)
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(sv)
		cam = Camera3D.new()
		cam.fov = 45.0
		sv.add_child(cam)
		say = Duelist.ustun.duplicate()
	func _process(dt: float) -> void:
		if get_tree().current_scene == null or cift >= EN_COK:
			return
		if a == null:
			for d in get_tree().current_scene.find_children("*", "Node3D", true, false):
				if d is Duelist and d.alive() and d.target is Duelist and is_instance_valid(d.target) and d.target.kalkanli() \
						and d.global_position.distance_to(d.target.global_position) < 3.2 \
						and (d.state == Duelist.St.KICK or (cift < 2 and d.state == Duelist.St.WINDUP and d.target.state == Duelist.St.IDLE)):
					a = d
					b = d.target
					i = 0
					t = 0.0
					sv.world_3d = get_viewport().find_world_3d()
					sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
					print("USTUNKARE cift=%d takim=%d->%d durum=%d" % [cift, a.team, b.team, a.state])
					break
			return
		if not is_instance_valid(a) or not is_instance_valid(b):
			a = null
			return
		var o := (a.global_position + b.global_position) * 0.5
		var y := (b.global_position - a.global_position).cross(Vector3.UP).normalized()
		cam.global_position = o + y * 3.6 + Vector3(0, 1.7, 0)
		cam.look_at(o + Vector3(0, 1.0, 0))
		t += dt
		if t > i * 0.22 + 0.05:
			var n := i
			i += 1
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_jpg("%s/t_%02d.jpg" % [yer, cift * KARE + n + 1])
			if n == KARE - 1:
				print("USTUNKARE bitti kalkan=%d tekme=%d" % [Duelist.ustun["kalkan"] - say["kalkan"], Duelist.ustun["tekme"] - say["tekme"]])
				a = null
				cift += 1
				if cift >= EN_COK:
					get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	var bl := "26"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("kareler="):
			g.yer = s.substr(8)
		if s.begins_with("bolum="):
			bl = s.substr(6)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % bl)
