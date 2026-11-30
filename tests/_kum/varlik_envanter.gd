extends Node
## KUM HAVUZU D0: v2 kataloğunun (IstSehir.catalog_all + KITS) varlık envanteri. Her kaydı düz zeminde tek başına kurar
## (lod 0, k 1, tohum 0), süresini, üçgenini (MultiMesh örnekleri dahil), düğüm sayısını ve kutusunu ölçer; dört sınıftan
## birine koyar:
##   anit    : coğrafyaya bağlı anıt (kaydın gerçek dünya konumu var: dogu_m / kuzey_m)
##   serpme  : konumsuz kit öğesi (bitki, ayrıntı): fırça aracı olur
##   tekil   : konumsuz, tek başına kurulabilen yapı (ev tipleri vb.)
##   baglam  : tek başına kurulunca boş kalan ya da bağlam isteyen (sur, kapı, yol, geçit, yama)
## Çıktı: VARLIK satırları ve VARLIKOZET. Kullanım: godot --headless --path . res://tests/_kum/varlik_envanter.tscn

const BAGLAM_TUR := ["sur", "kapi", "yol", "yol_", "gecis_", "yama_duvar", "hendek_rampa", "poterna", "set_sur_onarim_santiyesi"]


func _ready() -> void:
	GameState.autotest = true
	var host_kok := Node3D.new()
	add_child(host_kok)
	var say := {"anit": 0, "serpme": 0, "tekil": 0, "baglam": 0}
	var hepsi: Array = []
	for e: Dictionary in IstSehir.catalog_all():
		hepsi.append([String(e["id"]), e["script"], e["data"], false])
	for id: String in IstSehir.KITS.keys():
		hepsi.append([id, IstSehir.KITS[id], {}, true])
	for h: Array in hepsi:
		var id: String = h[0]
		var scr: GDScript = h[1]
		var data: Dictionary = h[2]
		var kit: bool = h[3]
		var tur := String(data.get("tur", "kit" if kit else ""))
		var konumlu := float(data.get("dogu_m", 0.0)) != 0.0 or float(data.get("kuzey_m", 0.0)) != 0.0
		var host := Node3D.new()
		host_kok.add_child(host)
		# Kurucuların imzası (host, k, lod[, tohum]); k ve lod kurucunun kendi varsayılanı (lod 0, k kaydın ölçeği)
		var t0 := Time.get_ticks_usec()
		scr.callv("build_" + id, [host])
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var olc := _olc(host)
		var sinif := "tekil"
		if kit:
			sinif = "serpme"
		elif tur in BAGLAM_TUR or int(olc["dugum"]) <= 1:
			sinif = "baglam"
		elif konumlu:
			sinif = "anit"
		say[sinif] = int(say[sinif]) + 1
		var b: AABB = olc["kutu"]
		print("VARLIK id=%s mod=%s tur=%s sinif=%s ms=%.1f ucgen=%d dugum=%d boyut=%.1fx%.1fx%.1f ad=%s" % [id,
			scr.resource_path.get_file().get_basename(), tur, sinif, ms, olc["ucgen"], olc["dugum"], b.size.x, b.size.y,
			b.size.z, String(data.get("ad", data.get("ad_tr", ""))).replace(" ", "_")])
		host_kok.remove_child(host)
		host.free()
		await get_tree().process_frame
	print("VARLIKOZET toplam=%d anit=%d serpme=%d tekil=%d baglam=%d" % [hepsi.size(), say["anit"], say["serpme"], say["tekil"],
		say["baglam"]])
	get_tree().quit(0)


func _olc(n: Node) -> Dictionary:
	var tris := 0
	var dugum := 0
	var kutu := AABB()
	var ilk := true
	for c in n.find_children("*", "", true, false):
		dugum += 1
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			tris += _ucgen((c as MeshInstance3D).mesh)
			var bb: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			kutu = bb if ilk else kutu.merge(bb)
			ilk = false
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh and (c as MultiMeshInstance3D).multimesh.mesh:
			var mm := (c as MultiMeshInstance3D).multimesh
			tris += _ucgen(mm.mesh) * mm.instance_count
			var bb2: AABB = (c as MultiMeshInstance3D).global_transform * (c as MultiMeshInstance3D).get_aabb()
			kutu = bb2 if ilk else kutu.merge(bb2)
			ilk = false
	return {"ucgen": tris, "dugum": dugum, "kutu": kutu}


func _ucgen(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var ix = a[Mesh.ARRAY_INDEX]
		t += (ix.size() if ix != null and ix.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t
