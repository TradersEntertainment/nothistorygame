extends Node3D
## Kişinin OYUNDAKİ son ağını (g_deri işledikten sonra, başı dönük) dosyaya döker; çevrimdışı inceleme için.
## bassiz.sh res://tests/_cevre/ag_dok.tscn --kim=biz_muhafiz2,biz_okcu --out=D:/…/  → <kim>_<bakış>.bin
## Dosya: yüzey sayısı · yüzey başına {köşe n, dizin n, konum, uv, dizin}
## Yanında <kim>_<bakış>.json: yüzeylerin dinlenme köşesi, kemik adı, ağırlığı ve o karedeki kemik dönüşümleri (çevrimdışı yeniden giydirmek için)
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and s.contains("="):
			a[s.substr(2, s.find("=") - 2)] = s.substr(s.find("=") + 1)
	GameState.autotest = true
	var out: String = a.get("out", "D:/oyun_gecici/BOLUM0/dok/")
	DirAccess.make_dir_recursive_absolute(out)
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 1.6, 4)
	c.current = true
	var ks: Array = []
	var kim := String(a.get("kim", "biz_muhafiz2")).split(",")
	for i in kim.size():
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "helm", "n": 40 + i})
		p.set_meta("gderi_model", kim[i])
		p.set_meta("no_chat", true)
		p.position = Vector3(i * 1.5, 0, 0)
		add_child(p)
		var h := Node3D.new()
		add_child(h)
		p.look_target = h
		ks.append([kim[i], p, h])
	var bk := String(a.get("bakis", "on,sol,sag,ust")).split(",")
	for b: Array in [["on", Vector3(0, 1.6, 3)], ["sol", Vector3(3, 1.6, 1.0)], ["sag", Vector3(-3, 1.6, 1.0)], ["ust", Vector3(1.0, 4.5, 2.0)]]:
		if not b[0] in bk:
			continue
		for k: Array in ks:
			(k[2] as Node3D).global_position = (k[1] as Node3D).global_position + b[1]
		await get_tree().create_timer(2.0).timeout
		for k: Array in ks:
			_dok(k[1], out + k[0] + "_" + b[0] + ".bin")
	print("AGDOK bitti ", kim)
	OS.kill(OS.get_process_id())


func _dok(p: Node3D, yol: String) -> void:
	var f := FileAccess.open(yol, FileAccess.WRITE)
	var ps: Array = []
	var dj: Array = []
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.mesh == null or mi.skin == null or sk == null or not mi.visible:
			continue
		var km: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			km.append(p.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var v := (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var n := bo.size() / maxi(v.size(), 1)
			var ad := PackedStringArray()
			for b in mi.skin.get_bind_count():
				var bi := mi.skin.get_bind_bone(b)
				ad.append(sk.get_bone_name(bi) if bi >= 0 else str(mi.skin.get_bind_name(b)))
			var kd: Array = []
			for t: Transform3D in km:
				kd.append([t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z])
			dj.append({"ad": mi.name, "bpv": n, "bag": ad, "km": kd, "v": Marshalls.raw_to_base64(v.to_byte_array()),
				"bo": Marshalls.raw_to_base64(bo.to_byte_array()), "we": Marshalls.raw_to_base64(we.to_byte_array())})
			for k in v.size():
				var q := Vector3.ZERO
				for j in n:
					q += (km[bo[k * n + j]] * v[k]) * we[k * n + j]
				v[k] = q
			ps.append([v, ar[Mesh.ARRAY_TEX_UV], ar[Mesh.ARRAY_INDEX]])
			print("AGDOK ", yol.get_file(), " ", mi.name, " yuzey=", s, " kose=", v.size(), " malz=", mi.get_active_material(s))
	var fj := FileAccess.open(yol.get_basename() + ".json", FileAccess.WRITE)
	fj.store_string(JSON.stringify(dj))
	fj.close()
	f.store_32(ps.size())
	for x: Array in ps:
		var ix: PackedInt32Array = x[2] if x[2] != null else PackedInt32Array(range(x[0].size()))
		var uv: PackedVector2Array = x[1] if x[1] != null else PackedVector2Array()
		if uv.is_empty():
			uv.resize(x[0].size())
		f.store_32(x[0].size())
		f.store_32(ix.size())
		f.store_buffer((x[0] as PackedVector3Array).to_byte_array())
		f.store_buffer(uv.to_byte_array())
		f.store_buffer(ix.to_byte_array())
	f.close()
