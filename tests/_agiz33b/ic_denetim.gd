extends Node
## G33b: Yuz.agiz_ic (ağız içi / diş bandı / dudak normali) bir modelin ağına uygulanır; diş bandı ve cep köşelerinin
## rengi, doku noktası ve öne çevrilen normal sayısı yazılır. godot --headless --path . res://tests/_agiz33b/ic_denetim.tscn -- --model=hikmet,fatih
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")


func _ready() -> void:
	var adlar := ["hikmet", "fatih", "imparator", "giustiniani2", "nihat2"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
	for ad in adlar:
		var m := (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate()
		var mi := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var arr := mi.mesh.surface_get_arrays(0)
		var cl0: PackedColorArray = (arr[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
		var uv0: PackedVector2Array = (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var skin := mi.skin
		var jaw_b := -1
		for b in skin.get_bind_count():
			if skin.get_bind_name(b) == "Jaw" or (skin.get_bind_bone(b) >= 0 and sk.get_bone_name(skin.get_bind_bone(b)) == "Jaw"):
				jaw_b = b
		var n := Yuz.agiz_ic(arr, bo, we, bpv, jaw_b)
		var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var dis := 0
		var dis_uv_degisti := 0
		var ort := Color(0, 0, 0)
		for k in cl.size():
			if roundi(cl0[k].a * 255.0) == 252:
				dis += 1
				ort += cl[k]
				if uv[k].distance_to(uv0[k]) > 1e-5:
					dis_uv_degisti += 1
		print("ICDENETIM model=%s cep=%d dis=%d dis_uv_degisti=%d dis_ort_renk=%s normal_duzelt=%d dis_uv=%s" % [ad, n, dis,
			dis_uv_degisti, str(ort / maxf(dis, 1)), Yuz.son_normal_duzelt, str(uv0[cl0.find(cl0[0])] if false else "")])
		m.free()
	get_tree().quit()
