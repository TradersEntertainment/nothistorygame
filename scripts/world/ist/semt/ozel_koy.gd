extends RefCounted
## Karşı kıyı köyleri (S3): on bir köyün evi, kilisesi, ağacı ve KENDİ zemini. Veri: ozel_koy_veri.gd (KOY).
## Yerel çerçeve: O kıyıda bir nokta, V karaya (birim), U kıyı boyu (V'nin dikmesi); (u, v) oyun metresi, v kıyı çizgisinden içeri.
## Kıyı çizgisi düz sayılmaz: her u'da araziden aranır. Hiçbir çarpışma kurulmaz (oyuncu bu köylere varamaz; en yakını 140 m).
const DUNYA := "yok"                  # kurucu; oyunda ozel_<köy>.gd dosyaları çağırır
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const Veri := preload("res://scripts/world/ist/semt/ozel_koy_veri.gd")
const ESLE := preload("res://scripts/world/ist/semt/ozel_s3_esle.gd")
const EV_EK := preload("res://scripts/world/ist/semt/ozel_koy_ev.gd")
const ZEMIN := preload("res://scripts/world/ist/semt/ozel_koy_zemin.gdshader")
static var _zm: ShaderMaterial
static var _zg: ShaderMaterial
static var olcum := {}          # ad → {ev, atlanan, havada, gomuk, ucgen, ms}


static func kur(ana: Node3D, bolum: String) -> void:
	for ad: String in Veri.KOY:
		tek(ana, ad, bolum)


## Tek köy (ozel_<köy>.gd çağırır): kurulursa alanındaki eski kutu evler kalkar
static func tek(ana: Node3D, ad: String, _bolum := "") -> void:
	if koy(ana, ad) == null:
		return
	for a: String in ["sil", "sil2"]:
		if Veri.KOY[ad].has(a):
			kutu_ev_sil(ana, Veri.KOY[ad][a])
	kir_sil(ana, Veri.KOY[ad])
	ana.add_child(ESLE.new())


## Eski kutu evler (dunya.gd _karsi_kiyilar, "Karsi_ev_*"): köyün alanına düşen örneklerin ölçeği sıfırlanır (kusak_maskele gibi).
## Çarpışmaları yoktu. Dönen: kaldırılan ev
static func kutu_ev_sil(ana: Node, q: Array) -> int:
	var dunya := ana
	while dunya != null and not (dunya is IstDunya):
		dunya = dunya.get_parent()
	if dunya == null:
		return 0
	var m := Vector2(q[0] + IstGeo.OX, q[1] + IstGeo.OZ)
	var n := 0
	for c in dunya.get_children():
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("Karsi_ev_"):
			continue
		var mm := (c as MultiMeshInstance3D).multimesh
		for k in mm.instance_count:
			var o := mm.get_instance_transform(k).origin
			if Vector2(o.x, o.z).distance_to(m) < float(q[2]):
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), o - Vector3(0, 50, 0)))
				n += 1
	return n


## Köyün kendi zemininin içinde kalan eski kır ağacı, çalı ve ot (dunya.gd "Karsi_*") kalkar: köyün ağaçları ozel_koy_veri.gd'nindir
static func kir_sil(ana: Node, d: Dictionary) -> void:
	var dunya := ana
	while dunya != null and not (dunya is IstDunya):
		dunya = dunya.get_parent()
	if dunya == null:
		return
	var c := Cerceve.new(d)
	var al: Array = d["alan"]
	var uz := maxf(maxf(absf(al[0]), absf(al[1])), al[2]) + 80.0
	for q in dunya.get_children():
		if not (q is MultiMeshInstance3D) or not String(q.name).begins_with("Karsi_"):
			continue
		var mm := (q as MultiMeshInstance3D).multimesh
		if not _obek_kutu(q, mm).grow(uz).has_point(c.o):      # köyden uzak öbek: ağaç ağaç bakılmaz
			continue
		for k in mm.instance_count:
			var o := mm.get_instance_transform(k).origin
			var w := Vector2(o.x, o.z) - c.o
			if w.length() > uz:
				continue
			var a := w.dot(c.u)
			if a < float(al[0]) or a > float(al[1]):
				continue
			var b := w.dot(c.v) - c.kiyi(a)
			if b > float(d.get("v0", -3.0)) and b < float(al[2]):
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), o - Vector3(0, 50, 0)))


## Öbeğin ağaç yerlerini saran kutu (x, z). Bir kez ölçülür; köyler aynı otuz bin ağacı on iki kez taramasın.
static func _obek_kutu(q: Node, mm: MultiMesh) -> Rect2:
	if q.has_meta("s3_kutu"):
		return q.get_meta("s3_kutu")
	var r := Rect2()
	for k in mm.instance_count:
		var o := mm.get_instance_transform(k).origin
		r = Rect2(o.x, o.z, 0, 0) if k == 0 else r.expand(Vector2(o.x, o.z))
	q.set_meta("s3_kutu", r)
	return r


class Cerceve:
	var o: Vector2
	var v: Vector2
	var u: Vector2
	var _k := {}
	var _g := {}
	var kara := false                 # kıyısı olmayan köy: v doğrudan çerçeveden
	var hucre := 12.0                 # arazinin bu köye bakılan uzaklıktaki hücresi (veri "hucre"; 140–700 m → 12, ötesi 24)

	func _init(d: Dictionary) -> void:
		o = Vector2(d["o"][0] + IstGeo.OX, d["o"][1] + IstGeo.OZ)
		v = Vector2(d["v"][0], d["v"][1]).normalized()
		u = Vector2(v.y, -v.x)
		hucre = d.get("hucre", 12.0)
		kara = d.get("kara", false)

	## u'daki kıyı çizgisinin çerçeve doğrusuna göre v'si
	func kiyi(a: float) -> float:
		if kara:
			return 0.0
		var i := roundi(a / 6.0)
		if not _k.has(i):
			var b := -70.0
			while b < 70.0:
				var p := o + u * (i * 6.0) + v * b
				if IstGeo.h(p.x, p.y) > 0.05:
					break
				b += 2.0
			_k[i] = b
		return _k[i]

	## Arazinin çizilen ağındaki yükseklik (dunya.gd: parça köşesinden hücre hücre, köşegen a+1 → a+W); hücre 6, 12, 24, 48 m
	func ag_y(x: float, z: float, h: float) -> float:
		var fx := (x - IstDunya.CX0) / h
		var fz := (z - IstDunya.CZ0) / h
		var i := floori(fx)
		var j := floori(fz)
		fx -= i
		fz -= j
		var b := _kose_y(i + 1, j, h)
		var c := _kose_y(i, j + 1, h)
		if fx + fz <= 1.0:
			var a := _kose_y(i, j, h)
			return a + fx * (b - a) + fz * (c - a)
		var d := _kose_y(i + 1, j + 1, h)
		return d + (1.0 - fx) * (c - d) + (1.0 - fz) * (b - d)

	## Yapının ve ağacın oturduğu yer: gerçek zemin ile köyün göründüğü kademenin kaba ağından yükseği (en çok 2,5 m üstü)
	func yuk(p: Vector2) -> float:
		var y := IstGeo.h(p.x, p.y)
		return maxf(y, minf(ag_y(p.x, p.y, hucre), y + 2.5))

	func _kose_y(i: int, j: int, h: float) -> float:
		var a := Vector3i(i, j, int(h))
		if not _g.has(a):
			_g[a] = IstGeo.h(IstDunya.CX0 + i * h, IstDunya.CZ0 + j * h)
		return _g[a]

	## yer()'in tersi: dünyadaki nokta → (u, kıyıdan v). Kıyı yalnız köyün eninde aranır
	func ters(p: Vector2) -> Vector2:
		var a := (p - o).dot(u)
		var i := floorf(a / 6.0)
		return Vector2(a, (p - o).dot(v) - lerpf(kiyi(i * 6.0), kiyi((i + 1) * 6.0), a / 6.0 - i))

	func yer(a: float, b: float) -> Vector2:
		var i := floorf(a / 6.0)
		var t := a / 6.0 - i
		return o + u * a + v * (lerpf(kiyi(i * 6.0), kiyi((i + 1) * 6.0), t) + b)


## "koy_phokas|kilise_tek": kitte bulunan ilk ad (köyün kendi kilisesi gelene dek genel olanı durur)
static func _sec(adlar: String) -> String:
	for a in adlar.split("|"):
		if S3.k() != null and S3.k().call("var_mi", a):
			return a
	return adlar.get_slice("|", adlar.get_slice_count("|") - 1)


static func koy(ana: Node3D, ad: String) -> Node3D:
	var t0 := Time.get_ticks_usec()
	var d: Dictionary = Veri.KOY[ad]
	var gerek: Array = []
	for t: String in d.get("ev_tur", []): gerek.append(t)
	for q: Array in d.get("yapi", []): gerek.append(_sec(q[0]))
	if not S3.tam(gerek):
		return null
	var kok := Node3D.new()
	kok.name = "S3Koy_" + ad
	ana.add_child(kok)
	var c := Cerceve.new(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("koy " + ad)
	var ol := {"ev": 0, "atlanan": 0, "havada": 0, "gomuk": 0}
	olcum[ad] = ol
	LoadingScreen.nabiz("s3_koy")
	_zemin(kok, c, d)
	LoadingScreen.nabiz("s3_koy")
	_duvarlar(kok, c, d, _evler(kok, c, d, rng, ol))
	LoadingScreen.nabiz("s3_koy")
	for q: Array in d.get("yapi", []):
		_yapi(kok, c, q)
	_agaclar(kok, c, d, rng)
	_suru(kok, c, d, rng)
	S3.isaretle(kok)
	if kok.has_node("Zemin"):             # zemin arazinin renk düzeltmesinden (birlik) onunla birlikte geçer: yoksa parlak kalır
		kok.get_node("Zemin").remove_meta("birlik_yok")
	ol["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	return kok


# ---------------------------------------------------------------- ev

## sokak: [u0, u1, v0, v1, aralık, yön, doluluk]; yön: "deniz" (yüz denize), "kara", "sokak" (iki yana, yüz sokağa)
static func _evler(kok: Node3D, c: Cerceve, d: Dictionary, rng: RandomNumberGenerator, ol: Dictionary) -> Array:
	var tur: Array = d.get("ev_tur", [])
	if tur.is_empty():
		return []
	var K := {}
	var konan: Array = []            # [merkez, yarıçap]
	var kaide: Array = []
	var ton: Array = d.get("ev_ton", [0.25, 0.85])
	for s: Array in d.get("sokak", []):
		var a := Vector2(s[0], s[2])
		var b := Vector2(s[1], s[3])
		var boy := a.distance_to(b)
		var t := 0.0
		while t < boy:
			var ad: String = tur[rng.randi() % tur.size()]
			var ab: AABB = S3.k().call("ag", ad, 2).get_aabb()
			var en := ab.size.x
			t += en * 0.5
			var yanlar := [1.0, -1.0] if s[5] == "sokak" else [1.0]
			for yan: float in yanlar:
				var doluluk := rng.randf()
				var kay := rng.randf_range(-0.9, 0.9)
				var sap := rng.randf_range(-9.0, 9.0)
				var tn := rng.randf_range(ton[0], ton[1])
				if doluluk > float(s[6]) or t + en * 0.5 > boy + 2.0:
					continue
				var uv := a.lerp(b, minf(t / boy, 1.0))
				var yon := (b - a).normalized()
				var dik := Vector2(-yon.y, yon.x) * yan
				if s[5] == "sokak":
					uv += dik * (ab.size.z * 0.5 + 2.6 + absf(kay))
				else:
					uv.y += kay
				var p := c.yer(uv.x, uv.y)
				# ev yüzü +z: denize (−V), karaya (+V) ya da sokağa
				var bak := -c.v if s[5] == "deniz" else c.v if s[5] == "kara" else -(c.u * dik.x + c.v * dik.y)
				var aci := atan2(bak.x, bak.y) + deg_to_rad(sap)
				var B := Basis(Vector3.UP, aci)
				var lo := 1e9
				var hi := -1e9
				var su := false
				for kx: float in [ab.position.x, ab.end.x]:
					for kz: float in [ab.position.z, ab.end.z]:
						var w := B * Vector3(kx, 0, kz)
						var y := c.yuk(Vector2(p.x + w.x, p.y + w.z))
						lo = minf(lo, y)
						hi = maxf(hi, y)
						su = su or y < 0.45
				var r := maxf(ab.size.x, ab.size.z) * 0.5
				var dolu := su or hi - lo > float(d.get("egim", 4.5))
				for q: Array in konan:
					if (q[0] as Vector2).distance_to(p) < (r + float(q[1])) * 0.86:
						dolu = true
						break
				if dolu:
					ol["atlanan"] += 1
					continue
				konan.append([p, r])
				# yamaca oturur: arkası gömülür, önü taş kaideye biner (tek katlının saçağı toprağa girmesin diye arka gömü en çok 1,9 m)
				var yer_y := maxf(lo + (hi - lo) * 0.45, hi - 1.9) + 0.05
				if not K.has(ad):
					K[ad] = [[], []]
				K[ad][0].append(Transform3D(B, Vector3(p.x, yer_y, p.y)))
				var dt: Array = d.get("duvar", [0])
				var sz := 1.0 if rng.randf() < float(d.get("saz", 0.0)) else 0.0
				K[ad][1].append(Color(maxf(tn, 0.01), float(dt[rng.randi() % dt.size()]) / 8.0, sz, 2.9 / 8.0))
				ol["ev"] += 1
				# taş kaide: yamaçta kalan boşluk (evin ayak izi kadar, en alçak köşenin altına iner)
				if yer_y - lo > 0.12:
					var m := B * Vector3(ab.get_center().x, 0, ab.get_center().z)
					var kb := Basis(B.x * (ab.size.x - 0.25), Vector3.UP * (yer_y - lo + 0.5), B.z * (ab.size.z - 0.25))
					kaide.append(Transform3D(kb, Vector3(p.x + m.x, lo - 0.5, p.y + m.z)))
			t += en * 0.5 + float(s[4]) * rng.randf_range(0.6, 1.5)
	for ad: String in K:
		var m: Mesh = S3.k().call("ag", ad, 2)
		if ad.begins_with("koy_"):            # P16'nın köy evi: kendi malzemesi, tonu örnek verisinde (semt_kur.gd gibi)
			S3.coklu(kok, "Ev_" + ad, m, K[ad][0], [], K[ad][1].map(func(q: Color) -> Color: return Color(q.r, 0, 0, 0)), 0.0, 0.0, true)
			continue
		var mi: MultiMeshInstance3D = S3.coklu(kok, "Ev_" + ad, m, K[ad][0], [], K[ad][1], 0.0, 0.0, true)
		mi.material_override = _ev_mal(m)
	return kaide


## Köy evi malzemesi: ortak kitin malzemesi + ozel_koy_ev.gd eki (ışık, doku ve poz kitle aynı kalır; yeni doku yok)
static var _em: ShaderMaterial
static func _ev_mal(m: Mesh) -> ShaderMaterial:
	if _em == null:
		_em = EV_EK.turet(m.surface_get_material(0) as ShaderMaterial)
	return _em


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_R_FLOAT)
	return st


## Taş yüz köşesi: kitin köşe düzeni (CUSTOM0 = katman 31 · palet 1: ozel_koy_ev.gd'nin "taş yüz" işareti; COLOR gök/yer payı; UV taşın rengi r, g)
static func _kose(st: SurfaceTool, n: Vector3, renk: Color, p: Vector3) -> void:
	st.set_custom(0, Color(31.0 + 32.0, 0, 0, 0))
	st.set_normal(n)
	st.set_color(Color(0.95, 0.05, 0.1, 0.5) if n.y > 0.5 else Color(0.5, 0.45, 0.15, 0.5))
	st.set_uv(Vector2(renk.r, renk.g))
	st.set_uv2(Vector2(0.44, 0.81))
	st.set_tangent(Plane(1, 0, 0, 1))
	st.add_vertex(p)


## a → b boyunca dik yüz; ön yüzü (b − a) × yukarı'nın tersi: dışarıdan bakınca a solda kalır. koyu: alt kenarın çarpanı
static func _dik(st: SurfaceTool, a: Vector3, b: Vector3, ya0: float, yb0: float, ya1: float, yb1: float, renk: Color, koyu: float) -> void:
	var n := (b - a).cross(Vector3.UP).normalized() * -1.0
	var P := [Vector3(a.x, ya0, a.z), Vector3(b.x, yb0, b.z), Vector3(b.x, yb1, b.z), Vector3(a.x, ya1, a.z)]
	var S := [0, 2, 1, 0, 3, 2]
	if (P[S[2]] - P[S[0]]).cross(P[S[1]] - P[S[0]]).dot(n) < 0.0:
		S = [0, 1, 2, 0, 2, 3]
	for i: int in S:
		_kose(st, n, renk * koyu if i < 2 else renk, P[i])


## Kuru taş ve bahçe duvarları, taraça yüzleri. d["duvarlar"]: [[yükseklik, renk, [u, v], [u, v], …]]; taraçalar "yer"deki "set"lerden
static func _duvarlar(kok: Node3D, c: Cerceve, d: Dictionary, kaide: Array) -> void:
	var st := _st()
	var n := kaide.size()
	# ev kaideleri: dört yan yüz (üstünü ev örter); aynı ağda, ayrı çizim değil
	var ks := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]
	for xf: Transform3D in kaide:
		var ust := xf.origin.y + xf.basis.y.y
		for i in 4:
			var a: Vector3 = xf * ks[i]
			var b: Vector3 = xf * ks[(i + 1) % 4]
			_dik(st, a, b, a.y, b.y, ust, ust, Color(0.92, 0.90, 0.86), 0.5)
	var tas := bool(S3.k().call("var_mi", "bag_kuru60_a"))      # kuru taş duvar kitin parçasıdır; kit yoksa düz yüz örülür
	var parcalar: Array = []                                     # [ayak a, ayak b, boy]
	for q: Array in d.get("yer", []):
		if q[0] != "set":
			continue
		var u: float = q[1]
		while u < float(q[2]) - 0.1:
			var u1 := minf(u + (6.0 if tas else 3.0), q[2])
			var a := c.yer(u, float(q[3]) - 0.4)
			var b := c.yer(u1, float(q[3]) - 0.4)
			var ta := c.yer(u, q[4])
			var tb := c.yer(u1, q[4])
			var ya := c.yuk(a)
			var yb := c.yuk(b)
			var ha := maxf(c.yuk(ta), ya) + 0.35
			var hb := maxf(c.yuk(tb), yb) + 0.35
			if tas:
				parcalar.append([Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y), maxf(ha - ya, hb - yb)])
				u = u1
				continue
			# yüz denize bakar: +u, −v'nin solunda ya da sağında kalır; ikisi de çizilir (arka yüz toprağın içinde)
			_dik(st, Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), yb - 0.4, ya - 0.4, hb, ha, Color(q[5]) if q.size() > 5 else Color(0.95, 0.92, 0.86), 0.7)
			_dik(st, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), ya - 0.4, yb - 0.4, ha, hb, Color(q[5]) if q.size() > 5 else Color(0.95, 0.92, 0.86), 0.7)
			n += 1
			u = u1
	for q: Array in d.get("duvarlar", []):
		for i in range(2, q.size() - 1):
			var A := Vector2(q[i][0], q[i][1])
			var B := Vector2(q[i + 1][0], q[i + 1][1])
			var ad := maxi(roundi(A.distance_to(B) / (6.0 if tas else 4.0)), 1)
			for j in ad:
				var a := c.yer(lerpf(A.x, B.x, j / float(ad)), lerpf(A.y, B.y, j / float(ad)))
				var b := c.yer(lerpf(A.x, B.x, (j + 1) / float(ad)), lerpf(A.y, B.y, (j + 1) / float(ad)))
				var ya := c.yuk(a)
				var yb := c.yuk(b)
				if ya < 0.3 or yb < 0.3:
					continue
				if tas:
					parcalar.append([Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y), float(q[0])])
					continue
				var y := (b - a).orthogonal().normalized() * 0.28
				var h := float(q[0])
				var a3 := Vector3(a.x + y.x, 0, a.y + y.y)
				var b3 := Vector3(b.x + y.x, 0, b.y + y.y)
				var a4 := Vector3(a.x - y.x, 0, a.y - y.y)
				var b4 := Vector3(b.x - y.x, 0, b.y - y.y)
				_dik(st, a3, b3, ya - 0.3, yb - 0.3, ya + h, yb + h, Color(q[1]), 0.7)
				_dik(st, b4, a4, yb - 0.3, ya - 0.3, yb + h, ya + h, Color(q[1]), 0.7)
				_dik(st, b3, a3, yb - 0.3, ya - 0.3, yb + h, ya + h, Color(q[1]), 0.7)
				_dik(st, a4, b4, ya - 0.3, yb - 0.3, ya + h, yb + h, Color(q[1]), 0.7)
				for p: Vector3 in [a3 + Vector3.UP * (ya + h), b3 + Vector3.UP * (yb + h), b4 + Vector3.UP * (yb + h), a3 + Vector3.UP * (ya + h), b4 + Vector3.UP * (yb + h), a4 + Vector3.UP * (ya + h)]:
					_kose(st, Vector3.UP, Color(q[1]), p)
				n += 1
	if not parcalar.is_empty():
		_tas_duvar(kok, parcalar)
	if n == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Duvar"
	mi.mesh = st.commit()
	mi.material_override = _ev_mal(S3.k().call("ag", "ev_9_sira", 2))
	kok.add_child(mi)


# ---------------------------------------------------------------- tek yapı, ağaç

## P16'nın 6 m'lik kuru taş duvarı, uç uca; uçlar arazinin eğimini izler. Boy parçanın 1,24 m'sine göre ölçeklenir
static func _tas_duvar(kok: Node3D, parcalar: Array) -> void:
	var xf := {"a": [], "b": []}
	for i in parcalar.size():
		var a: Vector3 = parcalar[i][0]
		var b: Vector3 = parcalar[i][1]
		var x := (b - a) / 6.2
		var z := Vector3(-(b - a).z, 0, (b - a).x).normalized()
		if i % 3 == 1:                      # aynı taş yan yana gelmesin
			x = -x
			z = -z
		(xf["a" if i % 2 == 0 else "b"] as Array).append(Transform3D(Basis(x, Vector3.UP * float(parcalar[i][2]) / 1.24, z), (a + b) * 0.5))
	for k: String in xf:
		S3.coklu(kok, "TasDuvar_%s1" % k, S3.k().call("ag", "bag_kuru60_" + k, 1), xf[k], [], [], 0.0, 220.0)
		S3.coklu(kok, "TasDuvar_%s2" % k, S3.k().call("ag", "bag_kuru60_" + k, 2), xf[k], [], [], 220.0, 0.0)


## yapi: [parça, u, v, dönüş (derece; 0 = yüzü denize), gömme m]
static func _yapi(kok: Node3D, c: Cerceve, yapi: Array) -> void:
	var q := yapi.duplicate()
	q[0] = _sec(q[0])
	var p := c.yer(q[1], q[2])
	var bak := -c.v
	var B := Basis(Vector3.UP, atan2(bak.x, bak.y) + deg_to_rad(float(q[3])))
	var ab: AABB = S3.k().call("ag", q[0], 2).get_aabb()
	var hi := -1e9
	for kx: float in [ab.position.x, ab.get_center().x, ab.end.x]:
		for kz: float in [ab.position.z, ab.get_center().z, ab.end.z]:
			var w := B * Vector3(kx, 0, kz)
			hi = maxf(hi, c.yuk(Vector2(p.x + w.x, p.y + w.z)))
	var n: Node3D = S3.anit(kok, q[0], Transform3D(B, Vector3(p.x, hi - float(q[4]), p.y)), 60.0, 300.0)
	n.name = "Yapi_" + String(q[0])


## suru: [[tür, u, v, ru, rv, adet]] ayakta duran ve otlayan hayvanlar (canli_kit orta katmanı, ≤ 300 üçgen); köy uzaktır, çarpışma yok
const CK := preload("res://scripts/world/ist/canli_kit.gd")
const DON := {"at": ["6a4a30", "3a2e26", "8a6a46", "c9b080"], "koyun": ["d8cdb4", "cbbd9f", "6b5a48"], "okuz": ["8a5a38", "5c4030"]}

static func _suru(kok: Node3D, c: Cerceve, d: Dictionary, rng: RandomNumberGenerator) -> void:
	for q: Array in d.get("suru", []):
		var konan: Array = []
		var don: Array = DON.get(q[0], ["8a6a46"])
		var K := {}
		for i in int(q[5]):
			for dene in 12:
				var r := sqrt(rng.randf())
				var a := rng.randf() * TAU
				var p := c.yer(float(q[1]) + cos(a) * r * float(q[3]), float(q[2]) + sin(a) * r * float(q[4]))
				var y := c.yuk(p)
				if y < 0.35 or konan.any(func(o: Vector2) -> bool: return o.distance_to(p) < 2.6):
					continue
				konan.append(p)
				var s := "%s|%s" % [don[rng.randi() % don.size()], "otla" if rng.randf() < 0.6 else "dur"]
				if not K.has(s):
					K[s] = []
				# sürü aşağı yukarı aynı yöne bakar
				K[s].append(Transform3D(Basis(Vector3.UP, 0.8 + rng.randf_range(-1.1, 1.1)), Vector3(p.x, y + 0.06, p.y)))
				break
		for s: String in K:
			var mi := S3.coklu(kok, "Suru_%s_%s" % [q[0], s.replace("|", "_")], CK.mesh(q[0], 1, {"renk": Color(s.get_slice("|", 0)), "poz": s.get_slice("|", 1)}), K[s], [], [], 0.0, 0.0, false)
			mi.material_override = CK.mat()


## agac: {tür: [[u, v, ru, rv, adet, boy]]}
static func _agaclar(kok: Node3D, c: Cerceve, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var evler: Array = []
	for mi: Node in kok.get_children():
		if mi is MultiMeshInstance3D and String(mi.name).begins_with("Ev_"):
			for i in mi.multimesh.instance_count:
				evler.append(mi.multimesh.get_instance_transform(i).origin)
	for tur: String in d.get("agac", {}):
		var xf: Array = []
		var oz: Array = []
		for q: Array in d["agac"][tur]:
			for i in int(q[4]):
				var r := sqrt(rng.randf())
				var a := rng.randf() * TAU
				var p := c.yer(float(q[0]) + cos(a) * r * float(q[2]), float(q[1]) + sin(a) * r * float(q[3]))
				var y := c.yuk(p)
				var s := float(q[5]) * rng.randf_range(0.78, 1.22)
				var don := rng.randf() * TAU
				var tn := rng.randf_range(0.25, 0.75)
				if y < 0.5:
					continue
				var bos := true
				for e: Vector3 in evler:
					if Vector2(e.x - p.x, e.z - p.y).length() < 5.0:
						bos = false
						break
				if not bos:
					continue
				var k := s / S3.bitki_boy(tur)
				xf.append(Transform3D(Basis(Vector3.UP, don).scaled(Vector3(k, k, k)), Vector3(p.x, y - 0.1, p.y)))
				oz.append(Color(tn, 0, 0, 0))
		if not xf.is_empty():
			S3.coklu(kok, "Agac_" + tur, S3.k().call("ag", S3.bitki(tur), 2), xf, [], oz, 0.0, 0.0, false)


# ---------------------------------------------------------------- zemin

## Köyün kendi yer örtüsü. d["alan"] = [u0, u1, v1]; d["yer"] fırçaları sırayla uygulanır:
##   ["zemin", u, v, ru, rv, renk]            yumuşak kenarlı leke
##   ["yol", en, renk, [u, v], [u, v], …]     yol, dere yatağı
##   ["tarla", u0, v0, u1, v1, açı, aralık, renk, güç]   sıralı yama (bağ, tarh, pulluk izi)
##   ["kum", u0, u1, derinlik, renk]          kıyı kumsalı
##   ["kaya", u0, u1, v0, v1, yükseklik]      kaya burnu: pürüzlü yükselti
##   ["dolgu", u0, u1, v0, v1, y, renk]       kıyının önüne sığ dolgu (kum dili, ıslak çayır): su üstünde y m
##   ["set", u0, u1, v0, v1]                  taraça: üst kenarının yüksekliğine doldurulur, önü taş duvar
## Yamanın ortak malzemesi (arazi kademesi sınırları dunya.gd'den)
static func _zemin_mal() -> ShaderMaterial:
	if _zm == null:
		_zm = ShaderMaterial.new()
		_zm.shader = ZEMIN
		doku_ver(_zm)
	_zm.set_shader_parameter("kose", Vector2(IstDunya.CX0, IstDunya.CZ0))
	_zm.set_shader_parameter("parca", IstDunya.CH)
	_zm.set_shader_parameter("sinir", Vector3(IstDunya.LOD_DIST[0], IstDunya.LOD_DIST[1], IstDunya.LOD_DIST[2]))
	_zm.set_shader_parameter("pay", IstDunya.LOD_HYST)
	return _zm


## Yamanın ayrıntısı P10'un zemin dokusundan: çevresindeki 3B zeminle aynı çakıl, ot ve çatlak (yeni doku yok)
static func doku_ver(m: ShaderMaterial) -> void:
	var y := "res://assets/ist3d/ortak/p10/zemin3d_"
	if not ResourceLoader.exists(y + "renk.webp") or not ResourceLoader.exists(y + "normal.jpg"):
		return
	m.set_shader_parameter("d_renk", load(y + "renk.webp"))
	m.set_shader_parameter("d_normal", load(y + "normal.jpg"))
	m.set_shader_parameter("doku_var", 1.0)


## Göz hizasından görülen iç semt yaması ev gölgesini almalı: aynı gölgelendirici, gölge açık
static func _golgeli() -> ShaderMaterial:
	if _zg == null:
		_zg = _zemin_mal().duplicate()
		_zg.shader = Shader.new()
		_zg.shader.code = ZEMIN.code.replace(", shadows_disabled", "")
	return _zg


static func _zemin(kok: Node3D, c: Cerceve, d: Dictionary) -> void:
	if not d.has("yer"):
		return
	var al: Array = d["alan"]
	var ad := float(d.get("ad", 3.0))
	var kalk := float(d.get("kalk", 0.10))
	var sokak: Array = d.get("yol_bos", [])                # [[PackedVector2Array, genişlik]]: iç semtte yama sokağa taşmaz (ozel_ic.gd)
	# Köşeler dünyada, arazinin 6 m'lik karesinin alt bölmesinde: yama arazinin üçgenleriyle eş düzlemli (aynı köşegen), aradan toprak çıkmaz
	var v0 := float(d.get("v0", -3.0))
	var kut := Rect2(c.yer(al[0], v0), Vector2.ZERO)
	for q in 9:
		var a := lerpf(al[0], al[1], q / 8.0)
		kut = kut.expand(c.yer(a, v0)).expand(c.yer(a, al[2]))
	kut = kut.grow(12.0)                     # kıyının girintisi
	var x0 := IstDunya.CX0 + (floorf((kut.position.x - IstDunya.CX0) / 6.0) - 1.0) * 6.0
	var z0 := IstDunya.CZ0 + (floorf((kut.position.y - IstDunya.CZ0) / 6.0) - 1.0) * 6.0
	var nu := int((kut.end.x + 6.0 - x0) / ad) + 1
	var nv := int((kut.end.y + 6.0 - z0) / ad) + 1
	var V := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var Y := PackedFloat32Array()        # köşe başına arazinin 6, 12, 24, 48 m hücreli ağındaki yükseklik (yükseltilmiş köşede yama)
	for j in nv:
		for i in nu:
			var p := Vector2(x0 + i * ad, z0 + j * ad)
			var cu := c.ters(p)
			var u := cu.x
			var v := cu.y
			var kenar := minf(minf(u - al[0], al[1] - u), minf(al[2] - v, v - v0 if d.has("ad") else 1e9)) / ad
			if kenar <= 0.0 or v < v0:
				V.append(Vector3(p.x, 0.0, p.y))
				C.append(Color(0, 0, 0, 0))
				U.append(Vector2.ZERO)
				Y.append_array(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
				continue
			var y0 := IstGeo.h(p.x, p.y)
			var y := y0
			var renk := Color(0, 0, 0, 0)
			var sira := Vector2.ZERO
			for q: Array in d["yer"]:
				var g := 0.0                      # fırçanın payı
				var rk := Color.WHITE
				match q[0]:
					"zemin":
						var m := Vector2((u - q[1]) / q[3], (v - q[2]) / q[4]).length()
						g = 1.0 - smoothstep(0.72, 1.12, m + 0.10 * sin(u * 0.21 + v * 0.13) + 0.07 * sin(v * 0.37 - u * 0.09))
						rk = Color(q[5])
					"yol":
						var e := 1e9
						for n in range(3, q.size() - 1):
							var s := Vector2(q[n][0], q[n][1])
							var t := Vector2(q[n + 1][0], q[n + 1][1])
							e = minf(e, Vector2(u, v).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(u, v), s, t)))
						g = 1.0 - smoothstep(q[1] * 0.5, q[1] * 0.5 + 2.4, e)
						rk = Color(q[2])
					"tarla":
						var m := Vector2((q[1] + q[3]) * 0.5, (q[2] + q[4]) * 0.5)
						var x := Vector2(u, v) - m
						var e := maxf(absf(x.x) - absf(q[3] - q[1]) * 0.5, absf(x.y) - absf(q[4] - q[2]) * 0.5)
						g = 1.0 - smoothstep(-1.0, 1.5, e)
						rk = Color(q[7])
						if g > 0.5:
							sira = Vector2(x.rotated(deg_to_rad(q[5])).x / float(q[6]), q[8])
					"kum":
						if u >= q[1] and u <= q[2]:
							g = 1.0 - smoothstep(q[3] * 0.6, q[3] * 1.15, v + 1.2 * sin(u * 0.17))
							g *= smoothstep(0.0, 9.0, minf(u - q[1], q[2] - u))
						rk = Color(q[4])
					"dolgu":
						if u >= q[1] and u <= q[2] and v >= q[3] and v <= q[4]:
							var kn := minf(minf(u - q[1], q[2] - u) / 14.0, (v - q[3]) / 9.0) + 0.35 * sin(u * 0.19 + v * 0.11)
							g = clampf(kn, 0.0, 1.0)
							y = maxf(y, lerpf(-0.8, float(q[5]) + 0.25 * sin(u * 0.31) * sin(v * 0.23), clampf(g * 1.6, 0.0, 1.0)))
							rk = Color(q[6])
					"kaya":
						if u >= q[1] and u <= q[2] and v >= q[3] and v <= q[4]:
							var kn := minf(minf(u - q[1], q[2] - u) / 8.0, minf(v - q[3] + 3.0, q[4] - v) / 6.0)
							g = clampf(kn, 0.0, 1.0)
							var pur := absf(sin(u * 0.71 + v * 0.33)) * 0.6 + absf(sin(v * 0.93 - u * 0.41)) * 0.4
							y += g * float(q[5]) * pur
							rk = Color("8d8371").darkened(0.35 * (1.0 - pur))
					"set":
						if u >= q[1] and u <= q[2] and v >= q[3] and v <= q[4]:
							var pu := c.yer(u, q[4])
							y = maxf(y, IstGeo.h(pu.x, pu.y))
							if v < float(q[3]) + ad:
								g = 1.0
								rk = Color("9b8c72")
				if g > 0.0:
					if q[0] != "tarla" and g > 0.5:
						sira = Vector2.ZERO
					renk = Color(lerpf(renk.r, rk.r, g) if renk.a > 0.0 else rk.r, lerpf(renk.g, rk.g, g) if renk.a > 0.0 else rk.g,
						lerpf(renk.b, rk.b, g) if renk.a > 0.0 else rk.b, maxf(renk.a, g))
			renk.a *= clampf(kenar, 0.0, 1.0)
			if renk.a > 0.0:
				for so: Array in sokak:
					for n in (so[0] as PackedVector2Array).size() - 1:
						var e := p.distance_to(Geometry2D.get_closest_point_to_segment(p, so[0][n], so[0][n + 1])) - float(so[1]) * 0.5
						renk.a *= clampf(e / 2.4 + 0.30, 0.0, 1.0)
			V.append(Vector3(p.x, y + kalk, p.y))
			for h: float in IstDunya.LOD_CELL:
				Y.append((maxf(y, c.ag_y(p.x, p.y, h)) if y > y0 + 0.01 else c.ag_y(p.x, p.y, h)) + kalk)
			C.append(renk)
			U.append(sira)
	var I := PackedInt32Array()
	for j in nv - 1:
		for i in nu - 1:
			var a := j * nu + i
			if C[a].a + C[a + 1].a + C[a + nu].a + C[a + nu + 1].a <= 0.01:
				continue
			for q: int in [a, a + 1, a + nu, a + 1, a + nu + 1, a + nu]:
				I.append(q)
	if I.is_empty():
		return
	# U = (V.y, −V.x): (U, V) düzeni yukarıdan saat yönündedir → Godot ön yüzü
	var N := PackedVector3Array()
	N.resize(V.size())
	for t in range(0, I.size(), 3):
		var n := (V[I[t + 2]] - V[I[t]]).cross(V[I[t + 1]] - V[I[t]])
		if n.y < 0.0:
			n = -n
			var w := I[t + 1]
			I[t + 1] = I[t + 2]
			I[t + 2] = w
		for k in 3:
			N[I[t + k]] += n
	for i in N.size():
		N[i] = N[i].normalized() if N[i].length_squared() > 0.0 else Vector3.UP
	for i in C.size():
		var q := C[i].srgb_to_linear()
		C[i] = Color(q.r, q.g, q.b, C[i].a)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_CUSTOM0] = Y
	arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_zemin_mal()
	m.surface_set_material(0, _zm if sokak.is_empty() else _golgeli())
	var mi := MeshInstance3D.new()
	mi.name = "Zemin"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
