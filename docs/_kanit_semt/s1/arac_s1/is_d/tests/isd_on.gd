extends Node3D
# yardımcı D önizleme dökümü. mod=vitrin sahne=json out=klasör | mod=dunya bolge=ad:x0,z0,x1,z1;… out=klasör
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const KAT := ["9a8d74","8b8575","9e927d","857b69","9e9b94","8f4a35","a06a4c","958871","857a67","77705f","cccccc","cccccc","cccccc","7a6850","cccccc","6b5a46","1e1b19","cccccc","7a6b54","5f5140","76704a","454241","cccccc","7d6a48"]
var _pal: Array = []

func _ready() -> void:
	_kos.call_deferred()

## Başsız sürücü MultiMesh yerini saklamaz: yalnız bellekte, iki betiğin dizim işlevine örnek listesini düğüme yazan satır eklenir
func _yama(yol: String, once: String, sonra: String) -> void:
	var s: GDScript = load(yol)
	if not once in s.source_code:
		print("YAMA TUTMADI ", yol)
	s.source_code = s.source_code.replace(once, once + sonra)
	var h := s.reload(true)
	if h != OK: print("YAMA HATA ", h)

func _kos() -> void:
	_yama("res://scripts/world/ist/semt/semt_kur.gd", "	mi.multimesh = mm\n", "	mi.set_meta(\"xs\", l.map(func(d: Array) -> Array: return [Transform3D((d[1] as Transform3D).basis, (d[1] as Transform3D).origin - c), float(d[0].get(\"ton\", 0.0))]))\n")
	_yama("res://scripts/world/ist/semt/ozel_mese.gd", "			mi.multimesh = mm\n", "			mi.set_meta(\"xs\", l.map(func(d: Array) -> Array: return [Transform3D((d[0] as Transform3D).basis, (d[0] as Transform3D).origin - c), float(d[1])]))\n")
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var im: Image = (load("res://assets/ist3d/doku/ist_palet.png") as Texture2D).get_image()
	for i in 128:
		_pal.append(im.get_pixel(i, 0))
	DirAccess.make_dir_recursive_absolute(arg["out"])
	if arg["mod"] == "vitrin":
		for kr: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(arg["sahne"])):
			var kok := Node3D.new()
			add_child(kok)
			var x := 0.0
			for ad: String in kr["parca"]:
				var n := Node3D.new()
				kok.add_child(n)
				var t0 := Time.get_ticks_usec()
				if ":" in ad:
					var q := ad.split(":")
					load("res://tests/_ist/isd_vitrin.gd").call("kur", n, q[0], q[1])
				else:
					var d := Kit.dugum(ad, int(kr.get("k", 0)))
					if d == null: print("YOK ", ad); continue
					n.add_child(d)
				var ab := AABB()
				var ilk := true
				var uc := 0
				var ko := 0
				for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
					if g.visibility_range_begin > 0.0:
						g.set_meta("atla", true)
						continue
					var bb := _xf(g, n) * g.get_aabb()
					ab = bb if ilk else ab.merge(bb)
					ilk = false
					var m := _ag(g)
					if m != null:
						for si in m.get_surface_count():
							var c: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1
							uc += c * m.surface_get_array_index_len(si) / 3
							ko += m.surface_get_array_len(si)
				n.position.x = x - ab.position.x
				x += ab.size.x + float(kr.get("aralik", 1.0))
				print("ON %s kutu=%s..%s ucgen=%d kose=%d ms=%.1f" % [ad, ab.position.snapped(Vector3.ONE * 0.01), ab.end.snapped(Vector3.ONE * 0.01), uc, ko, (Time.get_ticks_usec() - t0) / 1000.0])
			_yaz(kok, String(arg["out"]).path_join(kr["ad"] + ".bin"), Callable())
			kok.free()
	else:
		var dunya := IstDunya.build(self)
		var semt: Node3D = IstSehir.active.get_node_or_null("Semt")
		if semt == null:
			print("SEMT YOK")
		var top := {}
		for o in semt.get_children():
			var uc := [0, 0, 0]
			var ko := 0
			var gor := {}
			var gl: Array = o.find_children("*", "GeometryInstance3D", true, false)
			if o is GeometryInstance3D: gl.append(o)
			for g: GeometryInstance3D in gl:
				var m := _ag(g)
				if m == null: continue
				var c: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1
				for si in m.get_surface_count():
					uc[0 if g.visibility_range_begin <= 0.0 else 1] += c * m.surface_get_array_index_len(si) / 3
					if not gor.has(m):
						ko += m.surface_get_array_len(si)
				gor[m] = true
			print("ONDUNYA %s dugum=%d ucgen_ince=%d ucgen_kaba=%d ag=%d ag_kose=%d" % [o.name, gl.size(), uc[0], uc[1], gor.size(), ko])
		if arg.has("butce"):
			var kam: Array = JSON.parse_string(FileAccess.get_file_as_string(arg["butce"]))
			var cam := Camera3D.new()
			add_child(cam)
			for kk: Dictionary in kam:
				var w2 := IstGeo.w2(kk["e"], kk["n"])
				cam.position = Vector3(w2.x, IstGeo.h(w2.x, w2.y) + float(kk["goz"]), w2.y)
				cam.rotation = Vector3(deg_to_rad(float(kk["egim"])), -deg_to_rad(float(kk["yon"])), 0)
				cam.fov = kk["fov"]
				cam.far = 2000.0
				var pl := cam.get_frustum()
				var sat := ""
				for o in semt.get_children():
					var ci := 0
					var uu := 0
					var pr := {}
					for g: GeometryInstance3D in o.find_children("*", "GeometryInstance3D", true, false):
						var m := _ag(g)
						if m == null or not g.is_visible_in_tree(): continue
						var ab: AABB = g.global_transform * g.get_aabb()
						var d := cam.position.distance_to(ab.get_center())
						if d < g.visibility_range_begin or (g.visibility_range_end > 0.0 and d > g.visibility_range_end): continue
						if not g.visibility_parent.is_empty():
							var up := g.get_node(g.visibility_parent) as GeometryInstance3D
							var au: AABB = up.global_transform * up.get_aabb()
							if cam.position.distance_to(au.get_center()) >= up.visibility_range_begin: continue
						var ic := true
						for q: Plane in pl:
							if q.distance_to(ab.get_support(-q.normal)) > 0.0: ic = false
						if not ic: continue
						var c: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1
						ci += m.get_surface_count()
						var u := 0
						for si in m.get_surface_count(): u += c * m.surface_get_array_index_len(si) / 3
						uu += u
						var an := String(g.name).rstrip("0123456789_")
						pr[an] = pr.get(an, Vector2i.ZERO) + Vector2i(1, u)
					if ci > 0: sat += " %s=%d/%dk" % [String(o.name).trim_prefix("ozel_"), ci, uu / 1000]
					if ci > 60:
						var l2 := pr.keys()
						l2.sort_custom(func(a: String, b: String) -> bool: return pr[a].y > pr[b].y)
						print("BUTCEP ", kk["ad"], " ", o.name, " ", l2.slice(0, 14).map(func(a: String) -> String: return "%s:%d/%dk" % [a, pr[a].x, pr[a].y / 1000]))
				print("BUTCE ", kk["ad"], sat)
		if true:
			var M2 = load("res://scripts/world/ist/semt/ozel_mese.gd")
			var l := []
			var tk := 0
			var ti := 0
			for a: String in M2._ag:
				var kk: int = M2._ag[a].surface_get_array_len(0) if M2._ag[a] else 0
				var ii: int = M2._ag[a].surface_get_array_index_len(0) if M2._ag[a] else 0
				tk += kk
				ti += ii
				l.append([kk, ii / 3, a])
			l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			print("AGIM toplam ag=%d kose=%d ucgen=%d bayt=%d" % [l.size(), tk, ti / 3, tk * 32 + ti * 2])
			for q: Array in (l if arg.has("butce") else l.slice(0, 45)):
				print("AGIM ", q)
		if arg.has("dbg"):
			var M = load("res://scripts/world/ist/semt/ozel_mese.gd")
			for id: String in ["mese_0_0", "mese_3_0", "konstantin", "tauri", "amastrianon", "hipodrom", "buyuk_saray"]:
				var X: Transform3D = M.eser_xf(id)
				var h: Array = {"mese_0_0": [9.0, 42.0], "mese_3_0": [9.0, 40.0], "konstantin": [44.0, 30.0], "tauri": [36.0, 27.0], "amastrianon": [21.0, 18.0], "hipodrom": [30.0, 95.0], "buyuk_saray": [30.0, 30.0]}[id]
				print("DBG ", id)
				for j in 9:
					var sat := ""
					for i in 7:
						var w := X * Vector3(h[0] * (i - 3) / 3.0, 0, h[1] * (j - 4) / 4.0)
						sat += " %6.2f/%6.2f%s" % [M.zy(w.x, w.z) - X.origin.y, IstGeo.h(w.x, w.z) - X.origin.y, ".y2#S5a"[clampi(IstSehir.sokak.cell(w.x, w.z), 0, 6)]]
					print(sat)
			for a: Array in M.SIRA:
				var u: Vector2 = (a[1] - a[0]).normalized()
				var d3 := Vector3(u.x, 0, u.y)
				var N: Vector3 = d3.cross(Vector3.UP) * float(a[2])
				for der: float in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]:
					var sat := ""
					for i in int((a[0] as Vector2).distance_to(a[1])):
						var w: Vector3 = Vector3(a[0].x, 0, a[0].y) + d3 * i - N * (float(a[3]) + der)
						sat += "E" if M._evde(IstSehir.sokak, w.x, w.z, 0.35) else ".y2#S5a"[clampi(IstSehir.sokak.cell(w.x, w.z), 0, 6)]
					print("SIRA %s %.0f %s" % [a[0], der, sat])
		if arg.has("yollar"):
			var si := 0
			for st: Dictionary in IstSehir.sokak.streets:
				if String(st["tur"]) in ["mese"]:
					var l: Array = []
					for p: Vector2 in (st.get("pts", st.get("pl", PackedVector2Array()))): l.append("%.1f,%.1f" % [p.x, p.y])
					print("YOL %d w=%s ad=%s %s %s" % [si, st.get("w"), st.get("ad"), st.keys() if si == 0 else "", " ".join(l)])
				si += 1
		for a: String in String(arg.get("harita", "")).split(";", false):
			var k := a.split_floats(",")       # x0,z0,x1,z1,adım: hücre haritası
			var M = load("res://scripts/world/ist/semt/ozel_mese.gd")
			print("HARITA ", a)
			var z := k[1]
			while z < k[3]:
				var sat := ""
				var x := k[0]
				while x < k[2]:
					var c := IstSehir.sokak.cell(x, z)
					sat += "E" if M._evde(IstSehir.sokak, x, z, 0.0) else ".y2#S5a"[clampi(c, 0, 6)]
					x += k[4]
				print("%8.1f %s" % [z, sat])
				z += k[4] * 2.0
		var kj := {}
		for kk: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(String(arg["out"]).path_join("../is_d_kam.json"))):   # KAMY
			var kx := float(kk["e"]) * 0.35
			var kz := -float(kk["n"]) * 0.35
			kj[kk["ad"]] = [kx, IstGeo.h(kx, kz) + float(kk["goz"]), kz, kk["yon"], kk["egim"], kk["fov"]]
		var kf := FileAccess.open(String(arg["out"]).path_join("kam_y.json"), FileAccess.WRITE)
		kf.store_string(JSON.stringify(kj))
		kf.close()
		for b: String in String(arg["bolge"]).split(";", false):
			var ad := b.get_slice(":", 0)
			var k := b.get_slice(":", 1).split_floats(",")
			var r := Rect2(minf(k[0], k[2]), minf(k[1], k[3]), absf(k[2] - k[0]), absf(k[3] - k[1]))
			var kok2 := Node3D.new()
			add_child(kok2)
			_zemin(kok2, r)
			_evler(kok2, r)
			var sy := get_tree().root.find_child("SemtYol", true, false)      # SEMTYOL_ON
			if sy != null:
				for q: Vector2i in sy._alt[0]:
					for e: Array in sy._alt[0][q]:
						if r.has_point(Vector2((e[1] as Transform3D).origin.x, (e[1] as Transform3D).origin.z)):
							var my := MeshInstance3D.new()
							my.mesh = sy.Kit.ag(e[0], 1)
							my.transform = e[1]
							kok2.add_child(my)
			_yaz([semt, kok2], String(arg["out"]).path_join(ad + ".bin"), func(p: Vector3) -> bool: return r.has_point(Vector2(p.x, p.z)))
			kok2.free()
	print("ON BITTI")
	get_tree().quit(0)

func _zemin(kok: Node3D, r: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var M = load("res://scripts/world/ist/semt/ozel_mese.gd")
	var g := 2.0
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			var c := IstSehir.sokak.cell(x + 1.0, z + 1.0)
			st.set_color([Color("8a8468"), Color("8b7d66"), Color("93866c"), Color("7a6f58"), Color("555555"), Color("a08a60"), Color("7f8a5a")][clampi(c, 0, 6)])
			st.set_normal(Vector3.UP)
			for q: Vector2 in [Vector2(0, 0), Vector2(g, 0), Vector2(g, g), Vector2(0, 0), Vector2(g, g), Vector2(0, g)]:
				st.add_vertex(Vector3(x + q.x, M.zy(x + q.x, z + q.y) if c != 3 else IstGeo.h(x + q.x, z + q.y) - 0.02, z + q.y))
			z += g
		x += g
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.set_meta("renkli", true)
	kok.add_child(mi)

func _evler(kok: Node3D, r: Rect2) -> void:
	for h: Dictionary in IstSehir.sokak.houses:
		var c: Vector2 = h["c"]
		if not r.has_point(c): continue
		var d := IstEvler.dims(int(h["v"]))
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(d.x, 6.5, d.z)
		mi.mesh = b
		mi.position = Vector3(c.x, IstGeo.h(c.x, c.y) + 2.0, c.y)
		mi.rotation.y = float(h["yaw"])
		kok.add_child(mi)

func _xf(n: Node, kok: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != kok:
		if n is Node3D: t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

func _ag(g: Node) -> Mesh:
	if g is MeshInstance3D: return g.mesh
	if g is MultiMeshInstance3D and g.multimesh != null: return g.multimesh.mesh
	return null

func _yaz(kokler: Variant, y: String, filtre: Callable) -> void:
	var mt := {}
	var ml: Array = []
	var il: Array = []
	for kok: Node in (kokler if kokler is Array else [kokler]):
		var gl: Array = kok.find_children("*", "GeometryInstance3D", true, false)
		for g: GeometryInstance3D in gl:
			if g.visibility_range_begin > 0.0 or g.has_meta("atla") or g.layers == 0: continue
			var m := _ag(g)
			if m == null or m.get_surface_count() == 0: continue
			var t := _xf(g, null)
			var xs: Array = []
			if g is MultiMeshInstance3D:
				for d: Array in g.get_meta("xs", []):
					var w: Transform3D = t * (d[0] as Transform3D)
					if filtre.is_valid() and not filtre.call(w.origin): continue
					xs.append([w, d[1]])
			else:
				if filtre.is_valid() and not filtre.call(t * g.get_aabb().get_center()): continue
				xs.append([t, 0.5])
			if xs.is_empty(): continue
			for si in m.get_surface_count():
				var a := [m, si]
				if not mt.has(a):
					mt[a] = ml.size()
					ml.append([m, si, g.has_meta("renkli")])
				for w in xs: il.append([mt[a], w[0], w[1]])
	var f := FileAccess.open(y, FileAccess.WRITE)
	f.store_32(ml.size())
	for a: Array in ml:
		var ar := (a[0] as Mesh).surface_get_arrays(a[1])
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var c0: Variant = ar[Mesh.ARRAY_CUSTOM0]
		var cl: Variant = ar[Mesh.ARRAY_COLOR]
		var o := PackedFloat32Array()
		o.resize(v.size() * 9)
		var kit: bool = c0 is PackedFloat32Array and c0.size() == v.size() and cl != null
		for i in v.size():
			var c := Color("a89f90")
			if a[2]: c = cl[i]
			elif kit:
				var kd := int(c0[i] + 0.5)
				var kt := kd & 31
				c = Color(KAT[mini(kt, 23)]) * (_pal[(kd >> 5) & 127] as Color)
				var vc: Color = cl[i]
				c = c * (0.8 + 0.4 * vc.a) * lerpf(0.35, 1.0, clampf(vc.r + vc.g, 0.0, 1.0)) * (1.0 - 0.45 * vc.b)
			elif cl != null and cl.size() == v.size():
				c = Color(0.36, 0.42, 0.22) * (0.6 + 0.4 * (cl[i] as Color).r)
			var q := i * 9
			o[q] = v[i].x; o[q + 1] = v[i].y; o[q + 2] = v[i].z
			o[q + 3] = n[i].x; o[q + 4] = n[i].y; o[q + 5] = n[i].z
			o[q + 6] = c.r; o[q + 7] = c.g; o[q + 8] = c.b
		f.store_32(v.size()); f.store_32(ix.size())
		f.store_buffer(o.to_byte_array()); f.store_buffer(ix.to_byte_array())
	f.store_32(il.size())
	for i: Array in il:
		var t: Transform3D = i[1]
		f.store_32(i[0])
		f.store_buffer(PackedFloat32Array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z, i[2]]).to_byte_array())
	f.close()
	print("ONYAZ %s ag=%d ornek=%d" % [y.get_file(), ml.size(), il.size()])
