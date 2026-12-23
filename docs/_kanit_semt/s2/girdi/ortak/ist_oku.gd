extends RefCounted
## .i3d → ArrayMesh (yalnız çevirme aracı; oyun .res okur). CUSTOM0 = TEK float (24 bit tam sayı): Compatibility çizicisi RGBA8 özel kanalın yalnız x'ini
## gölgelendiriciye verir (y,z 0; w 1 gelir) — ölçüldü 22.12.2026, sina2.gd
static func _v3(b: PackedByteArray) -> PackedVector3Array:
	var h := PackedByteArray(); h.resize(8); h.encode_u32(0, TYPE_PACKED_VECTOR3_ARRAY); h.encode_u32(4, b.size() / 12); h.append_array(b); return bytes_to_var(h)
static func _v2(b: PackedByteArray) -> PackedVector2Array:
	var h := PackedByteArray(); h.resize(8); h.encode_u32(0, TYPE_PACKED_VECTOR2_ARRAY); h.encode_u32(4, b.size() / 8); h.append_array(b); return bytes_to_var(h)
static func oku(yol: String) -> ArrayMesh:
	var ham := FileAccess.get_file_as_bytes(yol); var g := ham.slice(4).decompress(ham.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	assert(g.slice(0, 4).get_string_from_ascii() == "I3D1")
	var jl := g.decode_u32(4); var b: Dictionary = JSON.parse_string(g.slice(8, 8 + jl).get_string_from_utf8()); var o := 8 + jl; var n := int(b["nv"]); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(g.slice(o, o + n * 12)); o += n * 12; a[Mesh.ARRAY_NORMAL] = _v3(g.slice(o, o + n * 12)); o += n * 12
	a[Mesh.ARRAY_TEX_UV] = _v2(g.slice(o, o + n * 8)); o += n * 8
	if b["uv2"]: a[Mesh.ARRAY_TEX_UV2] = _v2(g.slice(o, o + n * 8)); o += n * 8
	var c := PackedColorArray(); c.resize(n)
	for i in n: c[i] = Color8(g[o + i * 4], g[o + i * 4 + 1], g[o + i * 4 + 2], g[o + i * 4 + 3])
	o += n * 4; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_CUSTOM0] = g.slice(o, o + n * 4).to_float32_array(); o += n * 4; a[Mesh.ARRAY_INDEX] = g.slice(o, o + int(b["ni"]) * 4).to_int32_array()
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.set_meta("ist3d", b); return m
