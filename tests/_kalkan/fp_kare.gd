extends Node3D
## Birinci şahısta kılıç: fp_kare.tscn -- --autotest --gderi=1 kareler=<klasör> [sahne=res://scenes/chapter41o.tscn]
const DUR := [["bekle", 0, 1], ["bekle_sol", 0, 0], ["kur", 1, 1], ["vur", 2, 1], ["siper", -1, 1]]


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	var dir := _arg("kareler")
	DirAccess.make_dir_recursive_absolute(dir)
	var s: Node = (load(_arg("sahne", "res://scenes/chapter41o.tscn")) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(s)
	(func(): get_tree().current_scene = s).call_deferred()
	var p: Player = null
	for i in int(_arg("bekle", "150")):
		await get_tree().process_frame
	for n in s.find_children("*", "CharacterBody3D", true, false):
		if n is Player:
			p = n
	for c in s.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	p.set_process(false)
	p.set_physics_process(false)
	p.camera.current = true
	if _arg("kaftan") != "":
		GameState.flags["has_kaftan"] = true
	for b: String in ["kilij", "spathion"]:
		var d := Duel.new()
		s.add_child(d)
		d.set_process(false)
		d.draw_blade(p, b)
		if _arg("bas") != "":      # bas=t0:t1:t2:t3,…: başparmak seçme kareleri (yalnız ilk kılıç)
			var no := 0
			for x: String in _arg("bas").split(","):
				var q := x.split_floats(":")
				var r: HandRig = d._kilic_el
				(r.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + q[1], 10 + q[0], -30)
				(r.thumb[1] as Node3D).rotation_degrees.x = q[2]
				(r.thumb[2] as Node3D).rotation_degrees.x = q[3]
				r._senkron()
				for k in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(_arg("kareler").path_join("bas_%02d.jpg" % no), 0.93)
				no += 1
			get_tree().quit()
			return
		print("FPKOL ", d._kilic_el.kol if d._kilic_el else "yok", " ", d._kilic_yumruk, " kabza=", d.sword.global_transform.basis.get_scale())
		var inv := d.sword_pivot.global_transform.affine_inverse()
		var dilim := {}
		for mi in d.sword.find_children("*", "MeshInstance3D", true, false):
			for v in (mi as MeshInstance3D).mesh.get_faces():
				var q: Vector3 = inv * ((mi as MeshInstance3D).global_transform * v)
				var k := snappedf(q.y, 0.02)
				if not dilim.has(k):
					dilim[k] = AABB(q, Vector3.ZERO)
				dilim[k] = (dilim[k] as AABB).expand(q)
		var ks := dilim.keys()
		ks.sort()
		for k: float in ks:
			if k < 0.16:
				var a: AABB = dilim[k]
				print("FPDILIM %s y=%.2f x=%.3f..%.3f z=%.3f..%.3f" % [b, k, a.position.x, a.end.x, a.position.z, a.end.z])
		print("FPBOY ", b, " ", ks[0], "..", ks[-1])
		for h: Array in DUR:
			d.pstate = h[1] if int(h[1]) >= 0 else 0
			d.blocking = int(h[1]) < 0
			d.set("aim", Duelist.DIR_RIGHT if int(h[2]) == 1 else Duelist.DIR_LEFT)
			for i in 40:
				d._pose_sword(0.05)
				await get_tree().process_frame
			p.camera.current = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/fp_%s_%s.jpg" % [dir, b, h[0]], 0.92)
		d.sword_pivot.queue_free()
		d.queue_free()
		await get_tree().process_frame
	print("FPKARE bitti")
	get_tree().quit()
