extends Node3D
## K (dik duruş) dökümü: her kadro modeli oyundaki hazırlığından geçirilip derilenmiş köşeleri yazılır (ölçü: tools/model/durus_olc.py).
## godot --headless --fixed-fps 60 --path . res://tools/model/durus_dok.tscn -- cikti=<dizin> [modeller=a,b] [kip=dur|konus|yuru|kos] [bekle=70] [obek=8]
## <ad>.bin: JSON başlık satırı + dinlenme köşeleri (int16 ×3) + poz köşeleri (int16 ×3) + grup (uint8: 0 gövde 1 baş 2 kol, baskın) + baş payı + kol payı (uint8) + dizin (uint32)
const Pisir := preload("res://scripts/npc/g_deri_pisir.gd")
var _arg := {"cikti": "", "modeller": "", "kip": "dur", "bekle": "70", "obek": "8", "hiz": "1.3"}
var _kisi: Array = []


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(_arg["cikti"])
	var zemin := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 1, 400)
	kb.shape = bx
	zemin.add_child(kb)
	zemin.position.y = -0.5
	add_child(zemin)
	var c := Camera3D.new()
	add_child(c)
	c.current = true
	c.position = Vector3(0, 1.6, 6)
	var ms: Array = []
	if str(_arg["modeller"]) != "":
		ms = Array(str(_arg["modeller"]).split(","))
	else:
		var k: Dictionary = load("res://scripts/npc/g_deri_esleme.gd").katalog()
		ms = k.keys()
		ms.sort()
	_calis.call_deferred(ms)


func _calis(ms: Array) -> void:
	var ob := int(_arg["obek"])
	var kip := str(_arg["kip"])
	for b in range(0, ms.size(), ob):
		var kk: Array = []
		for i in range(b, mini(b + ob, ms.size())):
			var s := Person.new({"coat": Color("6a5a4a")})
			s.set_meta("gderi_model", ms[i])
			s.set_meta("no_chat", true)
			add_child(s)
			s.position = Vector3((i - b - ob * 0.5) * 2.0, 0, 0)
			kk.append([ms[i], s])
		for f in int(_arg["bekle"]):
			if kip in ["yuru", "kos"]:
				for e in kk:
					(e[1] as Node3D).position.z += float(_arg["hiz"]) / 60.0
			if kip == "konus" and f == 20:
				for e in kk:
					e[1].set("talking", true)
			await get_tree().process_frame
		for e in kk:
			_yaz(e[0], e[1])
			(e[1] as Node).queue_free()
		await get_tree().process_frame
	print("DOK BITTI")
	get_tree().quit()


func _paketle(v: PackedVector3Array) -> PackedByteArray:
	var o := PackedByteArray()
	o.resize(v.size() * 6)
	for k in v.size():
		for j in 3:
			o.encode_s16(k * 6 + j * 2, clampi(roundi(v[k][j] * 10000.0), -32767, 32767))
	return o


func _yaz(ad: String, s: Node3D) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("DOK YOK ", ad)
		return
	var sk: Skeleton3D = g.skel
	sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	var dik: Array[Transform3D] = []      # dinlenme: rest + kalıcı konum değişiklikleri (omuz genişliği, kol boyu), dönüşler dinlenme
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		var nm := sk.get_bone_name(i)
		if nm.contains("Upperarm") or nm.contains("Forearm") or nm.ends_with("Hand"):
			r.origin = sk.get_bone_pose_position(i)
		var p := sk.get_bone_parent(i)
		dik.append((dik[p] * r) if p >= 0 else r)
	var gr := PackedByteArray()
	var kd := {}
	for i in sk.get_bone_count():
		var p := i
		var t := 0
		while p >= 0:
			var n := sk.get_bone_name(p)
			if n == "Head":
				t = 1
			elif n.ends_with("Upperarm"):
				t = 2
			if t > 0:
				break
			p = sk.get_bone_parent(p)
		gr.append(t)
		kd[sk.get_bone_name(i)] = [[dik[i].origin.x, dik[i].origin.y, dik[i].origin.z], [sk.get_bone_global_pose(i).origin.x, sk.get_bone_global_pose(i).origin.y, sk.get_bone_global_pose(i).origin.z]]
	var vr := PackedVector3Array()
	var vp := PackedVector3Array()
	var gg := PackedByteArray()
	var pb := PackedByteArray()
	var pk := PackedByteArray()
	var ix := PackedInt32Array()
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var br: Array[Transform3D] = []
		var bp: Array[Transform3D] = []
		var bi_l := PackedInt32Array()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			bi = maxi(bi, 0)
			bi_l.append(bi)
			br.append(dik[bi] * mi.skin.get_bind_pose(b))
			bp.append(sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var n := bo.size() / maxi(v.size(), 1)
			var tab := vr.size()
			for k in v.size():
				var a := Vector3.ZERO
				var b := Vector3.ZERO
				var w3 := [0.0, 0.0, 0.0]
				for j in n:
					var w := we[k * n + j]
					if w <= 0.0:
						continue
					var q := bo[k * n + j]
					a += (br[q] * v[k]) * w
					b += (bp[q] * v[k]) * w
					w3[gr[bi_l[q]]] += w
				vr.append(a)
				vp.append(b)
				pb.append(roundi(w3[1] * 255.0))
				pk.append(roundi(w3[2] * 255.0))
				gg.append(1 if w3[1] >= 0.5 else (2 if w3[2] >= 0.5 else 0))
			for q in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
				ix.append(tab + q)
	var on: Vector3 = Vector3.ZERO
	for y in ["L_", "R_"]:
		on += dik[sk.find_bone(y + "ToeBase")].origin - dik[sk.find_bone(y + "Foot")].origin
	on.y = 0.0
	on = on.normalized()
	var f := FileAccess.open("%s/%s.bin" % [_arg["cikti"], ad], FileAccess.WRITE)
	f.store_line(JSON.stringify({"ad": ad, "n": vr.size(), "t": ix.size(), "olcek": g.olcek, "on": [on.x, on.y, on.z], "klip": str(g._anim), "w2": g._w2, "en": g.en_carpan(), "dik": g._dik_d, "kemik": kd}))
	f.store_buffer(_paketle(vr))
	f.store_buffer(_paketle(vp))
	f.store_buffer(gg)
	f.store_buffer(pb)
	f.store_buffer(pk)
	f.store_buffer(ix.to_byte_array())
	f.close()
