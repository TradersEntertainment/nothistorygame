extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad in ["ot_a_a","ot_b_a","ot_c_a","ot_d_a","balliba_a","papatya_a","gelincik_a","ot_kuru_a","esya_tas_d"]:
		for k in [0,1]:
			var m: Mesh = Kit.ag(ad, k)
			if m == null: print(ad, k, " yok"); continue
			for i in m.get_surface_count():
				var a := m.surface_get_arrays(i)
				var c = a[Mesh.ARRAY_COLOR]; var u = a[Mesh.ARRAY_TEX_UV]; var u2 = a[Mesh.ARRAY_TEX_UV2]
				var mn := Color(9,9,9,9); var mx := Color(-9,-9,-9,-9)
				if c != null:
					for q in c:
						for j in 4: mn[j]=minf(mn[j],q[j]); mx[j]=maxf(mx[j],q[j])
				var um := Vector2(9,9); var ux := Vector2(-9,-9)
				if u != null:
					for q in u: um=um.min(q); ux=ux.max(q)
				var mt := m.surface_get_material(i)
				print("%s k%d s%d v=%d renk=%s..%s uv=%s..%s uv2=%s c0=%s mal=%s" % [ad,k,i,a[0].size(),mn if c!=null else "YOK",mx if c!=null else "",um,ux,u2!=null,a[Mesh.ARRAY_CUSTOM0]!=null, (mt as ShaderMaterial).shader.resource_path.get_file() if mt is ShaderMaterial else str(mt)])
	quit()
