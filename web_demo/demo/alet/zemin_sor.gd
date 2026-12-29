extends SceneTree
## Verilen noktada hangi ağların yüzü hangi yükseklikte: godot --path <demo> --rendering-driver opengl3 --position -6000,-1430 -s res://alet/zemin_sor.gd -- x,z [x,z …]
func _init() -> void:
	await process_frame
	var nok: Array = Array(OS.get_cmdline_user_args()).map(func(s: String) -> Vector2: return Vector2(s.split_floats(",")[0], s.split_floats(",")[1]))
	for y in DirAccess.get_files_at("res://pismis"):
		if not y.ends_with(".scn"):
			continue
		var n: Node = (load("res://pismis/" + y) as PackedScene).instantiate()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not mi.mesh:
				continue
			var yk := (mi.get_parent() as Node3D).position if mi.get_parent() is Node3D else Vector3.ZERO
			for i in mi.mesh.get_surface_count():
				var d: Array = mi.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
				for p: Vector2 in nok:
					var o := ""
					for j in range(0, ix.size(), 3):
						var a := v[ix[j]] + yk
						var b := v[ix[j + 1]] + yk
						var c := v[ix[j + 2]] + yk
						if p.x < minf(a.x, minf(b.x, c.x)) or p.x > maxf(a.x, maxf(b.x, c.x)) or p.y < minf(a.z, minf(b.z, c.z)) or p.y > maxf(a.z, maxf(b.z, c.z)):
							continue
						var u: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, 80, p.y), Vector3.DOWN, a, b, c)
						if u != null and (u as Vector3).y < 0.0:
							o += "%.3f%s " % [(u as Vector3).y, "+" if (b - a).cross(c - a).y < 0.0 else "-"]
					if o != "":
						print("ZEMIN %s %s/%s golge=%d: %s" % [p, y, mi.name, mi.cast_shadow, o])
		n.free()
	quit()
