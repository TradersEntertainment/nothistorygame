extends Node3D
## HIZ 44: ordugâh öğelerinin kurulumu aynı mı ve ne kadar sürüyor. Plandaki kanat öğeleri lod 1 ve 0 olarak kurulur; her
## birinin düğüm ağacı (dönüşümler, ağ köşeleri, çoklu ağ örnekleri, çarpışmalar) özetlenir: ORDUESIT satırları iki ağaçta
## karşılaştırılır (süre alanı hariç).
## kisisiz=1: kişi ağları (kisi_*) özetlenmez. Onlar Crowd önbelleğinden gelir; anahtarı person/rig/g_deri/kavrama özetidir,
## o betiklere dokunulunca (yorum bile) yeniden pişer ve pişen pozun fazı nesne kimliğinden türer.
## godot --headless --path . res://tests/_hiz44/ordu_esit.tscn -- [her=3] [kisisiz=1]
var _kisisiz := false

func _ready() -> void:
	var her := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("her="):
			her = int(a.substr(4))
		_kisisiz = _kisisiz or a == "kisisiz=1"
	var y := IstOrdugahYonetici.new()
	add_child(y)
	y.set_process(false)
	y.items = IstOrdugah.plan()
	for it: Dictionary in y.items:
		it["y"] = IstGeo.h((it["pos"] as Vector2).x, (it["pos"] as Vector2).y)
	var en := 0.0
	var top := 0.0
	var n := 0
	var hepsi := 0
	for lod in [1, 0]:
		for i in y.items.size():
			if i % her != 0:
				continue
			seed(i * 7 + lod)
			var t0 := Time.get_ticks_usec()
			var h := y._kur_host(i, lod)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			en = maxf(en, ms)
			top += ms
			n += 1
			var oz := _ozet(h, 17)
			hepsi = hash([hepsi, oz])
			print("ORDUESIT %s lod=%d ozet=%d ms=%.1f" % [y.items[i]["id"], lod, oz, ms])
			h.free()
	print("ORDUESIT TOPLAM oge=%d ozet=%d ms=%.0f en=%.0f" % [n, hepsi, top, en])
	get_tree().quit()


func _ozet(n: Node, s: int) -> int:
	if _kisisiz and String(n.name).begins_with("kisi_"):
		return s
	s = hash([s, n.get_class()])
	if n is Node3D:
		s = hash([s, (n as Node3D).transform, (n as Node3D).visible])
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		s = _ag(s, (n as MeshInstance3D).mesh)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		s = _ag(s, mm.mesh)
		for i in mm.instance_count:
			s = hash([s, mm.get_instance_transform(i), mm.get_instance_color(i) if mm.use_colors else Color.WHITE])
	elif n is CollisionShape3D and (n as CollisionShape3D).shape is BoxShape3D:
		s = hash([s, ((n as CollisionShape3D).shape as BoxShape3D).size])
	elif n is CollisionShape3D and (n as CollisionShape3D).shape is CylinderShape3D:
		s = hash([s, ((n as CollisionShape3D).shape as CylinderShape3D).radius])
	for c in n.get_children():
		s = _ozet(c, s)
	return s


func _ag(s: int, m: Mesh) -> int:
	if m == null:
		return s
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		if a.size() > Mesh.ARRAY_COLOR:
			s = hash([s, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]])
	return s
