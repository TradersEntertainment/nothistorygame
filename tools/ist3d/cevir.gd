extends SceneTree
## IST3D çevirici: ara klasördeki birleşik .i3d ağları → assets/ist3d/<bölge>/<ad>.res (ArrayMesh, tek yüzey, sıkıştırılmış köşe) + liste.json
##   godot --headless --path . -s tools/ist3d/cevir.gd -- ara=/yol/ara [kok=res://başka/kök/]   (kok: oyuna girmeyen sınama bölgesi, ör. deneme sokağı)
## plan.json'u tools/ist3d/bolge.py yazar. Çıktı klasöründe planda olmayan eski .res silinir (yalnız bu aracın klasörü).
var KOK := "res://assets/ist3d/"


static func _v3(b: PackedByteArray) -> PackedVector3Array:
	var h := PackedByteArray(); h.resize(8); h.encode_u32(0, TYPE_PACKED_VECTOR3_ARRAY); h.encode_u32(4, b.size() / 12); h.append_array(b)
	return bytes_to_var(h)


static func _v2(b: PackedByteArray) -> PackedVector2Array:
	var h := PackedByteArray(); h.resize(8); h.encode_u32(0, TYPE_PACKED_VECTOR2_ARRAY); h.encode_u32(4, b.size() / 8); h.append_array(b)
	return bytes_to_var(h)


## .i3d → ArrayMesh. CUSTOM0 = tek float (24 bit tam sayı). golge: yalnız konum + normal (gölge gövdesi)
static func oku(yol: String, golge := false) -> ArrayMesh:
	var ham := FileAccess.get_file_as_bytes(yol)
	var g := ham.slice(4).decompress(ham.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	assert(g.slice(0, 4).get_string_from_ascii() == "I3D1")
	var jl := g.decode_u32(4)
	var b: Dictionary = JSON.parse_string(g.slice(8, 8 + jl).get_string_from_utf8())
	var o := 8 + jl
	var n := int(b["nv"])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(g.slice(o, o + n * 12)); o += n * 12
	a[Mesh.ARRAY_NORMAL] = _v3(g.slice(o, o + n * 12)); o += n * 12
	a[Mesh.ARRAY_TEX_UV] = _v2(g.slice(o, o + n * 8)); o += n * 8
	if b["uv2"]:
		a[Mesh.ARRAY_TEX_UV2] = _v2(g.slice(o, o + n * 8)); o += n * 8
	var c := PackedColorArray()
	c.resize(n)
	for i in n:
		c[i] = Color8(g[o + i * 4], g[o + i * 4 + 1], g[o + i * 4 + 2], g[o + i * 4 + 3])
	o += n * 4
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = g.slice(o, o + n * 4).to_float32_array(); o += n * 4
	a[Mesh.ARRAY_INDEX] = g.slice(o, o + int(b["ni"]) * 4).to_int32_array()
	if golge:
		for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0]:
			a[k] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (0 if golge else Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return m


func _init() -> void:
	var ara := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("ara="):
			ara = s.trim_prefix("ara=")
		elif s.begins_with("kok="):
			KOK = s.trim_prefix("kok=")
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ara + "/plan.json"))
	var d: String = KOK + p["bolge"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	var adlar := {}
	var dug: Array = []
	var bayt := 0
	for q: Dictionary in p["dugum"]:
		var m := oku("%s/%s.i3d" % [ara, q["ad"]], bool(q["golge"]))
		var y := "%s/%s.res" % [d, q["ad"]]
		var h := ResourceSaver.save(m, y, ResourceSaver.FLAG_COMPRESS)
		assert(h == OK, y)
		adlar[String(q["ad"]) + ".res"] = true
		bayt += FileAccess.get_file_as_bytes(y).size()
		var k := q.duplicate()
		k["md5"] = FileAccess.get_md5(y)
		for s in ["ucgen"]:
			k[s] = int(k[s])
		dug.append(k)
	if FileAccess.file_exists(ara + "/_zemin.i3d"):
		ResourceSaver.save(oku(ara + "/_zemin.i3d", true), "res://tests/_ist/ist3d_zemin.res", ResourceSaver.FLAG_COMPRESS)
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".res") and not adlar.has(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(d + "/" + f))
	var ly := KOK + "liste.json"
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ly)) if FileAccess.file_exists(ly) else {"surum": 1, "bolge": {}}
	l["bolge"][p["bolge"]] = {"cerceve": p["cerceve"], "eksik": p["eksik"], "yer_tutucu": p["yer_tutucu"], "plan": p.get("plan", {}), "dugum": dug, "kaynak": p["kaynak"]}
	var f := FileAccess.open(ly, FileAccess.WRITE)
	f.store_string(JSON.stringify(l, " ", true))
	f.close()
	print("IST3DCEVIR bolge=%s dugum=%d MB=%.2f" % [p["bolge"], dug.size(), bayt / 1048576.0])
	quit()
