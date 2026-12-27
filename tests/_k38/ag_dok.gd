extends Node3D
## G38 (43): oyunun işlediği ağı (GDeri: en, omuz/dirsek düzeltmeleri, bölünen halkalar) çevrimdışı ölçüm için ham dosyaya döker.
## godot --headless --path . res://tests/_k38/ag_dok.tscn -- cik=<dizin> [liste=nihat2,azap2] (boşsa kadronun hepsi)
## <ad>.bin: int32 [köşe, dizin, kemik], köşe float32×3 (iskelet uzayı), normal ×3, dizin int32, kemik int32×4, ağırlık float32×4; <ad>.txt: kemik adı x y z

func _arg(k: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.substr(k.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	var cik := _arg("cik")
	DirAccess.make_dir_recursive_absolute(cik)
	var liste := Array(_arg("liste").split(",", false))
	if liste.is_empty():
		for f in ResourceLoader.list_directory("res://assets/models/g/kadro"):
			if f.ends_with(".glb"):
				liste.append(f.get_basename())
	for ad: String in liste:
		if FileAccess.file_exists(cik.path_join(ad + ".bin")) and _arg("liste") == "":
			continue
		var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
		p.set_meta("gderi_model", ad)
		p.set_meta("no_talk", true)
		p.set_meta("no_chat", true)
		add_child(p)
		for i in 3:
			await get_tree().process_frame
		var gd := p.get_node_or_null("GDeri")
		if gd != null and gd.get("skel") != null:
			_dok(gd, ad, cik)
		else:
			print("AGDOK yok ", ad)
		p.queue_free()
		await get_tree().process_frame
	print("AGDOK bitti ", liste.size())
	get_tree().quit()


func _dok(gd: Node, ad: String, cik: String) -> void:
	var sk: Skeleton3D = gd.get("skel")
	var V := PackedFloat32Array()
	var N := PackedFloat32Array()
	var I := PackedInt32Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var taban := 0
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var harita := PackedInt32Array()
		var xf: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			harita.append(maxi(bi, 0))
			xf.append(sk.get_bone_global_rest(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / v.size()
			for k in v.size():
				var t := xf[bo[k * bpv]]
				var q := t * v[k]
				var m := t.basis * n[k]
				V.append_array(PackedFloat32Array([q.x, q.y, q.z]))
				N.append_array(PackedFloat32Array([m.x, m.y, m.z]))
				for j in 4:
					B.append(harita[bo[k * bpv + j]])
					W.append(we[k * bpv + j])
			for i in arr[Mesh.ARRAY_INDEX]:
				I.append(i + taban)
			taban += v.size()
	var f := FileAccess.open(cik.path_join(ad + ".bin"), FileAccess.WRITE)
	f.store_buffer(PackedInt32Array([V.size() / 3, I.size(), sk.get_bone_count()]).to_byte_array())
	for a in [V.to_byte_array(), N.to_byte_array(), I.to_byte_array(), B.to_byte_array(), W.to_byte_array()]:
		f.store_buffer(a)
	var t := FileAccess.open(cik.path_join(ad + ".txt"), FileAccess.WRITE)
	for i in sk.get_bone_count():
		var g := sk.get_bone_global_rest(i)
		t.store_line("%s %d %f %f %f" % [sk.get_bone_name(i), sk.get_bone_parent(i), g.origin.x, g.origin.y, g.origin.z])
	print("AGDOK ", ad, " kose=", V.size() / 3)
