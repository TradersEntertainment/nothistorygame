extends RefCounted
## v2 Marmara suru: Altın Kapı'dan Sarayburnu'na tek sıra yüksek deniz suru, P16'nın Marmara diliyle (iri blok dip, tuğla kuşağı,
## içine gömülü mermer sütun gövdeleri, tuz ve yosun, dalgakıran kayası). Yalnız çizim: ölçü eski kurucudan okunur (IstMarmaraSur.dims,
## tower_xs, gate_xs, stair_pos), çarpışma, yürüme yolu, kule basamakları ve kapı ağızları eskisidir. Modül 5,0 m; dip 1,8 + 3 × 3,4 = 12 m.
## Yüz çerçevesi: yüzün dibinin ortası, +x yüz boyunca, +z dışarı.
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const SEMT := "Marmara suru"
const HAT := "marmara_suru"
const DUNYA := "v2"
const P := "kiyi_deniz_"
const PARCA := [P + "dip18_a", P + "dip18_b", P + "yuz34_a", P + "yuz34_b", P + "yuz34_c", P + "yuz34_d", P + "dis50_a", P + "dis50_b", P + "korkuluk50",
	P + "kule_a", P + "kule_b", P + "kapi_a", P + "kapi_b", P + "gecit", P + "kanat", P + "kaya50_a", P + "kaya50_b", P + "merdiven", "kiyi_ust31"]
const EN := 5.0
const SIRA := [[0.0, "dip18"], [1.8, "yuz34"], [5.2, "yuz34"], [8.6, "yuz34"]]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var se := IstSehir.active
	var o := Orgu.new()
	var t0 := Time.get_ticks_msec()
	var benim := {}
	var baska := {}
	for it: Dictionary in se.hat_items:
		var h := Vector2i(floori(it["pos"].x / IstSehir.HAT_CELL), floori(it["pos"].z / IstSehir.HAT_CELL))
		if String(it.get("hat", "")) != HAT:
			baska[h] = true
			continue
		benim[h] = true
		var id := String(it["id"])
		var xf := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
		if id.begins_with("kose_"):
			_kose(o, it, xf)
		elif id.begins_with("kdolgu_"):
			_dolgu(o, it)
		else:
			_kosu(o, xf, float(it["len"]), ebeveyn)
		_izle(it["holder"])
	for it: Dictionary in se.items:
		if it.get("holder") == null:
			continue
		if String(it["id"]) == "sophia":
			_su_izle(it["holder"])
		elif String(it["id"]) == "mermerkule":
			_mermer_kule(o, (it["holder"] as Node3D).transform, ebeveyn)
			_kule_izle(it["holder"])
	LoadingScreen.nabiz("s3_sur")
	var t1 := Time.get_ticks_msec()
	Kur.diz(ebeveyn, o.dizim)
	var t2 := Time.get_ticks_msec()
	LoadingScreen.nabiz("s3_sur")
	# en kaba kademe her uzaklıkta durur ve 160 m'lik eski uzak sur ağının yerini tutar (öbür surlarla ortak hücre dışında)
	for c in ebeveyn.get_children():
		if c is GeometryInstance3D and (c as GeometryInstance3D).visibility_range_end > 300.0:
			(c as GeometryInstance3D).visibility_range_end = 0.0
	for c in se.get_children():
		if c is MeshInstance3D and is_equal_approx((c as MeshInstance3D).visibility_range_begin, IstSehir.HAT_BEGIN):
			var h := Vector2i(floori(c.position.x / IstSehir.HAT_CELL), floori(c.position.z / IstSehir.HAT_CELL))
			if benim.has(h) and not baska.has(h):
				Kur.cizimi_kapat(c)
	print("S3SUR modul=%d dugum=%d ucgen_uzak=%d orgu_ms=%d diz_ms=%d" % [o.dizim.size(), ebeveyn.get_child_count(), o.uzak, t1 - t0, t2 - t1])


# ---------------------------------------------------------------- eski çizim

## Dilim akışla kurulur: her yeni düğümün sur çizimi kapanır. Merdiven ve temel gövdeleri (StaticBody3D, "wall" metası yok) kalır:
## uzun merdivenin yerine parçası konur, kule basamakları ile yer altındaki temel eskisi gibi görünür.
static func _izle(n: Node) -> void:
	if n is VisualInstance3D:
		var p := n.get_parent()
		if not (p is StaticBody3D and not p.has_meta("wall")) or _merdiven_mi(p):
			(n as VisualInstance3D).layers = 0
	if n is MeshInstance3D or n is StaticBody3D and n.has_meta("wall"):
		return
	if not n.child_entered_tree.is_connected(_izle):
		n.child_entered_tree.connect(_izle)
	for c in n.get_children():
		_izle(c)


## Mermer Kule'nin eski çizimi: iki sur kolu bütün, gövde merdiven (gövdenin batısında, x < −A/2) dışında kapanır
static func _kule_izle(n: Node) -> void:
	if String(n.name).begins_with("DenizSuru") or String(n.name).begins_with("KaraSuru"):
		_izle(n)
		return
	if n is VisualInstance3D:
		var b := n
		while b.get_parent() is Node3D and not String(b.get_parent().name).begins_with("MermerKule"):
			b = b.get_parent()
		if b is Node3D and (b as Node3D).position.x > -float(IstMarmaraKiyi.md(1.0)["A"]) * 0.5 - 0.3:
			(n as VisualInstance3D).layers = 0
	if not n.child_entered_tree.is_connected(_kule_izle):
		n.child_entered_tree.connect(_kule_izle)
	for c in n.get_children():
		_kule_izle(c)


## Sophia limanı kalıntısının kendi su levhası: açık denizde camgöbeği bir dikdörtgen gibi duruyor (deniz zaten oradan geçiyor)
static func _su_izle(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var b := (n as MeshInstance3D).mesh.get_aabb().size * (n as MeshInstance3D).scale
		if b.y < 0.06 and b.x > 12.0 and b.z > 6.0:
			(n as MeshInstance3D).layers = 0
	if not n.child_entered_tree.is_connected(_su_izle):
		n.child_entered_tree.connect(_su_izle)
	for c in n.get_children():
		_su_izle(c)


## Uzun merdiven surun dışında (yerel z < −T/2) durur, kule basamakları yürüme yolunun üstünde
static func _merdiven_mi(b: Node) -> bool:
	return b is StaticBody3D and b.get_parent() != null and String(b.get_parent().name).begins_with("MarmaraSur") \
		and (b as Node3D).position.z < -float(IstMarmaraSur.dims(1.0)["T"]) * 0.5 - 0.2


# ---------------------------------------------------------------- örgü

class Orgu extends RefCounted:
	var dizim: Array = []
	var uzak := 0
	var tonlar := Vector2(0.36, 0.64)
	var r := RandomNumberGenerator.new()
	var _k := {}

	func _init() -> void:
		r.seed = 1453

	func koy(parca: String, xf: Transform3D, olcek := Vector3.ONE, ton := -1.0) -> void:
		var t := snappedf(r.randf_range(tonlar.x, tonlar.y) if ton < 0.0 else ton, 0.04)
		var a := "%s|%.2f" % [parca, t]
		if not _k.has(a):
			_k[a] = {"id": "msur", "semt": "Marmara suru", "parca": parca, "k": 0, "ton": t}
		dizim.append([_k[a], Transform3D(Basis(xf.basis.x * olcek.x, xf.basis.y * olcek.y, xf.basis.z * olcek.z), xf.origin)])

	static func yer(c: Transform3D, x: float, y: float, z: float, don := 0.0) -> Transform3D:
		return c * Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y, z))

	func _yuz(sira: int, deniz: bool) -> String:
		if sira == 0:
			return "dip18_" + ("a" if r.randf() < 0.5 else "b")
		var u := r.randf()
		if deniz and sira < 3 and u < 0.05:
			return "yuz34_b"                              # sıra sıra sütun ucu: seyrek, yoksa imza değil desen olur
		if u < (0.17 if deniz else 0.08):
			return "yuz34_c"
		return "yuz34_d" if u < 0.36 else "yuz34_a"

	## en × boy yüz. kapi: [x, …] yüzdeki kapı ortaları (kapı parçası 5,0 × 8,6 dolu durur, üstüne tek sıra örülür)
	func yuz(c: Transform3D, en: float, boy: float, deniz: bool, kapi: Array = []) -> void:
		var arl: Array = [[-en * 0.5, en * 0.5]]
		for x: float in kapi:
			var y: Array = []
			for a: Array in arl:
				if x - 2.5 > a[0] and x + 2.5 < a[1]:
					y.append_array([[a[0], x - 2.5], [x + 2.5, a[1]]])
				else:
					y.append(a)
			arl = y
			koy(P + _yuz(3, deniz), yer(c, x, 8.6, 0.0), Vector3(1, (boy - 8.6) / 3.4, 1))
		for a: Array in arl:
			var w: float = a[1] - a[0]
			if w < 0.3:
				continue
			var n := maxi(1, roundi(w / EN))
			for i in n:
				var x := float(a[0]) + (i + 0.5) * w / n
				for j in SIRA.size():
					var y0: float = SIRA[j][0]
					if y0 > boy - 0.6:
						break
					var h := 1.8 if j == 0 else 3.4
					var hh := minf(h, boy - y0) if j < 3 else boy - y0
					koy(P + _yuz(j, deniz), yer(c, x, y0, 0.0), Vector3(w / n / EN, hh / h, 1))
				uzak += 90

	func serit(parca: Array, c: Transform3D, en: float, y: float, boy := EN, derin := 1.0) -> void:
		if en < 0.8:
			return
		var n := maxi(1, roundi(en / boy))
		for i in n:
			koy(parca[r.randi() % parca.size()], yer(c, -en * 0.5 + (i + 0.5) * en / n, y, 0.0), Vector3(en / n / boy, 1, derin))

	## Dalgakıran kayası: yüzün önü denizse, su düzeyine göre
	func kaya(c: Transform3D, en: float) -> void:
		var n := maxi(1, roundi(en / EN))
		for i in n:
			var x := -en * 0.5 + (i + 0.5) * en / n
			var p := c * Vector3(x, 0, 2.6)
			if IstGeo.h(p.x, p.z) < -0.35 and r.randf() < 0.86:
				koy(P + ("kaya50_a" if r.randf() < 0.5 else "kaya50_b"), yer(c, x, -c.origin.y - r.randf_range(0.08, 0.2), r.randf_range(0.6, 0.85)), Vector3(en / n / EN, 1, r.randf_range(0.92, 1.2)))


# ---------------------------------------------------------------- dilimler

## Mermer Kule: 13 × 13 × 20 m, soluk mermer yüz; iki kolu Marmara surunun kendisidir (kurucusu aynı: marmara_kiyi.gd build_mermerkule)
static func _mermer_kule(o: Orgu, xf: Transform3D, ebeveyn: Node3D) -> void:
	var m := IstMarmaraKiyi.md(1.0)
	var A: float = m["A"]
	var H: float = m["H"]
	var L: float = m["LEN"]
	var u := A * 0.5 + L * 0.5 - 0.5
	_kosu(o, xf * Transform3D(Basis.IDENTITY, Vector3(u, 0, 0)), L, ebeveyn)
	_kosu(o, xf * Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(0, 0, -u)), L, ebeveyn, false)
	var eski := o.tonlar
	o.tonlar = Vector2(0.86, 0.98)
	for i in 4:
		var a := TAU * i / 4.0
		var c := xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (A * 0.5 + 0.02))
		o.yuz(c, A, 12.0, true)
		for y: float in [12.0, 15.4]:
			for x: float in [-A / 3.0, 0.0, A / 3.0]:
				o.koy(P + o._yuz(2, true), Orgu.yer(c, x, y, 0.0), Vector3(A / 3.0 / EN, 1, 1))
		for x: float in [-A / 3.0, 0.0, A / 3.0]:
			o.koy(P + o._yuz(2, true), Orgu.yer(c, x, 18.8, 0.0), Vector3(A / 3.0 / EN, (H - 18.8) / 3.4, 1))
		if i != 3:                                   # batı yüzü: merdiven ağzı açık kalır
			o.serit([P + "dis50_a", P + "dis50_b"], c, A, H)
		o.kaya(c, A)
	o.serit(["kiyi_ust31"], Orgu.yer(xf, 0, 0, A * 0.5), A, H + 0.01, 3.1, A / 3.1)
	o.tonlar = eski


static func _kosu(o: Orgu, xf: Transform3D, L: float, ebeveyn: Node3D, merdiven := true) -> void:
	var d := IstMarmaraSur.dims(1.0)
	var H: float = d["H"]
	var T: float = d["T"]
	var xs := IstMarmaraSur.tower_xs(L, 1.0)
	var kapi := IstMarmaraSur.gate_xs(L, 1.0, {})
	var st := IstMarmaraSur.stair_pos(L, 1.0)
	var agiz := Vector2(float(st["x_top"]) - 3.0 * IstMarmaraSur.RUN - 0.8, float(st["x_top"])) if merdiven else Vector2(9e3, 9e3)
	var kenar: Array = [-L * 0.5]
	for x: float in xs:
		kenar.append_array([x - float(d["TW"]) * 0.5, x + float(d["TW"]) * 0.5])
		o.koy(P + ("kule_a" if o.r.randf() < 0.5 else "kule_b"), Orgu.yer(xf, x, 0, T * 0.5))
		o.kaya(Orgu.yer(xf, x, 0, T * 0.5 + float(d["PROJ"])), 9.0)
		o.yuz(Orgu.yer(xf, x, 0, -T * 0.5, 180.0), float(d["TW"]), H, false)      # kule parçasının şehir yüzü yürüme yolunun altında açıktır: oradan deniz görünüyordu
		o.uzak += 334
	kenar.append(L * 0.5)
	for gx: float in kapi:
		for s: float in [1.0, -1.0]:
			o.koy(P + ("kapi_a" if s < 0.0 or o.r.randf() < 0.5 else "kapi_b"), Orgu.yer(xf, gx, 0, s * T * 0.5, 0.0 if s > 0.0 else 180.0), Vector3.ONE, 0.5)
		o.koy(P + "gecit", Orgu.yer(xf, gx, 0, T * 0.5), Vector3.ONE, 0.5)
		for x: float in [-1.7, 1.7]:
			o.koy(P + "kanat", Orgu.yer(xf, gx + x, 0, T * 0.5 - 0.86, 90.0), Vector3.ONE, 0.5)
	for i in range(0, kenar.size(), 2):
		_perde(o, xf, kenar[i], kenar[i + 1], H, T, kapi, agiz, float(d["NST"]) * 0.5 if i > 0 else 0.0, float(d["NST"]) * 0.5 if i + 2 < kenar.size() else 0.0)
	if merdiven:
		_merdiven(ebeveyn, xf, st, T, H)


## Kuleler arası perde: iki yüz, yürüme yolu, deniz dişleri, şehir korkuluğu (merdiven ağzı ve kule basamakları açık), kaya
static func _perde(o: Orgu, xf: Transform3D, a: float, b: float, H: float, T: float, kapi: Array, agiz: Vector2, b0 := 0.0, b1 := 0.0) -> void:
	var en := b - a
	if en < 0.4:
		return
	var m := (a + b) * 0.5
	var on := Orgu.yer(xf, m, 0, T * 0.5)
	var arka := Orgu.yer(xf, m, 0, -T * 0.5, 180.0)
	var icte := kapi.filter(func(x: float) -> bool: return x > a and x < b)
	o.yuz(on, en, H, true, icte.map(func(x: float) -> float: return x - m))
	o.yuz(arka, en, H, false, icte.map(func(x: float) -> float: return m - x))
	o.serit([P + "dis50_a", P + "dis50_b"], on, en, H)
	o.serit(["kiyi_ust31"], on, en, H, 3.1, T / 3.1)
	if icte.is_empty():
		o.kaya(on, en)
	var q: Array = [[a + b0, b - b1]]
	if agiz.y > a + b0 and agiz.x < b - b1:
		q = [[a + b0, agiz.x], [agiz.y, b - b1]]
	for v: Array in q:
		o.serit([P + "korkuluk50"], Orgu.yer(xf, (v[0] + v[1]) * 0.5, 0, -T * 0.5, 180.0), float(v[1]) - float(v[0]), H)


## Şehir yüzünün uzun merdiveni: parça +x' yönünde yükselir, eski merdiven dünyada +x yönünde; ağın aynası bir kez üretilir
static var _ayna := {}

static func _merdiven(ebeveyn: Node3D, xf: Transform3D, st: Dictionary, T: float, H: float) -> void:
	var c := Orgu.yer(xf, float(st["x_foot"]), 0, -T * 0.5, 180.0)
	var ol := Vector3(float(st["len"]) / 16.1, H / 12.0, 1.0)
	for k: int in [1, 2]:
		if not _ayna.has(k):
			_ayna[k] = _aynala(Kit.ag(P + "merdiven", k))
		var mi := MeshInstance3D.new()
		mi.name = "Merdiven%d" % k
		mi.mesh = _ayna[k]
		mi.transform = Transform3D(c.basis * Basis.from_scale(ol), c.origin)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_begin = 0.0 if k == 1 else 110.0
		mi.visibility_range_end = 110.0 if k == 1 else 0.0
		mi.set_meta("birlik_yok", true)
		ebeveyn.add_child(mi)


static func _aynala(m: Mesh) -> ArrayMesh:
	var am := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in v.size():
			v[i].x = -v[i].x
			n[i].x = -n[i].x
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		if a[Mesh.ARRAY_TANGENT] != null:
			var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			for i in range(0, t.size(), 4):
				t[i] = -t[i]
				t[i + 3] = -t[i + 3]
			a[Mesh.ARRAY_TANGENT] = t
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var g := ix[i + 1]
			ix[i + 1] = ix[i + 2]
			ix[i + 2] = g
		a[Mesh.ARRAY_INDEX] = ix
		var bic: int = m.surface_get_format(s) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, bic & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		am.surface_set_material(s, m.surface_get_material(s))
	return am


## Köşe kulesi: sekizgen, tepesi yürüme yolu hizasında; surun geldiği yönlerde korkuluk açık
static func _kose(o: Orgu, it: Dictionary, xf: Transform3D) -> void:
	var boy := float(it["walk"]) - float(it["pos"].y)
	var sz := float(it["r"])
	var h := sz * 0.5 + 0.12
	var c := sz * 0.29
	var pl := IstSehir._sade(IstGeo.yol(HAT))
	var p2 := Vector2(it["pos"].x, it["pos"].z)
	var en := 0
	for i in pl.size():
		if pl[i].distance_to(p2) < pl[en].distance_to(p2):
			en = i
	var yon: Array = []
	if en > 0:
		yon.append((pl[en - 1] - pl[en]).normalized())
	if en < pl.size() - 1:
		yon.append((pl[en + 1] - pl[en]).normalized())
	for i in 8:
		var a := TAU * i / 8.0
		var n := Vector2(sin(a), cos(a)).rotated(-float(it["yaw"]))
		var duz := i % 2 == 0
		var uz := h if duz else (h * 2.0 - c) / sqrt(2.0)
		var kn := (h - c) * 2.0 if duz else c * sqrt(2.0)
		var cer := xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * uz, 0, cos(a) * uz))
		o.yuz(cer, kn, boy, true)
		o.kaya(cer, kn)
		if yon.all(func(y: Vector2) -> bool: return n.dot(y) <= 0.45):
			o.serit([P + "dis50_a", P + "dis50_b"], cer, kn, boy)
	o.serit(["kiyi_ust31"], Orgu.yer(xf, 0, 0, h - c * 0.4), h * 2.0 - c * 0.8, boy + 0.01, 3.1, (h * 2.0 - c * 0.8) / 3.1)


## Dilimler arası dolgu (kulesiz köşe): hattın kendisini izler
static func _dolgu(o: Orgu, it: Dictionary) -> void:
	var ss: Vector2 = it["kd_s"]
	if ss.y - ss.x < 0.6:
		return
	var pl := IstSehir._sade(IstGeo.yol(HAT))
	var s: Array = [ss.x]
	var acc := 0.0
	for i in range(1, pl.size() - 1):
		acc += pl[i - 1].distance_to(pl[i])
		if acc > ss.x + 0.5 and acc < ss.y - 0.5:
			s.append(acc)
	s.append(ss.y)
	var y0: float = it["pos"].y
	for i in s.size() - 1:
		var a: Vector2 = IstSehir._hat_nokta(pl, s[i] + 0.01)["p"]
		var b: Vector2 = IstSehir._hat_nokta(pl, s[i + 1] - 0.01)["p"]
		var m := (a + b) * 0.5
		var d := IstSehir._out((b - a).normalized(), m, HAT)
		var g := a.distance_to(b) * 0.5
		_perde(o, Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(m.x, y0, m.y)), -g, g, float(it["walk"]) - y0, IstMarmaraSur.dims(1.0)["T"], [], Vector2(9e3, 9e3))
