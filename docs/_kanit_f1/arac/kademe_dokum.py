p='/tmp/f1/snap/scripts/world/ist/ordugah_kademe.gd'; s=open(p).read()
s=s.replace('''		if OS.get_environment("ORDUKADEME") == "2":''','''		if OS.get_environment("ORDUKADEME") == "2" and _kare >= 45:
			var bil := {}
			for a: Dictionary in _sira:
				for k: Dictionary in a["kume"]:
					bil[k["mi"]] = str("aile ", (a["is"] as Array).map(func(q: String): return _hazir.get(q)))
			for k: Dictionary in _tek:
				bil[k["mi"]] = str("zincir ", k.get("cocuk"), k["esik"])
			for n in _kok.find_children("*", "MultiMeshInstance3D", true, false):
				var mi := n as MultiMeshInstance3D
				if mi.multimesh and mi.multimesh.mesh and _say(mi.multimesh.mesh) > 5000 and mi.is_visible_in_tree() and mi.multimesh.visible_instance_count != 0:
					var mt := mi.material_override if mi.material_override else mi.multimesh.mesh.surface_get_material(0)
					print("KALAN ", mi.name, " u=", _say(mi.multimesh.mesh), " n=", mi.multimesh.instance_count, "/", mi.multimesh.visible_instance_count, " aabb=", (mi.global_transform * mi.get_aabb()).get_center(), " vr=", mi.visibility_range_begin, "-", mi.visibility_range_end, " xf=", (mi.get_meta("xforms", []) as Array).size(), " spec=", mi.get_meta("crowd_spec", {}).get("side", "-"), " soft=", mi.has_meta("soft"), " ", bil.get(mi, "YOK").left(60), " boy=", _boyanir(mi.multimesh.mesh, mi.material_override), " ", mt.get_class(), " ", mi.get_parent().name, " grp=", mi.get_groups())
		if OS.get_environment("ORDUKADEME") == "2":''')
open(p,'w').write(s)
