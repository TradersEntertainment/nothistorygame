extends Node
## ozel_<ad>.gd'yi ekransız kurar; dönüşümleri ve ağları döker (yazılım çizici için); denet için S2_DOK'a da yazar
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Y := "/tmp/claude-0/s/545219986531/scratchpad/y4/"
var yazilan := {}
func _ready() -> void:
	for ad: String in Array(OS.get_cmdline_user_args()).filter(func(q: String) -> bool: return not q.begins_with("--")):
		var s := GDScript.new()
		s.source_code = FileAccess.get_file_as_string("res://scripts/world/ist/semt/ozel_%s.gd" % ad).replace("\td.bitir(ebeveyn)", "\td.bitir(ebeveyn)\n\tebeveyn.set_meta(\"dizim\", d.dizim)")
		s.reload()
		if s == null or not s.can_instantiate():
			print("S2 DERLENMEDI ", ad); continue
		var e: String = Kit.eksik(ad, s.get_script_constant_map().get("PARCA", []))
		if e != "": print("S2 EKSIK ", e)
		var k := Node3D.new()
		add_child(k)
		var t0 := Time.get_ticks_msec()
		s.call("kur", k, "")
		var ks := t_say(k)
		print("S2 KUR %s dugum=%d ms=%d %s" % [ad, k.get_child_count(), Time.get_ticks_msec() - t0, ks])
		dok(ad, k)
	get_tree().quit()
func t_say(k: Node) -> String:
	var u := 0
	for n in k.get_children():
		if n is MultiMeshInstance3D and n.visibility_range_begin < 1.0:
			for i in n.multimesh.mesh.get_surface_count():
				u += n.multimesh.mesh.surface_get_array_index_len(i) / 3 * n.multimesh.instance_count
	return "yakin_ucgen=%d" % u
func dok(ad: String, k: Node3D) -> void:
	var f := FileAccess.open(Y + "sahne/%s.txt" % ad, FileAccess.WRITE)
	var L: Array = k.get_meta("dizim")
	if ad == "ayakapi":
		L = L + [[{"parca": "theodosia"}, Transform3D(Basis(Vector3.UP, deg_to_rad(270.0)), Vector3(-746.9, 1.6, -744.1))]]
	for q: Array in L:
		var p := String(q[0]["parca"])
		var kd: Array = Kit.kademeler(p)
		var en: int = kd[0] if p.begins_with("s2_") or kd.size() < 2 or not 1 in kd else 1
		var a := p.validate_filename()
		_ag(a, Kit.ag(p, en))
		var x: Transform3D = q[1]
		f.store_line("%s %f %f %f %f %f %f %f %f %f %f %f %f" % [a, x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z])
	f.close()
func _ag(ad: String, m: Mesh) -> void:
	if yazilan.has(ad): return
	yazilan[ad] = true
	var f := FileAccess.open(Y + "sahne/ag/%s.bin" % ad, FileAccess.WRITE)
	f.store_32(m.get_surface_count())
	for s in m.get_surface_count():
		var mk := "?"
		for q: String in Kit._mal:
			if Kit._mal[q] == m.surface_get_material(s): mk = q.get_slice("|", 1) if q.begins_with("p12") else q.get_slice("|", 0)
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var c0: Variant = a[Mesh.ARRAY_CUSTOM0]
		var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		f.store_buffer(mk.rpad(16).to_ascii_buffer())
		f.store_32(v.size()); f.store_32(ix.size())
		var B := PackedFloat32Array()
		var adim: int = c0.size() / v.size() if c0 is PackedFloat32Array else 0
		for i in v.size():
			var k := c[i] if not c.is_empty() else Color(1, 0, 0, 0)
			var kod := float(c0[i * adim]) if adim > 0 else 0.0
			var uv := u[i] if not u.is_empty() else Vector2.ZERO
			if int(kod) % 32 == 31 and not u2.is_empty(): uv = u2[i]
			var nn := n[i] if not n.is_empty() else Vector3.UP
			B.append_array([v[i].x, v[i].y, v[i].z, nn.x, nn.y, nn.z, uv.x, uv.y, k.r, k.g, k.b, k.a, kod])
		f.store_buffer(B.to_byte_array()); f.store_buffer(ix.to_byte_array())
