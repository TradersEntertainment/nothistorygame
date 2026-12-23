extends Node3D
# yardımcı D: veri dökümü (yalnız çalışma kopyasında)
const ALAN := {
	"mese_d": Rect2(-440, -90, 280, 130), "tauri": Rect2(-640, -170, 200, 160), "phil": Rect2(-760, -290, 240, 190),
	"amast": Rect2(-900, -110, 160, 150), "hipo": Rect2(-260, -20, 330, 270)}

func _ready() -> void:
	_kos.call_deferred()

static func _r(v: float) -> float: return snappedf(v, 0.001)

func _kos() -> void:
	var dunya := IstDunya.build(self)
	var s := IstSehir.active
	var sk := IstSehir.sokak
	var dk = IstMahalleDoku.aktif
	var o := {"alan": {}}
	var evb := {}
	for ad: String in ALAN:
		var a: Rect2 = ALAN[ad]
		var d := {"rect": [a.position.x, a.position.y, a.size.x, a.size.y]}
		var occ: Array = []
		var zy: Array = []
		var hh: Array = []
		var z := a.position.y + 1.0
		while z < a.end.y:
			var st := ""
			var x := a.position.x + 1.0
			while x < a.end.x:
				st += str(sk.cell(x, z))
				zy.append(_r(dk._zy(x, z)))
				hh.append(_r(IstGeo.h(x, z)))
				x += 2.0
			occ.append(st)
			z += 2.0
		d["occ"] = occ; d["zy"] = zy; d["h"] = hh
		var ev: Array = []
		for hi in sk.houses.size():
			var h: Dictionary = sk.houses[hi]
			var c: Vector2 = h["c"]
			if a.has_point(c):
				var di := IstEvler.dims(int(h["v"]))
				var t := IstEvler.tasma(int(h["v"]), String(h["tip"]))
				ev.append([hi, _r(c.x), _r(c.y), _r(float(h["yaw"])), int(h["v"]), String(h["tip"]), _r(di.x), _r(di.y), _r(di.z), str(t), _r(IstGeo.h(c.x, c.y))])
		d["ev"] = ev
		for q: String in ["oge", "meydan", "avlu", "doku"]:
			var l: Array = []
			for g: Dictionary in sk.get(q):
				if a.has_point(g["c"]):
					l.append(str(g))
			d[q] = l
		var str_: Array = []
		for g: Dictionary in sk.streets:
			var pp: Array = []
			for p: Vector2 in g["pts"]:
				if a.has_point(p): pp.append([_r(p.x), _r(p.y)])
			if pp.size() > 0: str_.append({"tur": g["tur"], "ad": g["ad"], "w": g["w"], "pts": pp})
		d["street"] = str_
		o["alan"][ad] = d
	# eserler: ilkel döküm
	var es := {}
	for it: Dictionary in s.items:
		var id := String(it["id"])
		if not id in ["mese_0_0", "mese_3_0", "konstantin", "tauri", "amastrianon", "philadelphion", "kapitolion", "anemodoulion", "hipodrom", "buyuk_saray", "nea", "zeuksippos"] and not (id.begins_with("doku_") and Rect2(-260, -20, 330, 270).has_point(Vector2(it["pos"].x, it["pos"].z))):
			continue
		if it["have"][0] == null:
			s._build(it, 0)
		var n: Node3D = it["have"][0]
		var ho: Node3D = it["holder"]
		var l: Array = []
		for m in n.find_children("*", "VisualInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var p: Node = m
			var kati := false
			while p != null and p != ho:
				if p is Node3D: t = (p as Node3D).transform * t
				if p is StaticBody3D: kati = true
				p = p.get_parent()
			var ms := "?"
			var sz := []
			var renk := ""
			if m is MeshInstance3D:
				var me: Mesh = m.mesh
				if me is BoxMesh: ms = "kutu"; sz = [me.size.x, me.size.y, me.size.z]
				elif me is CylinderMesh: ms = "sil"; sz = [me.bottom_radius, me.top_radius, me.height, me.radial_segments]
				elif me is PrismMesh: ms = "prizma"; sz = [me.size.x, me.size.y, me.size.z]
				elif me is SphereMesh: ms = "kure"; sz = [me.radius, me.height]
				else:
					ms = me.get_class() if me != null else "yok"
					if me != null:
						var ab := me.get_aabb(); sz = [ab.position.x, ab.position.y, ab.position.z, ab.size.x, ab.size.y, ab.size.z, me.get_surface_count()]
				var mt = m.material_override
				if mt == null and me != null and me.get_surface_count() > 0: mt = me.surface_get_material(0)
				for k in Props._materials:
					if Props._materials[k] == mt: renk = k
			elif m is MultiMeshInstance3D:
				ms = "multi"; sz = [m.multimesh.instance_count]
				var ab2: AABB = m.multimesh.mesh.get_aabb(); sz.append_array([ab2.size.x, ab2.size.y, ab2.size.z])
			var e := t.basis.get_euler()
			l.append([ms, sz.map(func(v): return _r(v)), [_r(t.origin.x), _r(t.origin.y), _r(t.origin.z)], [_r(rad_to_deg(e.x)), _r(rad_to_deg(e.y)), _r(rad_to_deg(e.z))], [_r(t.basis.get_scale().x), _r(t.basis.get_scale().y), _r(t.basis.get_scale().z)], renk, int(kati), int((m as VisualInstance3D).layers)])
		var kt: Array = []
		for c: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
			var t := Transform3D.IDENTITY
			var p: Node = c
			while p != null and p != ho:
				if p is Node3D: t = (p as Node3D).transform * t
				p = p.get_parent()
			if c.shape is BoxShape3D:
				var bs: Vector3 = c.shape.size
				var eu := t.basis.get_euler()
				kt.append(["k", [_r(bs.x), _r(bs.y), _r(bs.z)], [_r(t.origin.x), _r(t.origin.y), _r(t.origin.z)], [_r(rad_to_deg(eu.x)), _r(rad_to_deg(eu.y)), _r(rad_to_deg(eu.z))]])
			elif c.shape is ConvexPolygonShape3D:
				var ab := AABB()
				var ilk := true
				for q in c.shape.points:
					var w: Vector3 = t * (q as Vector3)
					ab = AABB(w, Vector3.ZERO) if ilk else ab.expand(w)
					ilk = false
				kt.append(["d", [_r(ab.size.x), _r(ab.size.y), _r(ab.size.z)], [_r(ab.get_center().x), _r(ab.get_center().y), _r(ab.get_center().z)], [c.shape.points.size()]])
			else:
				kt.append([c.shape.get_class()])
		var hx := ho.transform
		es[id] = {"pos": [_r(hx.origin.x), _r(hx.origin.y), _r(hx.origin.z)], "yaw": _r(rad_to_deg(hx.basis.get_euler().y)), "k": it.get("k", 1.0), "r": it["r"], "cizim": l, "carp": kt, "data": str(it.get("data", {}))}
	o["eser"] = es
	var f := FileAccess.open(OS.get_environment("ISD_CIKTI"), FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	f.close()
	print("ISD BITTI")
	get_tree().quit(0)
