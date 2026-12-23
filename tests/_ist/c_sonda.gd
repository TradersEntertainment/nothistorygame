extends Node3D
## Çalışma sondası (teslim edilmez): bölgenin zeminini, evlerini, eserlerini, çarpışmasını dosyaya döker
var _dunya: Node3D
const XA := -264.0
const XB := 264.0
const ZA := -404.0
const ZB := 336.0
var cikti := "/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/"

func _ready() -> void:
	_kos.call_deferred()

func _v(x) -> Variant:
	if x is Vector2: return [snappedf(x.x, 0.01), snappedf(x.y, 0.01)]
	if x is Vector3: return [snappedf(x.x, 0.01), snappedf(x.y, 0.01), snappedf(x.z, 0.01)]
	if x is PackedVector2Array or x is Array:
		var o := []
		for a in x: o.append(_v(a))
		return o
	if x is Dictionary:
		var d := {}
		for k in x: d[str(k)] = _v(x[k])
		return d
	if x is float: return snappedf(x, 0.001)
	if x is int or x is String or x is bool: return x
	return str(x)

func _ic(p: Vector2) -> bool:
	return p.x > XA and p.x < XB and p.y > ZA and p.y < ZB

func _kutular(kok: Node) -> Array:
	var o := []
	for c: CollisionShape3D in kok.find_children("*", "CollisionShape3D", true, false):
		if c.shape == null or c.shape is HeightMapShape3D: continue
		var t := c.transform
		var p := c.get_parent()
		while p is Node3D and p != _dunya:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		if not _ic(Vector2(t.origin.x, t.origin.z)): continue
		var s := c.shape
		var r := {"o": _v(t.origin), "x": _v(t.basis.x), "y": _v(t.basis.y), "z": _v(t.basis.z)}
		if s is BoxShape3D: r["k"] = _v((s as BoxShape3D).size)
		elif s is CylinderShape3D: r["s"] = [(s as CylinderShape3D).radius, (s as CylinderShape3D).height]
		elif s is ConvexPolygonShape3D:
			var a := AABB((s as ConvexPolygonShape3D).points[0], Vector3.ZERO)
			for q in (s as ConvexPolygonShape3D).points: a = a.expand(q)
			r["d"] = _v([a.position, a.end])
		elif s is ConcavePolygonShape3D:
			var f := (s as ConcavePolygonShape3D).get_faces()
			var a := AABB(f[0], Vector3.ZERO)
			for q in f: a = a.expand(q)
			r["u"] = _v([a.position, a.end])
		o.append(r)
	return o

func _yaz(ad: String, v: Variant) -> void:
	var f := FileAccess.open(cikti + ad, FileAccess.WRITE)
	f.store_string(JSON.stringify(v))
	f.close()

func _kos() -> void:
	_dunya = IstDunya.build(self)
	_dunya.process_mode = Node.PROCESS_MODE_DISABLED
	var s := IstSehir.active
	var h := []
	var z := ZA
	while z <= ZB:
		var sat := []
		var x := XA
		while x <= XB:
			sat.append(snappedf(IstGeo.h(x, z), 0.01) if not IstGeo.su(x, z) else -9.0)
			x += 2.0
		h.append(sat)
		z += 2.0
	_yaz("h.json", {"x0": XA, "z0": ZA, "adim": 2.0, "h": h})
	var mh := []
	z = ZA
	while z <= ZB:
		var sat := []
		var x := XA
		while x <= XB:
			var m := IstGeo.mahalle(x, z)
			sat.append("%s|%s|%s" % [m["ad"], m["tur"], m["alt"]])
			x += 4.0
		mh.append(sat)
		z += 4.0
	_yaz("mah.json", mh)
	var it_o := []
	for it: Dictionary in s.items:
		var p: Vector3 = it["pos"]
		if not _ic(Vector2(p.x, p.z)): continue
		if it["have"][0] == null: s._build(it, 0)
		var n: Node = it["have"][0]
		var g := []
		if n != null:
			for mi: Node in n.find_children("*", "VisualInstance3D", true, false):
				g.append(mi.get_class())
		var kl := {}
		for c in g: kl[c] = int(kl.get(c, 0)) + 1
		it_o.append({"id": it["id"], "mod": it.get("mod", ""), "p": _v(p), "yaw": it.get("yaw", 0.0), "k": it.get("k", 1.0), "r": it["r"], "hat": it.has("hat"), "gm": it.has("gm"), "carp": _kutular(n) if n != null else [], "cizim": kl})
	_yaz("item.json", it_o)
	_yaz("sabit.json", _kutular(_dunya))
	var ev := []
	for c: Dictionary in s._cells0:
		if c["col"] != null:
			c["col"].free()
			c["col"] = null
		c["up"] = true
		s._cell_col(c)
		ev.append_array(_kutular(c["col"]))
		c["col"].free()
		c["col"] = null
		c["up"] = false
	_yaz("ev.json", ev)
	var d := IstMahalleDoku.aktif as IstMahalleDoku
	var sk = d.sk
	var dk := []
	for ck: Vector2i in d._cells:
		var cd: Dictionary = d._cells[ck]
		d._is_yap([ck, 2])
		if cd["body"] != null:
			dk.append_array(_kutular(cd["body"]))
	_yaz("oge.json", dk)
	var dv := []
	for ck: Vector2i in d._duvar_cells:
		for bx: Array in d._duvar_cells[ck]["boxes"]:
			var t: Transform3D = bx[0]
			if _ic(Vector2(t.origin.x, t.origin.z)):
				dv.append({"o": _v(t.origin), "x": _v(t.basis.x), "z": _v(t.basis.z), "k": _v(bx[1])})
	_yaz("duvar.json", dv)
	for ad: String in ["streets", "houses", "doku", "meydan", "avlu", "oge", "eser_meydan", "zemin_ek"]:
		var l: Variant = sk.get(ad)
		_yaz("sk_%s.json" % ad, _v(l))
	var oc := []
	var ri := []
	z = ZA
	while z <= ZB:
		var sat := []
		var x := XA
		while x <= XB:
			sat.append(sk.cell(x, z))
			x += 1.0
		oc.append(sat)
		z += 1.0
	_yaz("occ.json", {"x0": XA, "z0": ZA, "adim": 1.0, "occ": oc})
	print("SONDA BITTI")
	get_tree().quit()
