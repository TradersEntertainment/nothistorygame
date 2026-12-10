extends Node3D
## 0.99.144 tanı: bileğin çevresinde (ön kol ekseni boyunca t, eksen çevresinde açı) köşelerin eksene uzaklığı; GLB olduğu
## gibi (GDeri yok). İki kol yan yana: sol kolda dışa kalkık manşet yaprağı var mı. Açı aynalı: iki kolda aynı anatomik yön.
## xvfb-run -a godot --headless --path . res://tests/_karakter/manset_olc.tscn -- [model=nihat2]


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	var ad := _arg("model", "nihat2")
	var m := (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	for y in ["L_", "R_"]:
		var f := sk.find_bone(y + "Forearm")
		var h := sk.find_bone(y + "Hand")
		var d0 := sk.get_bone_global_rest(f).origin
		var h0 := sk.get_bone_global_rest(h).origin
		var L := d0.distance_to(h0)
		var ax := (h0 - d0) / L
		var ref := ax.cross(Vector3.UP).cross(ax).normalized()     # yukarı (eksene dik)
		var ayna := -1.0 if y == "R_" else 1.0
		var tab := {}
		for c in m.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.skin == null:
				continue
			var skin := mi.skin
			var mt := Transform3D.IDENTITY
			for b in skin.get_bind_count():
				var bi := skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(skin.get_bind_name(b))
				if bi >= 0:
					mt = sk.get_bone_global_rest(bi) * skin.get_bind_pose(b)
					break
			var kol_bag := {}
			for b in skin.get_bind_count():
				var bi := skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(skin.get_bind_name(b))
				var bn := sk.get_bone_name(bi) if bi >= 0 else ""
				if bn.begins_with(y) and (bn.contains("Forearm") or bn.contains("Hand") or bn.contains("Thumb") or bn.contains("Index")
						or bn.contains("Middle") or bn.contains("Ring") or bn.contains("Pinky")):
					kol_bag[b] = true
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var bpv := bo.size() / maxi(v.size(), 1)
				for k in v.size():
					var kw := 0.0
					for j in bpv:
						if kol_bag.has(bo[k * bpv + j]):
							kw += we[k * bpv + j]
					if kw < 0.5:
						continue
					var p := mt * v[k]
					var t := (p - h0).dot(ax) / L
					if t < -0.25 or t > 0.1:
						continue
					var rv := (p - h0) - ax * (p - h0).dot(ax)
					var r := rv.length() / L
					if r > 0.6:
						continue
					var a := rad_to_deg(ref.signed_angle_to(rv, ax)) * ayna
					var key := Vector2i(int(floor(t / 0.05)), int(floor(wrapf(a, 0.0, 360.0) / 30.0)))
					tab[key] = maxf(float(tab.get(key, 0.0)), r)
		for ti in range(-5, 2):
			var s := ""
			for ai in 12:
				s += " %4.0f" % (100.0 * float(tab.get(Vector2i(ti, ai), 0.0)))
			print("MANSET %s %s t=%+.2f r_max%%L:%s" % [ad, y, ti * 0.05, s])
	get_tree().quit()
