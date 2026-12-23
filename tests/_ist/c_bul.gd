extends Node3D
## Çalışma sondası (teslim edilmez): bir noktanın çevresinde köşesi olan ağlar. nokta=x,z,r;x,z,r
var dunya: Node3D
func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	IstSehir.on_pisirme = false
	IstDunya.butce_us = 3000000
	dunya = IstDunya.build(self, false, Vector3(0, 40, 0))
	dunya.izle = cam
	for s: String in String(arg["nokta"]).split(";"):
		var q := s.split_floats(",")
		cam.global_position = Vector3(q[0], IstGeo.h(q[0], q[1]) + 1.7, q[1])
		for t in 60:
			await get_tree().process_frame
			var sh := IstSehir.active
			sh._last_cam = Vector3.INF
			for k in 400:
				sh._process(0.0)
				if sh._queue.is_empty():
					break
			if t > 4 and sh._queue.is_empty() and int(dunya.olcum()["isler"]) == 0:
				break
		print("BUL ", s)
		var p := Vector2(q[0], q[1])
		for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree() or g.layers == 0:
				continue
			var ab := g.global_transform * g.get_aabb()
			if p.x < ab.position.x - q[2] or p.x > ab.end.x + q[2] or p.y < ab.position.z - q[2] or p.y > ab.end.z + q[2] or ab.size.y > 400.0:
				continue
			var n := 0
			var c := Color(0, 0, 0)
			var y0 := INF
			var y1 := -INF
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				var m := (g as MeshInstance3D).mesh
				for si in m.get_surface_count():
					var ar := m.surface_get_arrays(si)
					var vs: PackedVector3Array = ar[0]
					var cs = ar[Mesh.ARRAY_COLOR]
					for i in vs.size():
						var w := g.global_transform * vs[i]
						if Vector2(w.x, w.z).distance_to(p) < q[2]:
							n += 1
							y0 = minf(y0, w.y)
							y1 = maxf(y1, w.y)
							if cs != null and not cs.is_empty():
								c += cs[i]
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
				var mm := (g as MultiMeshInstance3D).multimesh
				var r: float = maxf(q[2], mm.mesh.get_aabb().size.length() * 0.5) if mm.mesh != null else q[2]
				for i in mm.instance_count:
					var w := g.global_transform * mm.get_instance_transform(i) * (mm.mesh.get_aabb().get_center() if mm.mesh else Vector3.ZERO)
					if Vector2(w.x, w.z).distance_to(p) < r:
						n += 1
						y0 = minf(y0, w.y)
						y1 = maxf(y1, w.y)
			if n > 0:
				print("  %s n=%d y=%.2f..%.2f renk=%s boy=%s vis=%s" % [dunya.get_path_to(g), n, y0, y1, (c / n).to_html(false), ab.size.snapped(Vector3.ONE * 0.1), g.visibility_range_end])
	get_tree().quit()
