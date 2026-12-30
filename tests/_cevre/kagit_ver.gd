extends Node
## Oyuncu elindeki kâğıdı Nihat'a geri verir (17, Handover.pass_to): şerit kareler ve el-bilek, el-kâğıt uzaklığı.
##   sahne_kare.sh kagit kagit_ver.tscn kareler=C:/oyun/kare/kagit [uzak=1.3]      ekransız ölçü: bassiz.sh
class Goz extends Node:
	var yer := ""
	var uzak := 1.3
	var t := 0.0
	var ok := false
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _g(p: Node) -> Node:
		return p.get_node_or_null("GDeri")
	func _satir(ad: String, p: Node3D, m: Node3D, i: int) -> void:
		var g := _g(p)
		if g == null or g.skel == null:
			return
		var s := "KAGIT %s %02d uzan=%.2f" % [ad, i, float(p.get("_uzan_w"))]
		var sk: Skeleton3D = g.skel
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var k: Array = z["kem"]
			var o: Array[Vector3] = []
			for j in 3:
				o.append(sk.global_transform * sk.get_bone_global_pose(k[j]).origin)
			var q := sk.get_bone_pose_rotation(k[2]).angle_to(sk.get_bone_rest(k[2]).basis.get_rotation_quaternion())
			s += " | %s ust=%.3f on=%.3f bilek=%.0f y=%.2f kagit=%.3f" % [z["yan"], o[0].distance_to(o[1]), o[1].distance_to(o[2]), rad_to_deg(q), o[2].y - p.global_position.y,
				o[2].distance_to(m.global_position) if is_instance_valid(m) and m.is_inside_tree() else -1.0]
		print(s)
	func _process(d: float) -> void:
		var b := get_tree().current_scene
		if ok or b == null or b.get("nihat") == null or b.get("player") == null:
			return
		t += minf(d, 0.1)
		if t < 6.0:
			return
		ok = true
		var n: Node3D = b.nihat
		var pl = b.player
		for tur in 2:
			if n.has_method("release_item"):
				n.release_item()
			var on: Vector3 = n.global_basis.z
			pl.global_position = n.global_position + on * uzak
			pl.face(n.global_position + Vector3(0, 1.35, 0))
			pl.frozen = true
			b.hud.set_fade(0.0)
			var cam: Camera3D = null
			if tur == 1:
				cam = Camera3D.new()
				b.add_child(cam)
				cam.global_position = n.global_position + on * 0.6 + n.global_basis.x * 1.7 + Vector3(0, 1.45, 0)
				cam.look_at(n.global_position + on * 0.45 + Vector3(0, 1.2, 0))
				cam.fov = 48.0
				cam.current = true
			await get_tree().create_timer(1.0, true).timeout
			var m := Handover.form_model()
			var bitti := [false]
			var f := func() -> void:
				await Handover.pass_to(b, pl, n, m, true)
				bitti[0] = true
			f.call()
			for i in 26:
				await get_tree().create_timer(0.09, true).timeout
				_satir("t%d" % tur, n, m, i)
				if yer != "":
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im.resize(960, 540)
					im.save_jpg("%s/t%d_%02d.jpg" % [yer, tur, i])
			print("KAGIT tur%d bitti=%s" % [tur, bitti[0]])
			await get_tree().create_timer(1.0, true).timeout
		get_tree().quit()

func _ready() -> void:
	var g := Goz.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("kareler="):
			g.yer = s.substr(8)
			DirAccess.make_dir_recursive_absolute(g.yer)
		elif s.begins_with("uzak="):
			g.uzak = float(s.substr(5))
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter17.tscn")
