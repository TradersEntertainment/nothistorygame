extends Node
## İkinci göz (C): gerçek bölümde (--chapter=22 …) işçilerin çevresindeki katıların kökü, işsiz işçi, yeniden arama süresi
var _t := 0.0
var _bitti := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if name == "T":
		var n: Node = get_script().new()
		get_tree().root.add_child.call_deferred(n)
		get_tree().change_scene_to_file.call_deferred(str(ProjectSettings.get_setting("application/run/main_scene")))


func _process(d: float) -> void:
	if name == "T" or get_tree().current_scene == null or _bitti:
		return
	var wfs: Array = []
	if Engine.get_process_frames() % 20 == 0:
		wfs = get_tree().current_scene.find_children("*", "WallFight", true, false)
	for wf in wfs:
		var is_: Dictionary = wf._is
		if is_.is_empty() or not (is_.values()[0] as Dictionary).has("is"):
			continue
		_bitti = true
		print("BOLUM ", get_tree().current_scene.scene_file_path, " isci=", is_.size(), " issiz=", is_.values().filter(func(e): return e["n"] == null).size())
		for p: Person in is_:
			var t0 := Time.get_ticks_usec()
			var o: Array = wf._is_onu(p)
			var t1 := Time.get_ticks_usec()
			var kure := SphereShape3D.new()
			kure.radius = 1.5
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = kure
			q.collision_mask = 1
			q.transform = Transform3D(Basis(), p.global_position + Vector3(0, 1.3, 0))
			var k := {}
			for h in p.get_world_3d().direct_space_state.intersect_shape(q, 64):
				if h["collider"] is StaticBody3D:
					var kk: Node = (h["collider"] as Node).get_parent()
					k["%s geo=%d" % [kk.get_path(), kk.find_children("*", "GeometryInstance3D", true, false).size()]] = (h["collider"] as Node).name
			var xf := p.transform
			var t2 := Time.get_ticks_usec()
			var n: Node3D = wf._is_barikat(p, wf.KAZIK)
			var t3 := Time.get_ticks_usec()
			p.transform = xf
			if n:
				n.queue_free()
			print("ISCI yer=%s is=%s onu=%.1f ms (%d) barikat=%.1f ms bulundu=%s" % [p.global_position.snapped(Vector3.ONE * 0.01), str(is_[p]["n"] != null), (t1 - t0) / 1000.0, o.size(), (t3 - t2) / 1000.0, str(n != null)])
			for x in k:
				print("     ", x, " ", k[x])
		get_tree().quit()
