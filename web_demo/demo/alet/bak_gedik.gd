extends SceneTree
## Pişmiş sahnelerin içini yazar: düğüm, yüzey, üçgen, kutu, malzeme, biçim. godot --headless --path . -s alet/bak_gedik.gd -- gedik_0 sur …
func _init() -> void:
	for ad in OS.get_cmdline_user_args():
		var k := (load("res://pismis/%s.scn" % ad) as PackedScene).instantiate()
		print("== ", ad)
		for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			print(" ", n.name, " yer=", n.position, " golge=", n.cast_shadow, " gorunur=", n.visible, " kutu=", n.mesh.get_aabb())
			for s in n.mesh.get_surface_count():
				var a := n.mesh.surface_get_arrays(s)
				var m: Material = n.get_active_material(s)
				print("   yuzey ", s, " kose=", (a[0] as PackedVector3Array).size(), " ucgen=", (a[12].size() / 3 if a[12] else 0), " bicim=", n.mesh.surface_get_format(s), " malz=", m.resource_path if m else "-", " diziler=", range(13).filter(func(i: int) -> bool: return a[i] != null))
				if m is ShaderMaterial:
					var l := {}
					for p in (m as ShaderMaterial).shader.get_shader_uniform_list():
						l[p["name"]] = (m as ShaderMaterial).get_shader_parameter(p["name"])
					print("     ", l)
				for i in [4, 5, 6, 7, 8, 3]:
					if a[i] != null:
						print("     dizi", i, " ilk=", a[i].slice(0, 16))
		k.free()
	quit()
