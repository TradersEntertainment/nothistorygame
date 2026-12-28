extends Node
## Bölümü asıl açılıştan (main.tscn) kurar, kurulan dünyanın parça parça özetini dosyaya yazar: hızlandırmadan önce ve sonra
## aynı ağlar aynı yerde mi (arac/dunya_ozet.sh; kıyas arac/dunya_ozet.py). Ertelenen parçalar (bitir() işlevi olan düğümler) önce tamamlanır.
## Kişiler ve hareket eden kalabalık sayılmaz.

var _t0 := 0
var _f: FileAccess
var _ag := {}
var _mal := {}
var _n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b).call_deferred()


func _process(_d: float) -> void:
	var s := get_tree().current_scene
	if s == null or not s.scene_file_path.contains("chapter"):
		return
	set_process(false)
	print("DUNYAOZET yukleme_ms=%d" % (Time.get_ticks_msec() - _t0))
	var t := Time.get_ticks_msec()
	var bekleyen: Array = []
	_topla(s, bekleyen)
	for n: Node in bekleyen:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			var tt := Time.get_ticks_usec()
			var ad := "%s/%s" % [n.get_parent().name, n.name]
			n.call("bitir")
			print("DUNYAOZET bitir %s %.0f ms" % [ad, (Time.get_ticks_usec() - tt) / 1000.0])
	print("DUNYAOZET ertelenen=%d ms=%d" % [bekleyen.size(), Time.get_ticks_msec() - t])
	_f = FileAccess.open(OS.get_environment("DUNYA_OZET"), FileAccess.WRITE)
	_gez(s, Transform3D.IDENTITY, "")
	_f.close()
	print("DUNYAOZET satir=%d ag=%d" % [_n, _ag.size()])
	get_tree().quit()


func _topla(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c.has_method("bitir") and c.get_script() != null and (c.name.contains("Akis") or c.name.contains("YakinKur") or c.is_in_group("sonra_kur")):
			out.append(c)
		_topla(c, out)


static func _sade(ad: String) -> String:
	if ad.begins_with("@"):
		return ad.get_slice("@", 1)
	return ad


func _gez(n: Node, xf: Transform3D, yol: String) -> void:
	for c in n.get_children():
		if c is Person or c is CharacterBody3D or c is CanvasItem or c is CanvasLayer or c is AudioStreamPlayer3D or c is AudioStreamPlayer:
			continue
		if c.is_queued_for_deletion():
			continue
		var t := xf
		var y := yol + "/" + _sade(String(c.name))
		var ek := ""
		if c is Node3D:
			t = xf * (c as Node3D).transform
			ek = "g%d" % int((c as Node3D).visible)
		var oz := ""
		if c is MeshInstance3D:
			var m := c as MeshInstance3D
			oz = _agoz(m.mesh) + "|" + _malz(m.material_override)
			if m.mesh and m.material_override == null:
				for i in m.mesh.get_surface_count():
					oz += "," + _malz(m.get_active_material(i))
		elif c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			oz = "yok" if mm == null else "mm%d/%d:%d:%s|%s" % [mm.instance_count, mm.visible_instance_count, hash(mm.buffer), _agoz(mm.mesh), _malz((c as MultiMeshInstance3D).material_override)]
		elif c is CollisionShape3D:
			oz = _sekil((c as CollisionShape3D).shape)
		elif c is Light3D:
			oz = "isik %s %.3f" % [(c as Light3D).light_color.to_html(), (c as Light3D).light_energy]
		if c is GeometryInstance3D:
			var g := c as GeometryInstance3D
			ek += " v%.0f-%.0f/%.0f-%.0f f%d s%d l%d b%.2f k%d" % [g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin, g.visibility_range_fade_mode, g.cast_shadow, g.layers, g.lod_bias, hash(g.custom_aabb)]
		if oz != "":
			var im: Array = []
			for k in c.get_meta_list():
				var v: Variant = c.get_meta(k)
				im.append("%s=%s" % [k, v if v is bool or v is String or v is float else typeof(v)])
			im.sort()
			var o := t.origin
			var b := t.basis
			_f.store_line("%s\t%s\t%s\t%.2f %.2f %.2f\t%d\t%s\t%s" % [y, c.get_class(), oz, o.x, o.y, o.z,
				hash([b.x.snappedf(0.002), b.y.snappedf(0.002), b.z.snappedf(0.002)]), ek, " ".join(im)])
			_n += 1
		_gez(c, t, y)


func _agoz(m: Mesh) -> String:
	if m == null:
		return "bos"
	var k := m.get_instance_id()
	if _ag.has(k):
		return _ag[k]
	var s := ""
	if m is PrimitiveMesh:
		var p: Array = []
		for q in m.get_property_list():
			if q["usage"] & PROPERTY_USAGE_STORAGE and q["name"] not in ["resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id", "script", "material"]:
				p.append(m.get(q["name"]))
		s = "%s:%d" % [m.get_class(), hash(p)]
	elif m.resource_path != "" and not m.resource_path.begins_with("local"):
		s = m.resource_path
	elif DisplayServer.get_name() == "headless":      # görüntüsüz motorun yüzey kaydı boş: açılmış diziler
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var kose: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if a[Mesh.ARRAY_VERTEX] is PackedVector3Array else 0
			s += "%d:%x " % [kose, hash(var_to_bytes(a))]
	else:
		var r := m.get_rid()
		for i in m.get_surface_count():
			var d := RenderingServer.mesh_get_surface(r, i)
			var h: Array = [d.get("format"), d.get("primitive"), d.get("vertex_count"), d.get("index_count", 0)]
			for a: String in ["vertex_data", "attribute_data", "index_data", "skin_data"]:
				h.append(hash(d.get(a)))
			for l: Variant in d.get("lods", []):
				h.append(hash(l.get("index_data")) if l is Dictionary else hash(l))      # görüntüsüz motorda düz dizi
			s += "%d.%d:%x " % [h[2], h[3], hash(h)]
	_ag[k] = s
	return s


func _malz(m: Material) -> String:
	if m == null:
		return "-"
	var k := m.get_instance_id()
	if _mal.has(k):
		return _mal[k]
	var p: Array = []
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		p.append(sh.resource_path if sh and sh.resource_path != "" else hash(sh.code) if sh else 0)
		if sh:
			for u in sh.get_shader_uniform_list():
				p.append([u["name"], _deger((m as ShaderMaterial).get_shader_parameter(u["name"]))])
	else:
		for q in m.get_property_list():
			if q["usage"] & PROPERTY_USAGE_STORAGE and q["name"] not in ["resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id", "script"]:
				p.append(_deger(m.get(q["name"])))
	var s := "%s:%x" % [m.get_class().left(6), hash(str(p))]
	_mal[k] = s
	return s


func _deger(v: Variant) -> Variant:
	if v is Texture2D:
		var t := v as Texture2D
		return t.resource_path if t.resource_path != "" and not t.resource_path.begins_with("local") else "doku%dx%d" % [t.get_width(), t.get_height()]
	if v is Material:
		return _malz(v)
	if v is Object:
		return (v as Object).get_class()
	return v


func _sekil(s: Shape3D) -> String:
	if s is BoxShape3D:
		var b := (s as BoxShape3D).size
		return "kutu %.3f %.3f %.3f" % [b.x, b.y, b.z]
	if s is ConcavePolygonShape3D:
		return "yuz %x" % hash((s as ConcavePolygonShape3D).get_faces())
	return s.get_class() if s else "bos"
