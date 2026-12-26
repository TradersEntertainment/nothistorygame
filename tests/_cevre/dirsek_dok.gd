extends Node
## Dirsek ölçüsü: kişileri görünmeden giydirir, iki dirseği aci dereceye büker (ara kemiği oyunun kendi _dirsek_don işlevi yerleştirir), köşeleri döker.
## GDERI_AG0=1 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/dirsek_dok.tscn cikti=D:/klasor modeller=a,b [parca=0/4] [aci=100] ; ölçen: arac/kadro/dirsek_olc.py
## cikti/<ad>.bin: köşe, üçgen, dirsek ve bilek yerleri (iskelet uzayı), kemik payları ve bağları; listeyi kadrodan almak için modeller boş bırakılır
const Kumas := preload("res://scripts/npc/g_deri_kumas.gd")


func _ready() -> void:
	var a := {"parca": "0/1", "cikti": "", "modeller": "", "aci": "100"}
	for s in OS.get_cmdline_user_args():
		var p := s.split("=", true, 1)
		if p.size() == 2:
			a[p[0]] = p[1]
	var ms: Array = Array(str(a["modeller"]).split(",", false)) if a["modeller"] != "" else Kumas._kat().keys()
	ms.sort()
	var q := str(a["parca"]).split("/")
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	for i in ms.size():
		if i % int(q[1]) != int(q[0]):
			continue
		var p := Person.new({})
		p.set_meta("gderi_model", ms[i])
		add_child(p)
		p.global_position = Vector3(i * 3.0, 0, 0)
		kam.global_position = p.global_position + Vector3(0, 1.3, 2.2)
		for t in 400:
			await get_tree().process_frame
			if p.get_node_or_null("GDeri") and p.get_node("GDeri").skel:
				break
		await get_tree().create_timer(1.2).timeout
		if p.get_node_or_null("GDeri"):
			var g: Node = p.get_node("GDeri")
			g.set_process(false)
			_buk(g.skel, deg_to_rad(float(a["aci"])))
			g.call("_dirsek_don")
			_dok(g.skel, ms[i], str(a["cikti"]))
		p.queue_free()
	print("DIRSEKDOK bitti")
	OS.kill(OS.get_process_id())


func _buk(sk: Skeleton3D, aci: float) -> void:
	for y: String in ["L_", "R_"]:
		var f := sk.find_bone(y + "Forearm")
		var fg := sk.get_bone_global_pose(f)
		var u := (fg.origin - sk.get_bone_global_pose(sk.find_bone(y + "Upperarm")).origin).normalized()
		var e := (sk.get_bone_global_pose(sk.find_bone(y + "Hand")).origin - fg.origin).normalized()
		var ek := u.cross(e).normalized()
		var yeni := Basis(ek, aci - u.angle_to(e)) * fg.basis
		sk.set_bone_pose_rotation(f, (sk.get_bone_global_pose(sk.get_bone_parent(f)).basis.inverse() * yeni).get_rotation_quaternion())


func _dok(sk: Skeleton3D, ad: String, cikti: String) -> void:
	var en: MeshInstance3D = null
	var say := 0
	for dg in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := dg as MeshInstance3D
		if mi.skin and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
			var n: int = (mi.mesh as ArrayMesh).surface_get_array_len(0)
			if n > say and mi.visible:
				say = n
				en = mi
	if en == null:
		print("DIRSEKDOK ag yok ", ad)
		return
	var arr: Array = en.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var bpv: int = bo.size() / v.size()
	var tr: Array[Transform3D] = []
	for b in en.skin.get_bind_count():
		var bi := en.skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(en.skin.get_bind_name(b))
		tr.append(sk.get_bone_global_pose(bi) * en.skin.get_bind_pose(b) if bi >= 0 else Transform3D())
	var y := PackedVector3Array()
	y.resize(v.size())
	for k in v.size():
		var t := Vector3.ZERO
		for j in bpv:
			var w := we[k * bpv + j]
			if w > 0.0:
				t += (tr[bo[k * bpv + j]] * v[k]) * w
		y[k] = t
	var f := FileAccess.open(cikti.path_join(ad + ".bin"), FileAccess.WRITE)
	f.store_32(v.size())
	f.store_32(arr[Mesh.ARRAY_INDEX].size())
	for nm in ["L_Upperarm", "L_Forearm", "L_Hand", "R_Upperarm", "R_Forearm", "R_Hand"]:
		var p := sk.get_bone_global_pose(maxi(sk.find_bone(nm), 0)).origin
		f.store_float(p.x)
		f.store_float(p.y)
		f.store_float(p.z)
	f.store_buffer(y.to_byte_array())
	f.store_buffer(v.to_byte_array())
	f.store_buffer((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
	f.store_32(bpv)
	f.store_buffer(bo.to_byte_array())
	f.store_buffer(we.to_byte_array())
	var bag := []      # [kemik adı, dinlenme bağının tersi (12 sayı)]: çevrimdışı her poz denenebilsin
	for b in en.skin.get_bind_count():
		var bi: int = en.skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(en.skin.get_bind_name(b))
		var t := en.skin.get_bind_pose(b).affine_inverse()
		bag.append([sk.get_bone_name(bi) if bi >= 0 else "", t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z])
	f.store_line(JSON.stringify(bag))
	f.close()
	print("DIRSEKDOK ", ad, " kose=", v.size())
