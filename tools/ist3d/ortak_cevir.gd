extends SceneTree
## SEMT ortak kit çevirici (yazan S1; ortak_al.py çağırır): bitmiş parçaları oyunun kaynak biçimine çevirir.
##   godot --headless --path . -s tools/ist3d/ortak_cevir.gd -- plan=/yol/plan.json
## plan: [{"aile": "ist3d|p12|bitki", "ad", "kaynak": {"k0": yol, …} | {"glb": yol}, "hedef": klasör, "ayak_izi": […]}]
## Çıktı: <hedef>/<ad>_k0.res … (ist3d, bitki) ya da <hedef>/<ad>.scn (p12); yanına plan.json.cikti: ad → {dosya, ucgen, alt, ust, …}
## Motorun LOD üretimi bu yolda hiç çalışmaz (ImporterMesh.generate_lods çağrılmaz). Köşe öznitelikleri 16 bite yalnız hata
## payı içinde kalıyorsa indirilir (konum 1 mm, UV 1/8192, UV2 0,004); kalmıyorsa tam yazılır. Köşe rengi her iki hâlde 8 bit.

const Cevir := preload("res://tools/ist3d/cevir.gd")
const BITKI := {"ot_": true}


func _init() -> void:
	var py := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("plan="):
			py = s.trim_prefix("plan=")
	var plan: Array = JSON.parse_string(FileAccess.get_file_as_string(py))
	var o := {}
	for p: Dictionary in plan:
		DirAccess.make_dir_recursive_absolute(p["hedef"])
		match String(p["aile"]):
			"ist3d": _i3d(p, o)
			"p12": _p12(p, o)
			"bitki": _bitki(p, o)
			"p11": _p11(p, o)
	var f := FileAccess.open(py + ".cikti", FileAccess.WRITE)
	f.store_string(JSON.stringify(o, " ", true))
	f.close()
	print("ORTAKCEVIR parca=%d" % o.size())
	quit()


func _kaydet(r: Resource, y: String) -> void:
	var h := ResourceSaver.save(r, y, ResourceSaver.FLAG_COMPRESS)
	if h != OK:
		push_error("ORTAKCEVIR YAZILMADI %s %d" % [y, h])


static func _ucgen(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func _kutu(o: Dictionary, a: AABB) -> void:
	o["alt"] = [snappedf(a.position.x, 0.001), snappedf(a.position.y, 0.001), snappedf(a.position.z, 0.001)]
	o["ust"] = [snappedf(a.end.x, 0.001), snappedf(a.end.y, 0.001), snappedf(a.end.z, 0.001)]


func _i3d(p: Dictionary, o: Dictionary) -> void:
	var c := {"dosya": {}, "ucgen": {}, "sikisik": true}
	for k: String in p["kaynak"]:
		var m := Cevir.oku(p["kaynak"][k], k == "g")
		var ad := "%s_%s.res" % [p["ad"], k]
		_kaydet(m, p["hedef"] + "/" + ad)
		c["dosya"][k] = ad
		c["ucgen"][k] = _ucgen(m)
		if k == "k0" or not c.has("alt"):
			_kutu(c, m.get_aabb())
	o[p["ad"]] = c


## Yüzey dizileri 16 bite iner mi: konum, UV ve UV2'nin aralığı 65535 basamağa bölününce hata payı içinde mi
static func _siki(a: Array) -> bool:
	var kb := AABB((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0], Vector3.ZERO)
	for v in a[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		kb = kb.expand(v)
	if maxf(kb.size.x, maxf(kb.size.y, kb.size.z)) / 65535.0 > 0.001:
		return false
	for e: Array in [[Mesh.ARRAY_TEX_UV, 1.0 / 8192.0], [Mesh.ARRAY_TEX_UV2, 0.004]]:
		if a[e[0]] == null:
			continue
		var m := 0.0
		for v in a[e[0]] as PackedVector2Array:
			m = maxf(m, maxf(absf(v.x), absf(v.y)))
		if m > 1.0 and 2.0 * m / 65535.0 > e[1]:          # motor UV'yi en büyük mutlak değere göre ölçekler
			return false
	return true


static func _glb(y: String) -> Node3D:
	var g := GLTFDocument.new()
	var s := GLTFState.new()
	if g.append_from_file(y, s) != OK:
		push_error("ORTAKCEVIR GLB OKUNMADI " + y)
		return null
	return g.generate_scene(s) as Node3D


func _p12(p: Dictionary, o: Dictionary) -> void:
	var s := _glb(p["kaynak"]["glb"])
	if s == null:
		return
	var c := {"dosya": {"sahne": p["ad"] + ".scn"}, "ucgen": {}, "ek_dugum": [], "yuzey": {}, "sikisik": 0, "tam": 0}
	var yer := {}
	var kok := Node3D.new()
	kok.name = String(p["ad"])
	var tepe_v := PackedVector3Array()
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var m := ArrayMesh.new()
		var t := mi.transform
		var q := mi.get_parent()
		while q is Node3D and q != s:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		for i in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(i)
			var sk := _siki(a)
			c["sikisik" if sk else "tam"] += 1
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if sk else 0)
			var ma := mi.mesh.surface_get_material(i)
			var ad := ma.resource_name if ma != null else "p12_a"
			if not yer.has(ad):                       # yer tutucu: yalnız adı taşır, asıl malzemeyi semt_kit.gd takar
				var sm := StandardMaterial3D.new()
				sm.resource_name = ad
				yer[ad] = sm
			m.surface_set_material(i, yer[ad])
		var n := MeshInstance3D.new()
		n.name = mi.name
		n.mesh = m
		n.transform = t
		kok.add_child(n)
		n.owner = kok
		var son := String(mi.name).right(3)
		if son.begins_with("_k") and son.right(1).is_valid_int() and String(mi.name).trim_suffix(son) == String(p["ad"]):
			c["ucgen"][son.right(2)] = _ucgen(m)
			c["yuzey"][son.right(2)] = m.get_surface_count()
			if son == "_k0":
				_kutu(c, t * m.get_aabb())
				for i in m.get_surface_count():
					tepe_v.append_array(t * (m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		else:
			c["ek_dugum"].append(String(mi.name))
	# Çarpışma kutuları: her ayak izi dikdörtgeninin içindeki köşelerin tepesine kadar
	if not (p.get("ayak_izi", []) as Array).is_empty():
		c["carp"] = []
		for r: Array in p["ayak_izi"]:
			var ic := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).grow(-0.05)
			var ys: Array = []
			for v in tepe_v:
				if ic.has_point(Vector2(v.x, v.z)):
					ys.append(v.y)
			if ys.is_empty():
				continue
			ys.sort()
			var y: float = ys[mini(ys.size() - 1, int(ys.size() * 0.98))]
			c["carp"].append([(r[0] + r[2]) * 0.5, snappedf(y * 0.5, 0.01), (r[1] + r[3]) * 0.5, r[2] - r[0], snappedf(y, 0.01), r[3] - r[1], 0.0])
	var ps := PackedScene.new()
	ps.pack(kok)
	_kaydet(ps, p["hedef"] + "/" + p["ad"] + ".scn")
	o[p["ad"]] = c
	kok.free()
	s.free()


## P11: düğümler <tür>_<çeşit>_k<n> (gemi, köprü) ya da [orta_|uzak_]<tür>_<çeşit> (çadır). Su izi (_Iz) alınmaz: P8 suyunun parçası
func _p11(p: Dictionary, o: Dictionary) -> void:
	var s := _glb(p["kaynak"]["glb"])
	if s == null:
		return
	var cadir := String(p["ad"]).begins_with("cadir_")
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var ad := String(mi.name)
		if ad.contains("_Iz_"):
			continue
		var k := "k1" if ad.begins_with("orta_") else ("k2" if ad.begins_with("uzak_") else "k0") if cadir else ad.right(2)
		var kok := "cadir_" + ad.trim_prefix("orta_").trim_prefix("uzak_") if cadir else ad.trim_suffix("_" + k).to_snake_case()
		var a := mi.mesh.surface_get_arrays(0)
		a[Mesh.ARRAY_VERTEX] = mi.transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		a[Mesh.ARRAY_TANGENT] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		if not o.has(kok):
			o[kok] = {"dosya": {}, "ucgen": {}, "sikisik": false, "glb": p["ad"], "malzeme": "p11_kumas" if cadir else "p11_esya"}
		var dosya := "%s_%s.res" % [kok, k]
		_kaydet(m, "%s/%s" % [p["hedef"], dosya])
		o[kok]["dosya"][k] = dosya
		o[kok]["ucgen"][k] = _ucgen(m)
		if k == "k0":
			_kutu(o[kok], m.get_aabb())
	s.free()


## P9: düğümler <tür>_<çeşit>_k<n>; 16 bitlik konum metreye, sıkışık CUSTOM0 SARTNAME düzenine açılır (bitki3d.gd _coz'un aynısı)
func _bitki(p: Dictionary, o: Dictionary) -> void:
	var s := _glb(p["kaynak"]["glb"])
	if s == null:
		return
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var ad := String(mi.name)
		var k := ad.right(2)
		var kok := ad.trim_suffix("_" + k)
		var a := mi.mesh.surface_get_arrays(0)
		var x := mi.transform
		a[Mesh.ARRAY_VERTEX] = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var en := 0.0
		if a[Mesh.ARRAY_TEX_UV2] != null:
			a[Mesh.ARRAY_TEX_UV2] = Transform2D(0.0, Vector2.ONE * x.basis.get_scale().x, 0.0, Vector2.ZERO) * (a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)
			for v in a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array:
				en = maxf(en, maxf(absf(v.x), absf(v.y)))
		var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		for i in range(0, c.size(), 2):
			var u := int(c[i] * 65535.0 + 0.5)
			var v := int(c[i + 1] * 65535.0 + 0.5)
			c[i] = 30 + 32 * (u & 127) + 4096 * ((((u >> 7) & 31) * 63 + 15) / 31) + 262144 * ((((u >> 12) & 15) * 63 + 7) / 15)
			c[i + 1] = ((v & 255) * 4095 + 127) / 255 + 4096 * ((((v >> 8) & 255) * 4095 + 127) / 255)
		a[Mesh.ARRAY_CUSTOM0] = c
		a[Mesh.ARRAY_TANGENT] = null
		var sk := _siki(a)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if sk else 0))
		if en > 0.0:
			m.custom_aabb = m.get_aabb().grow(en)
		if not o.has(kok):
			o[kok] = {"dosya": {}, "ucgen": {}, "sikisik": sk}
		_kaydet(m, "%s/%s.res" % [p["hedef"], ad])
		o[kok]["dosya"][k] = ad + ".res"
		o[kok]["ucgen"][k] = _ucgen(m)
		if k == "k0":
			_kutu(o[kok], m.get_aabb())
	s.free()
