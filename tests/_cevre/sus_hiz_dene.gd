extends Node3D
## Süs ve ahşap parçalarının eski/yeni kıyası (görüntüsüz): aynı girdiyle kurulan ağaç, ağ, çarpışma ve üst veri bit bit aynı mı, kaç ms?
##   bash C:/oyun/arac/bassiz_yayin.sh res://tests/_cevre/sus_hiz_dene.tscn [--hal=direk,tezgah]
## Eski hâl: tests/_cevre/sus_eski/*.gd (28 Aralık kaydı, 849a43aa6)
const EM := preload("res://tests/_cevre/sus_eski/mutfak.gd")
const ED := preload("res://tests/_cevre/sus_eski/dressing.gd")
const EP := preload("res://tests/_cevre/sus_eski/props.gd")
const ES := preload("res://tests/_cevre/sus_eski/scenery.gd")
const YM := preload("res://scripts/level/mutfak.gd")
const AgIs := preload("res://scripts/level/ag_is.gd")

var _fark := 0
var _top := [0.0, 0.0]


func _ag_ozet(m: Mesh) -> String:
	if m == null:
		return "yok"
	var o: Array = [m.get_class(), m.get_aabb()]
	if m is ArrayMesh:
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var bos := 0
			for d: Variant in a:
				bos += 0 if d == null else d.size()
			o.append([(m as ArrayMesh).surface_get_format(s), bos, hash(var_to_bytes(a))])
	for k in m.get_meta_list():
		var v: Variant = m.get_meta(k)
		o.append([k, v.size() if v is PackedVector3Array else 0, hash(var_to_bytes(v)) if not v is Object else 0])
	return str(o)


func _ozet(n: Node, yol: String, cik: PackedStringArray) -> void:
	var s := "%s %s" % [yol, n.get_class()]
	if n is Node3D:
		s += " %s v%s" % [var_to_str((n as Node3D).transform), (n as Node3D).visible]
	if n is GeometryInstance3D:
		s += " g%d r%.2f/%.2f" % [n.cast_shadow, n.visibility_range_begin, n.visibility_range_end]
		s += " m=" + str((n.material_override.get_class() + str(n.material_override.get("albedo_color")) + str(n.material_override.get("cull_mode")) + str(n.material_override.get("uv1_scale")) + str(n.material_override.get("albedo_texture") != null)) if n.material_override else "yok")
	if n is MeshInstance3D:
		s += " " + _ag_ozet(n.mesh)
	elif n is MultiMeshInstance3D:
		s += " mm%d " % n.multimesh.instance_count + _ag_ozet(n.multimesh.mesh)
	elif n is CollisionShape3D and n.shape:
		var sh: Shape3D = n.shape
		if sh is ConvexPolygonShape3D:
			s += " kabuk%d" % hash(var_to_bytes(Transform3D.IDENTITY * (sh as ConvexPolygonShape3D).points))      # −0 ile 0 bir sayılır
		elif sh is BoxShape3D:
			s += " kutu" + var_to_str(sh.size)
		else:
			s += " " + sh.get_class()
	for k in n.get_meta_list():
		var v: Variant = n.get_meta(k)
		s += " %s=%d" % [k, 0 if v is Object or String(k) in ["yigin", "esya"] else hash(var_to_bytes(v))]
	cik.append(s)
	var i := 0
	for c in n.get_children():
		_ozet(c, yol + "/%d" % i, cik)
		i += 1


func _hal(ad: String, eski: Callable, yeni: Callable, tur := 3) -> void:
	var en := [INF, INF]
	var oz: Array = [PackedStringArray(), PackedStringArray()]
	for t in tur:
		for k in 2:
			var kok := Node3D.new()
			add_child(kok)
			var t0 := Time.get_ticks_usec()
			(eski if k == 0 else yeni).call(kok)
			AgIs.hepsini_bitir()
			en[k] = minf(en[k], (Time.get_ticks_usec() - t0) / 1000.0)
			if t == 0:
				_ozet(kok, "", oz[k])
			kok.free()
	_top[0] += en[0]
	_top[1] += en[1]
	var ayni: bool = oz[0] == oz[1]
	print("SUSHIZ %-14s eski %8.2f ms  yeni %8.2f ms  %s  (%d düğüm)" % [ad, en[0], en[1], "AYNI" if ayni else "FARKLI", oz[0].size()])
	if not ayni:
		_fark += 1
		var y := 0
		for i in maxi(oz[0].size(), oz[1].size()):
			var a: String = oz[0][i] if i < oz[0].size() else "-"
			var b: String = oz[1][i] if i < oz[1].size() else "-"
			if a != b and y < 3:
				y += 1
				print("  E ", a.left(420))
				print("  Y ", b.left(420))


func _yaz_ic(ad: String, eski: bool, t0: int) -> void:
	print("SUSIC %s %s %.1f ms" % [ad, "eski" if eski else "yeni", (Time.get_ticks_usec() - t0) / 1000.0])


func _ready() -> void:
	var sec: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hal="):
			sec = a.get_slice("=", 1).split(",")
	var var_mi := func(ad: String) -> bool: return sec.is_empty() or ad in sec
	print("SUSHIZ basladi ", Time.get_ticks_msec(), " motor=", "yayin" if not OS.is_debug_build() else "gelistirme")
	# Isınma: ortak ağlar, dokular ve malzemeler (iki tarafta da bir kez üretilir)
	for M: GDScript in [EM, YM]:
		M.damar_mat()
		M.bez_mat()
		M.kalas_ag()
		M.sepet_ag()
	var rn := RandomNumberGenerator.new()
	rn.seed = 4
	var duz: Array = []
	var kaz: Array = []
	var odun: Array = []
	var gemi: Array = []
	for i in 150:
		var p := Vector3(rn.randf_range(-20, 20), 0, rn.randf_range(-20, 20))
		var u := p + Vector3(rn.randf_range(-0.6, 0.6), rn.randf_range(0.5, 5.0), rn.randf_range(-0.6, 0.6))
		duz.append([p, u, rn.randf_range(0.02, 0.12)])
		kaz.append([p, u, rn.randf_range(0.04, 0.12), rn.randf_range(0.1, 0.4)])
		odun.append([p, u, rn.randf_range(0.04, 0.12), 0.0, Color("6f5b45").lightened(rn.randf() * 0.2)])
		if i < 4:
			gemi.append([p, p + Vector3(0.2, 12.0 + i, 0.3), 0.14 + i * 0.02, 0.0, null, true])
			gemi.append([p, p + Vector3(3.0, 0.1, 0.3), 0.08])
	var MS: Array = [EM, YM]
	if var_mi.call("direk"):
		for q: Array in [["direk", duz], ["kazik", kaz], ["odun", odun], ["gemi", gemi]]:
			var f: Array = MS.map(func(M: GDScript) -> Callable: return func(k: Node3D) -> void: M.direkler(k, q[1], Color("8a6844"), 7))
			_hal(q[0], f[0], f[1])
		var fi: Array = MS.map(func(M: GDScript) -> Callable: return func(k: Node3D) -> void: M.odun_istifi(k, Vector3(2.4, 1.1, 0.8), 3))
		_hal("istif", fi[0], fi[1])
	if var_mi.call("dizi"):
		var fd: Array = MS.map(func(M: GDScript) -> Callable: return func(k: Node3D) -> void:
			var r2 := RandomNumberGenerator.new()
			r2.seed = 5603
			for i in 5:
				var m := ArrayMesh.new()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, M.direk_dizileri(kaz, 30 * i, 30 * (i + 1), Color("9a9458"), r2))
				var mi := MeshInstance3D.new()
				mi.mesh = m
				k.add_child(mi))
		_hal("dizi", fd[0], fd[1])
	if var_mi.call("tezgah"):
		var i := 0
		for tur: String in ["meyve", "sebze", "ekmek", "balik", "kap"]:
			i += 1
			var th := 40 + i
			var f: Array = MS.map(func(M: GDScript) -> Callable: return func(k: Node3D) -> void: M.tezgah_kur(k, Color("8a2b22"), tur, th))
			_hal("tezgah_" + tur, f[0], f[1])
		var fg: Array = MS.map(func(M: GDScript) -> Callable: return func(k: Node3D) -> void: M.golgelik(k, Vector3(1, 0, 2), Vector2(2.4, 1.7), Color("8a2b22"), 1.0, 5))
		_hal("golgelik", fg[0], fg[1])
	if var_mi.call("ufak"):
		for q: Array in [["zirh", func(M: GDScript, k: Node3D) -> void: M.zirh_askisi(k, 2, 11)], ["bilegi", func(M: GDScript, k: Node3D) -> void: M.bilegi(k)],
				["yalak", func(M: GDScript, k: Node3D) -> void: M.yalak(k, Transform3D(Basis(Vector3.UP, 0.4), Vector3(2, 0, 1)), false)],
				["yalak_tas", func(M: GDScript, k: Node3D) -> void: M.yalak(k, Transform3D(Basis(Vector3.UP, 0.4), Vector3(2, 0, 1)), true)],
				["ocak", func(M: GDScript, k: Node3D) -> void: M.ocak(k, Transform3D(Basis(Vector3.UP, 0.4), Vector3(2, 0, 1)))],
				["mangal", func(M: GDScript, k: Node3D) -> void: M.demir_mangal(k, Vector3(2, 0, 1), 3)],
				["tente", func(M: GDScript, k: Node3D) -> void: M.tente(k, Vector3(2, 0, 1), Vector2(6, 4))],
				["ortu", func(M: GDScript, k: Node3D) -> void: M.ortu(k, Vector3(2, 0, 1), Vector2(2.2, 0.9))],
				["manto", func(M: GDScript, k: Node3D) -> void: M.manto(k, 2.4, 2.0, true, 3)]]:
			var is_: Callable = q[1]
			_hal(q[0], is_.bind(EM).unbind(0) if false else func(k: Node3D) -> void: is_.call(EM, k), func(k: Node3D) -> void: is_.call(YM, k))
	if var_mi.call("cati"):
		for b: Vector3 in [Vector3(5, 1.6, 7), Vector3(8.2, 2.4, 11.5), Vector3(3.1, 1.0, 3.4)]:
			var kur := func(P: Object, k: Node3D) -> void:
				var mi := MeshInstance3D.new()
				mi.mesh = P.cati_ag(b, Color(0.62, 0.3, 0.2))
				k.add_child(mi)
			_hal("cati_%.0f" % b.x, func(k: Node3D) -> void: kur.call(EP, k), func(k: Node3D) -> void: kur.call(Props as Object, k))
	if var_mi.call("dressing"):
		var kur := func(D: GDScript, k: Node3D) -> void:
			var d: RefCounted = D.new(77)
			d.kagni = true
			for i in 9:
				d.at(Vector3(i * 6.0, 0, 3.0 * (i % 3)), i * 0.7)
				d.stall(Vector3.ZERO, Color("8a2b22"))
				d.at(Vector3(i * 6.0, 0, 20.0), i * 0.3)
				for ad: String in ["picket", "hay", "chests", "armor_stand", "grindstone", "hearth", "spear_rack", "net", "bollard"]:
					d.call(ad, Vector3(0, 0, 3.0))
				d.prism(Vector3(5.0 + i * 0.4, 1.6, 7.0), Vector3(0, 4, 0), Color(0.62, 0.3, 0.2))
			var t0 := Time.get_ticks_usec()
			d.build(k)
			_yaz_ic("Dressing.build", D == ED, t0)
		_hal("dressing", func(k: Node3D) -> void: kur.call(ED, k), func(k: Node3D) -> void: kur.call(Dressing, k), 2)
	if var_mi.call("arkada"):      # oyun sürerken kurulan tezgâh: çağıran kare ne kadar sürer, ağlar kaç karede gelir, sonuç aynı mı
		for tur: String in ["meyve", "ekmek", "balik"]:
			var iki: Array = [PackedStringArray(), PackedStringArray()]
			for k in 2:
				var kok := Node3D.new()
				add_child(kok)
				var t0 := Time.get_ticks_usec()
				(EM if k == 0 else YM).tezgah_kur(kok, Color("8a2b22"), tur, 44)
				var ms := (Time.get_ticks_usec() - t0) / 1000.0
				var kare := 0
				var en := 0.0
				while not AgIs._sonra.is_empty():
					await get_tree().process_frame
					kare += 1
					if kare > 1:      # ilk ara, bu kareden önceki işi (eski kurulum, özet) de sayar
						en = maxf(en, get_process_delta_time() * 1000.0)
				_ozet(kok, "", iki[k])
				iki[k].sort()
				print("SUSHIZ arkada_%s %s cagiran kare %.1f ms, aglar %d karede (en uzun kare %.0f ms)" % [tur, "eski" if k == 0 else "yeni", ms, kare, en])
				kok.free()
			var soy := func(l: PackedStringArray) -> Array: return Array(l).map(func(x: String) -> String: return x.get_slice(" ", 1) + x.substr(x.find(" ")))
			var a: Array = soy.call(iki[0])
			var b: Array = soy.call(iki[1])
			a.sort()
			b.sort()
			if a != b:
				_fark += 1
			print("SUSHIZ arkada_%s %s" % [tur, "AYNI" if a == b else "FARKLI"])
	if "parca" in sec:      # Dressing.build'in payları: tek tür eşyadan 9 tane
		for ad: String in ["stall", "picket", "hay", "chests", "armor_stand", "grindstone", "hearth", "spear_rack", "net", "bollard", "cati"]:
			for D: GDScript in [ED, Dressing, ED, Dressing]:
				var k := Node3D.new()
				add_child(k)
				var d: RefCounted = D.new(77)
				d.kagni = true
				var t0 := Time.get_ticks_usec()
				for i in 9:
					d.at(Vector3(i * 6.0, 0, 3.0 * (i % 3)), i * 0.7)
					if ad == "cati":
						d.prism(Vector3(5.0 + i * 0.4, 1.6, 7.0), Vector3(0, 4, 0), Color(0.62, 0.3, 0.2))
					elif ad == "stall":
						d.stall(Vector3.ZERO, Color("8a2b22"))
					else:
						d.call(ad, Vector3.ZERO)
				_yaz_ic(ad + " yaz", D == ED, t0)
				t0 = Time.get_ticks_usec()
				d.build(k)
				_yaz_ic(ad + " kur", D == ED, t0)
				k.free()
	if var_mi.call("pisir"):
		var kur := func(P: Object, k: Node3D) -> void:
			var r2 := RandomNumberGenerator.new()
			r2.seed = 9
			for i in 160:
				var p := Vector3(r2.randf_range(-20, 20), 0, r2.randf_range(-20, 20))
				var d := Vector3(0, r2.randf() * 360.0, r2.randf() * 20.0)
				var c := Color.from_hsv(0.08, 0.4, 0.3 + r2.randf() * 0.4)
				Props.box(k, Vector3(0.4 + r2.randf(), 0.5, 0.7), p, c, d)
				var y := Props.cyl(k, 0.3, 0.9, p + Vector3(1, 0, 0), c)
				if i % 4 == 0:
					P.make_solid(y, 0.9 if i % 8 == 0 else 1.0)
				if i % 40 == 0:
					Props.prism(k, Vector3(4, 1.4, 5), p, Color(0.62, 0.3, 0.2))
			var t0 := Time.get_ticks_usec()
			P.bake_static(k, k.get_children())
			_yaz_ic("bake_static", P == EP, t0)
		_hal("pisir", func(k: Node3D) -> void: kur.call(EP, k), func(k: Node3D) -> void: kur.call(Props as Object, k), 2)
	if var_mi.call("ordugah"):
		var av: Array = [Rect2(-20, -20, 40, 40)]
		var h := func(x: float, z: float) -> float: return sin(x * 0.05) * 0.6 + cos(z * 0.04) * 0.5
		_hal("ordugah", func(k: Node3D) -> void: ES.camp(k, Vector3.ZERO, 30.0, 110.0, 90, av, h, 5), func(k: Node3D) -> void: Scenery.camp(k, Vector3.ZERO, 30.0, 110.0, 90, av, h, 5), 2)
	print("SUSHIZ TOPLAM eski %.1f yeni %.1f fark=%d %s" % [_top[0], _top[1], _fark, "PASS" if _fark == 0 else "FAIL"])
	get_tree().quit()
