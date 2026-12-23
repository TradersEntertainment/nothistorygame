extends RefCounted
## Açık semtte kutu evin yerine kitin evi (KARAR 11, yazan S1). class_name YOK. Yalnız görünüş: ayak izi, çarpışma, kapı ağzı, tırmanma
## IstEvler.shapes'ten aynen kalır; kit evi o ölçüye oturur.
##
## Seçim: (v, tip) → ölçü sınıfı (cephe L, saçak H, derinlik D, dam) → ortak kitteki "ev_<v>_<tip>" parçaları (P4; yeni gelen kendiliğinden
## katılır) → en yakın ölçü. Fark örnek ölçeğiyle kapanır. Aynı sokak sırasında art arda iki ev aynı parça olmaz; sıva tonu evden eve değişir.
## Kitte olmayan üç biçim (düz dam, dış merdivenli teras, kulübe) P4'ün evinden üretilir: dam kesilir, merdiven ve korkuluk
## çarpışma kutularının tam yerine örülür (uret()).
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Ton := preload("res://scripts/world/ist/semt/semt_ton.gd")

const ESKI := ["kule", "han", "ambar"]          # kitte karşılığı yok: eski hâliyle kalır
const HUCRE := [48.0, 144.0, 400.0]     # az tür, sık ev: iri hücre çizim sayısını düşürür
## Sıva tonu (örnek çarpanı): kireç, toprak sıva, soluk aşı, gri. Semtin "ton" satırı varsa onun oranı kullanılır
const SIVA := [Color(1.0, 1.0, 1.0), Color(0.93, 0.86, 0.76), Color(1.04, 0.90, 0.82), Color(0.88, 0.88, 0.86), Color(1.06, 1.02, 0.92), Color(0.97, 0.92, 0.80)]

static var _havuz: Array = []            # [ad, L, H, D, dukkan]
static var _hazir := -1
static var _sinif := {}                  # "v|tip" → {L, H, D, cati, merdiven, tip, over}
static var _aday := {}                   # "v|tip" → [[parça, ölçek Vector3, parça sayısı]]
static var _secim := {}                  # Vector2i(konum × 2) → [parça, ölçek, adet]
static var _isin := {}


static func hazir() -> bool:
	if _hazir >= 0:
		return _hazir == 1
	_hazir = 0
	for ad: String in Kit.adlar("ev_"):
		var p := ad.split("_")
		if p.size() != 3 or not p[1].is_valid_int() or not Kit.var_mi(ad):
			continue
		var s := sinif(int(p[1]), p[2])
		if s["cati"] in ["duz", "teras"]:
			continue
		_havuz.append([ad, s["L"], s["H"], s["D"], s["tip"] == "dukkan", s["sundurma"]])
	_havuz.sort()
	_hazir = 1 if _havuz.size() >= 6 else 0
	if _hazir == 1:
		print("SEMTEV havuz=", _havuz.map(func(x: Array) -> String: return "%s %.0fx%.1fx%.0f" % [x[0], x[1], x[2], x[3]]))
	return _hazir == 1


static func hazir_acik() -> bool:
	return Bayrak.var_mi() and hazir()


static func sinif(v: int, tip: String) -> Dictionary:
	var a := "%d|%s" % [v, tip]
	if not _sinif.has(a):
		var d := IstEvler.dims(v)
		var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
		_sinif[a] = {"L": d.x, "H": d.y, "D": d.z, "cati": String(p["cati"]), "merdiven": bool(p["merdiven"]), "tip": String(p["tip"]), "over": float(p["over"]), "sundurma": bool(p["sundurma"])}
	return _sinif[a]


## Bu ev kitle mi çizilir (ESKI biçimler dışarıda)
static func acik(v: int, tip: String, p: Vector2) -> bool:
	if not Bayrak.var_mi() or Profil.yerde(p.x, p.y).is_empty() or not hazir():
		return false
	return tip.begins_with("c_") or not String(sinif(v, tip)["tip"]) in ESKI


# ---------------------------------------------------------------- seçim

## [parça, ölçek, yan yana adet] listesi: en iyi uyan önde
static func adaylar(v: int, tip: String) -> Array:
	var a := "%d|%s" % [v, tip]
	if _aday.has(a):
		return _aday[a]
	if tip.begins_with("c_"):
		_aday[a] = [_cati_parca(v, tip)]
		return _aday[a]
	var s := sinif(v, tip)
	var L: float = s["L"]
	var H: float = s["H"]
	var D: float = s["D"]
	var o: Array = []
	if s["cati"] in ["duz", "teras", "mazgal"] or H < 3.0:
		for i in 2:
			o.append([uret_ad(L, H, D, String(s["cati"]), bool(s["merdiven"]), i), Vector3.ONE, 1])
		_aday[a] = o
		return o
	for adet in ([1] if L < 7.5 else [1, 2]):
		for h: Array in _havuz:
			var olc := Vector3(L / adet / float(h[1]), H / float(h[2]), D / float(h[3]))
			if (H > 4.6) != (float(h[2]) > 4.6):
				continue
			# en ve boyun bozulması göze batar, derinlik batmaz; dükkân dükkâna
			var ceza := absf(log(olc.x)) * 2.2 + absf(log(olc.y)) * 2.0 + absf(log(olc.z)) * 0.7 + (0.12 if adet == 2 else 0.0)
			ceza += 0.35 if bool(h[4]) != (s["tip"] == "dukkan") else 0.0
			ceza += 0.8 if bool(h[5]) and not bool(s["sundurma"]) else 0.0        # çarpışması olmayan sundurma çizilmez
			o.append([ceza, h[0], olc, adet])
	o.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var son: Array = []
	for x: Array in o:
		if son.is_empty() or (float(x[0]) < float(o[0][0]) + 0.30 and son.size() < 4):
			son.append([x[1], x[2], x[3]])
	_aday[a] = son
	return son


static func _pk(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x * 2.0), floori(z * 2.0))


static func sec(v: int, tip: String, o: Vector3) -> Array:
	var k := _pk(o.x, o.z)
	if not _secim.has(k):
		var l := adaylar(v, tip)
		_secim[k] = l[posmod(hash(k), l.size())]
	return _secim[k]


## Sokak sırası boyunca art arda aynı parça gelmesin (houses: IstSokak.houses)
static func sira_sec(houses: Array) -> void:
	_secim.clear()
	var onceki := {}
	for h: Dictionary in houses:
		var c: Vector2 = h["c"]
		if not acik(int(h["v"]), String(h["tip"]), c):
			continue
		var l := adaylar(int(h["v"]), String(h["tip"]))
		var k := _pk(c.x, c.y)
		var i := posmod(hash(k), l.size())
		var s := str(h.get("sira", -1))
		if l.size() > 1 and onceki.get(s, "") == l[i][0]:
			i = (i + 1) % l.size()
		_secim[k] = l[i]
		onceki[s] = l[i][0]


# ---------------------------------------------------------------- dizim

## l: [[v, tip, Transform3D]] (konak yerelinde)
static func diz(kok: Node3D, l: Array) -> void:
	if l.is_empty():
		return
	var t0 := Time.get_ticks_msec()
	var d: Array = []
	for e: Array in l:
		d.append_array(_ornek(e))
	var n0 := kok.get_child_count()
	Kur.diz(kok, d, HUCRE)
	k2.clear()
	for i in range(n0, kok.get_child_count()):
		var m := kok.get_child(i) as MultiMeshInstance3D
		if m != null and String(m.name).contains("_k2_"):
			var c := Vector2i(floori(m.position.x / HUCRE[2]), floori(m.position.z / HUCRE[2]))
			if not k2.has(c):
				k2[c] = []
			(k2[c] as Array).append(m)
	golge_diz(kok, d.map(func(e: Array) -> Array: return [e[0]["parca"], e[1]]))
	print("SEMTEV ev=%d ornek=%d ms=%d" % [l.size(), d.size(), Time.get_ticks_msec() - t0])


## [v, tip, konum] → [[kayıt, parça konumu]] (geniş ev iki parçadan oluşabilir)
static func _ornek(e: Array) -> Array:
	var d: Array = []
	var x: Transform3D = e[2]
	var s := sec(int(e[0]), String(e[1]), x.origin)
	var en: float = sinif(int(e[0]), String(e[1]))["L"] if int(s[2]) > 1 else 0.0
	var renk := _duvar(x.origin)
	for i in int(s[2]):
		var kay := (float(i) + 0.5) / float(s[2]) * en - en * 0.5
		var ol: Vector3 = s[1]
		var xf := Transform3D(Basis(x.basis.x * ol.x, x.basis.y * ol.y, x.basis.z * ol.z), x * Vector3(kay, 0.0, 0.0))
		var ton := 0.12 + 0.76 * float(posmod(hash(Vector2i(roundi(xf.origin.x * 10.0), roundi(xf.origin.z * 10.0))), 101)) / 100.0
		d.append([{"id": "", "semt": "", "parca": s[0], "k": 0, "ton": ton, "siva": renk if i == 0 else renk.lerp(Color.WHITE, 0.5), "golgesiz": true}, xf])
	return d


# ---------------------------------------------------------------- uzak (> 430 m): hücre başına tek ağ, kitin k2'sinden

static var k2 := {}                     # hücre (400 m) → k2 örnekleri: uzak ağ görününce saklanırlar (visibility_parent)
static var _uzak := {}                  # [parça, ton] → [köşe, normal, renk, uv, uv2, kod, üçgen]

static func _uzak_kaynak(parca: String, ton: int) -> Array:
	var k := [parca, ton]
	if not _uzak.has(k):
		var a := Kit.ag(parca, 2).surface_get_arrays(0)
		var c := PackedColorArray(a[Mesh.ARRAY_COLOR])
		for i in c.size():                                    # birleşik ağda örnek tonu yok: evden eve fark köşe tonundan gelir
			c[i].a = clampf(c[i].a + (ton - 1) * 0.22, 0.0, 1.0)
		var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else a[Mesh.ARRAY_TEX_UV]
		_uzak[k] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], c, a[Mesh.ARRAY_TEX_UV], u2, a[Mesh.ARRAY_CUSTOM0], a[Mesh.ARRAY_INDEX]]
	return _uzak[k]


## l: [[v, tip, dünya konumu]]; ağ cen'e göre. Çatı rotasının ince parçaları uzakta çizilmez. Boşsa null
static func uzak_ag(l: Array, cen: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var k := PackedFloat32Array()
	var ix := PackedInt32Array()
	for e: Array in l:
		if String(e[1]).begins_with("c_") and e[1] != "c_kule":
			continue
		for o: Array in _ornek(e):
			var x: Transform3D = o[1]
			var a := _uzak_kaynak(o[0]["parca"], posmod(roundi(float(o[0]["ton"]) * 100.0), 3))
			var b: int = v.size()
			v.append_array(Transform3D(x.basis, x.origin - cen) * (a[0] as PackedVector3Array))
			n.append_array(Transform3D(x.basis.orthonormalized(), Vector3.ZERO) * (a[1] as PackedVector3Array))
			c.append_array(a[2])
			u.append_array(a[3])
			u2.append_array(a[4])
			k.append_array(a[5])
			for i: int in a[6]:
				ix.append(b + i)
	if v.is_empty():
		return null
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_COLOR] = c
	d[Mesh.ARRAY_TEX_UV] = u
	d[Mesh.ARRAY_TEX_UV2] = u2
	d[Mesh.ARRAY_CUSTOM0] = k
	d[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	am.surface_set_material(0, Kit.ag(_havuz[0][0], 2).surface_get_material(0))
	return am

## Gölge ayrı ve sade gövdeden, hücre başına tek ağ: k0'ın bittiği yerden ötedeki ev (ve avlu duvarı) da sokağa gölge düşürür. l: [[parça, konum]]
static func golge_diz(kok: Node3D, l: Array) -> void:
	var g := {}
	for e: Array in l:
		var o: Vector3 = (e[1] as Transform3D).origin
		var gk := Vector2i(floori(o.x / HUCRE[0]), floori(o.z / HUCRE[0]))
		if not g.has(gk):
			g[gk] = []
		(g[gk] as Array).append(e)
	for gk: Vector2i in g:
		var c := Vector3((gk.x + 0.5) * HUCRE[0], (g[gk][0][1] as Transform3D).origin.y, (gk.y + 0.5) * HUCRE[0])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e: Array in g[gk]:
			st.append_from(_golge(e[0]), 0, Transform3D(e[1].basis, e[1].origin - c))
		var mi := MeshInstance3D.new()
		mi.name = "EvGolge_%d_%d" % [gk.x, gk.y]
		mi.mesh = st.commit()
		mi.position = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.visibility_range_end = 110.0 + HUCRE[0] * 0.75
		for a: String in ["no_walk", "no_bake", "birlik_yok"]:
			mi.set_meta(a, true)
		kok.add_child(mi)


static var _golgeler := {}

## Yalnız köşe ve üçgen taşıyan gölge gövdesi (kitin "g" ağı; yoksa k2)
static func _golge(parca: String) -> ArrayMesh:
	if not _golgeler.has(parca):
		var m := Kit.golge(parca)
		if m == null:
			m = Kit.ag(parca, 2)
		var a := m.surface_get_arrays(0)
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		o[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
		o[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
		_golgeler[parca] = am
	return _golgeler[parca]


static func _duvar(o: Vector3) -> Color:
	var t: Color = Ton.ev(o)[0]
	var c: Color = SIVA[posmod(hash(_pk(o.x, o.z)) / 11, SIVA.size())]
	return c if t == Color.WHITE else Color(lerpf(1.0, t.r, 0.6), lerpf(1.0, t.g, 0.6), lerpf(1.0, t.b, 0.6)) * c.lerp(Color.WHITE, 0.5)


# ---------------------------------------------------------------- yüzey sorguları (hayat_veri: baca, kandil, pencere ışığı)

static func adi(v: int, tip: String, o: Vector3) -> String:
	var s := sec(v, tip, o)
	return "" if int(s[2]) != 1 else "semt:%s|%.4f|%.4f|%.4f" % [s[0], s[1].x, s[1].y, s[1].z]


static func _coz(ad: String) -> Array:
	var p := ad.trim_prefix("semt:").split("|")
	return [p[0], Vector3(float(p[1]), float(p[2]), float(p[3]))]


static func _yuz(parca: String) -> PackedVector3Array:
	if not _isin.has(parca):
		_isin[parca] = Kit.ag(parca, 1).get_faces()
	return _isin[parca]


static var _okuma := {}                  # [parça, yön, ızgara] → uzaklık

static func cephe_z(ad: String, x: float, y: float) -> float:
	var c := _coz(ad)
	var ol: Vector3 = c[1]
	var t := _oku(c[0], 0, snappedf(x / ol.x, 0.1), snappedf(y / ol.y, 0.1))
	return (60.0 - t) * ol.z if t < INF else NAN


static func ust_y(ad: String, x: float, z: float) -> float:
	var c := _coz(ad)
	var ol: Vector3 = c[1]
	var t := _oku(c[0], 1, snappedf(x / ol.x, 0.2), snappedf(z / ol.z, 0.2))
	return (80.0 - t) * ol.y if t < INF else NAN


static func _oku(parca: String, yon: int, a: float, b: float) -> float:
	var k := [parca, yon, roundi(a * 10.0), roundi(b * 10.0)]
	if not _okuma.has(k):
		_okuma[k] = _isin_at(_yuz(parca), Vector3(a, b, 60.0) if yon == 0 else Vector3(a, 80.0, b), Vector3(0, 0, -1) if yon == 0 else Vector3(0, -1, 0))
	return _okuma[k]


static func _isin_at(f: PackedVector3Array, o: Vector3, d: Vector3) -> float:
	var en := INF
	for i in range(0, f.size(), 3):
		var c: Variant = Geometry3D.ray_intersects_triangle(o, d, f[i], f[i + 1], f[i + 2])
		if c != null:
			en = minf(en, o.distance_to(c))
	return en


# ---------------------------------------------------------------- üretilen biçimler

## Çatı rotasının parçası (IstCati "c_*"): P15'in aynı ölçüde çizdiği varsa o, yoksa çarpışma kutularından ahşap ya da taş
static func _cati_parca(v: int, tip: String) -> Array:
	if tip == "c_kalas" and Kit.var_mi("cati_kalas_kopru40"):
		return ["cati_kalas_kopru40", Vector3(1.0, 1.0, v / 40.0), 1]
	if tip == "c_kule" and v == 30 and Kit.var_mi("cati_bakis_yeri"):
		return ["cati_bakis_yeri", Vector3.ONE, 1]
	if tip == "c_saman" and Kit.var_mi("saman_yigini_0"):
		return ["saman_yigini_0", Vector3(1.0, 0.7, 1.0), 1]
	var ad := "uretilen_%s_%d" % [tip, v]
	if not Kit.var_mi(ad):
		var l: Array = []
		for c: Array in IstCati.shapes_parca(v, tip):
			var ah := tip in ["c_merd", "c_ayak", "c_kalas"]
			if c[0] is BoxShape3D:
				l.append([c[1], (c[0] as BoxShape3D).size, AHSAP if ah else TAS_AK, AHSAP if ah else TAS])
		var m := kutular_ag(l)
		var b := m.get_aabb()
		Kit.uretilen_ekle(ad, {0: m, 1: m, 2: m}, [b.position.x, b.position.y, b.position.z], [b.end.x, b.end.y, b.end.z])
	return [ad, Vector3.ONE, 1]


## Kit malzemesinde birleşik kutu ağı. l: [[Transform3D (kutu merkezi), boyut, üst kodu, yan kodu]]
static func kutular_ag(l: Array) -> ArrayMesh:
	var ornek := Kit.ag(_havuz[0][0], 1)
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	var s := ornek.surface_get_arrays(0)
	for i in Mesh.ARRAY_MAX:
		if s[i] != null:
			o[i] = type_convert([], typeof(s[i]))
	for e: Array in l:
		var n0 := (o[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		_kutu(o, Vector3.ZERO, e[1], e[2], e[3])
		var x: Transform3D = e[0]
		var b := x.basis.orthonormalized()
		for i in range(n0, (o[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()):
			o[Mesh.ARRAY_VERTEX][i] = x * (o[Mesh.ARRAY_VERTEX][i] as Vector3)
			o[Mesh.ARRAY_NORMAL][i] = b * (o[Mesh.ARRAY_NORMAL][i] as Vector3)
			if o[Mesh.ARRAY_TANGENT] != null:
				var t := b * Vector3(o[Mesh.ARRAY_TANGENT][i * 4], o[Mesh.ARRAY_TANGENT][i * 4 + 1], o[Mesh.ARRAY_TANGENT][i * 4 + 2])
				o[Mesh.ARRAY_TANGENT][i * 4] = t.x
				o[Mesh.ARRAY_TANGENT][i * 4 + 1] = t.y
				o[Mesh.ARRAY_TANGENT][i * 4 + 2] = t.z
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, (ornek.surface_get_format(0) as int) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	am.surface_set_material(0, ornek.surface_get_material(0))
	return am


const TAS := 2 | (13 << 5)
const TAS_AK := 2
const SIVA_K := 12 | (36 << 5)
const TOPRAK := 18
const HARPUSTA := 8
const AHSAP := 14 | (34 << 5)


static func uret_ad(L: float, H: float, D: float, cati: String, merdiven: bool, cesit: int) -> String:
	var ad := "uretilen_%s%s_%d_%d_%d_%d" % [cati, "m" if merdiven else "", roundi(L * 10), roundi(H * 10), roundi(D * 10), cesit]
	if Kit.var_mi(ad):
		return ad
	# kaynak: tek katlı, ölçüsü en yakın olan (ikinci çeşit ikinci en yakın)
	var h := _havuz.filter(func(x: Array) -> bool: return (float(x[2]) > 4.6) == (H > 4.6) and not bool(x[4]))
	h.sort_custom(func(x: Array, y: Array) -> bool: return absf(float(x[1]) - L) + absf(float(x[3]) - D) * 0.3 < absf(float(y[1]) - L) + absf(float(y[3]) - D) * 0.3)
	var k: Array = h[mini(cesit, h.size() - 1)]
	var ag := {}
	for n in 3:
		ag[n] = _uret(k, n, L, H, D, cati, merdiven)
	Kit.uretilen_ekle(ad, ag, [-L * 0.5, 0.0, -D * 0.5], [L * 0.5 + (1.0 if merdiven else 0.0), H, D * 0.5])
	return ad


## Parçalı doğrusal eşleme: kenarlardaki [a] pay aynen kalır, ortası gerilir (kapı, söve, saçak bozulmaz)
static func _esle(q: float, yarim: float, yeni: float, a: float) -> float:
	var ic := yarim - a
	if absf(q) >= ic:
		return signf(q) * (absf(q) - yarim + yeni)
	return q / ic * maxf(yeni - a, 0.1)


## Kaynak evin köşeleri yeni ölçüye taşınır, düz damlıda dam ve saçak üçgenleri sıradan çıkar (köşe dizileri olduğu gibi kalır)
static func _uret(kay: Array, k: int, L: float, H: float, D: float, cati: String, merdiven: bool) -> ArrayMesh:
	var m := Kit.ag(kay[0], k)
	var o := m.surface_get_arrays(0)
	var v: PackedVector3Array = o[Mesh.ARRAY_VERTEX]
	var cu: PackedFloat32Array = o[Mesh.ARRAY_CUSTOM0]
	var ix: PackedInt32Array = o[Mesh.ARRAY_INDEX]
	var h0: float = kay[2]
	var sx: float = L / float(kay[1])
	var yd: float = float(kay[3]) * 0.5
	var duz := cati != "kiremit"
	var y2 := minf(2.15, H - 0.05)                    # kapı ve pencere boyu: altı aynen kalır
	var cik := PackedByteArray()                      # 1: dam ailesinden köşe, 2: saçaktan taşan ya da dam altı ahşabı
	cik.resize(v.size())
	for i in v.size():
		var p := v[i]
		var y := p.y
		if y > h0:
			y = H if duz else H + (y - h0)
		elif y > y2:
			y = y2 + (y - y2) / (h0 - y2) * (H - y2)
		v[i] = Vector3(p.x * sx, y, _esle(p.z, yd, D * 0.5, 0.35))
		if duz:
			var q := int(cu[i] + 0.5)
			var kat := q & 31
			var pal := (q >> 5) & 127
			if kat == 17 or (pal >= 21 and pal <= 26):
				cik[i] = 1
			elif p.y > h0 - 0.45 and (kat == 14 or kat == 15 or absf(p.z) > yd + 0.30 or absf(p.x) * sx > L * 0.5 + 0.12):
				cik[i] = 2
	if duz:
		var yix := PackedInt32Array()
		yix.resize(ix.size())
		var w := 0
		for i in range(0, ix.size(), 3):
			if cik[ix[i]] + cik[ix[i + 1]] + cik[ix[i + 2]] > 0:
				continue
			yix[w] = ix[i]
			yix[w + 1] = ix[i + 1]
			yix[w + 2] = ix[i + 2]
			w += 3
		yix.resize(w)
		ix = yix
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_INDEX] = ix
	if duz:
		_dam(o, k, L, H, D, cati == "teras", merdiven)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, (m.surface_get_format(0) as int) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	am.surface_set_material(0, m.surface_get_material(0))
	return am


## Düz dam, korkuluk ve dış merdiven: IstEvler.shapes'in kutularıyla aynı yerde (dam H … H+0,18; korkuluk 1 m; basamaklar)
static func _dam(o: Array, k: int, L: float, H: float, D: float, teras: bool, merdiven: bool) -> void:
	var mx := -0.05 if merdiven else 0.0
	var en := L + (0.1 if merdiven else 0.2)
	_kutu(o, Vector3(mx, H + 0.05, 0.0), Vector3(en, 0.10, D + 0.2), AHSAP, AHSAP)
	_kutu(o, Vector3(mx, H + 0.14, 0.0), Vector3(en + 0.06, 0.08, D + 0.26), TOPRAK, SIVA_K)
	if k == 0:                                         # hatıl başları ön yüzde
		var m := int(L / 0.62)
		for i in m:
			_kutu(o, Vector3(-L * 0.5 + (i + 0.5) * L / m, H - 0.09, D * 0.5 + 0.12), Vector3(0.13, 0.13, 0.36), AHSAP, AHSAP)
	if teras:
		var kr := [[Vector3(-0.2, H + 0.68, D * 0.5 - 0.15), Vector3(L - 0.4, 1.0, 0.3)]]
		for sd in [-1, 1]:
			kr.append([Vector3(sd * (L * 0.5 - 0.25), H + 0.68, D * 0.2), Vector3(0.3, 1.0, D * 0.6)])
		for b: Array in kr:
			_kutu(o, b[0], b[1], SIVA_K, SIVA_K)
			if k < 2:
				_kutu(o, (b[0] as Vector3) + Vector3(0, 0.52, 0), (b[1] as Vector3) * Vector3(1, 0, 1) + Vector3(0.10, 0.07, 0.10), HARPUSTA, HARPUSTA)
	if not merdiven:
		return
	var top := H + (0.18 if teras else 0.2)
	var n := int(ceil(top / 0.30))
	var rise := top / n
	var stepd := (D - 0.6) / n
	var x0 := L * 0.5
	for i in 2:
		_kutu(o, Vector3(x0 + 0.5, -0.82 - i * 0.15, D * 0.5 + 0.15 + i * 0.3), Vector3(1.0, 1.6 - i * 0.3, 0.3), TAS_AK, TAS)
	if k == 2:                                          # uzak: tek rampa
		_rampa(o, x0, x0 + 1.0, D * 0.5 - 0.2, D * 0.5 - 0.2 - n * stepd, rise, top, 0.0)
		return
	for i in n:
		var zz := D * 0.5 - 0.2 - (i + 0.5) * stepd
		_kutu(o, Vector3(x0 + 0.42, (i + 1) * rise - rise * 0.5, zz), Vector3(0.88, rise, stepd + (0.04 if k == 0 else 0.0)), TAS_AK, TAS, 0b001101)
	# yan duvar ve korkuluğu tek eğik yüz
	_rampa(o, x0 + 0.84, x0 + 1.0, D * 0.5 - 0.2, D * 0.5 - 0.2 - n * stepd, rise + 0.95, top + 0.95, -1.2)


## Yüzler: ust kodu üst yüze, yan kodu yanlara. maske bitleri: 1 üst, 2 alt, 4 ön (+z), 8 arka, 16 sol, 32 sağ
static func _kutu(o: Array, m: Vector3, b: Vector3, ust: int, yan: int, maske := 0b111101) -> void:
	var h := b * 0.5
	var yz := [[Vector3.UP, Vector3(1, 0, 0), Vector3(0, 0, -1), ust], [Vector3.DOWN, Vector3(1, 0, 0), Vector3(0, 0, 1), yan], [Vector3.BACK, Vector3(1, 0, 0), Vector3(0, 1, 0), yan],
		[Vector3.FORWARD, Vector3(-1, 0, 0), Vector3(0, 1, 0), yan], [Vector3.LEFT, Vector3(0, 0, 1), Vector3(0, 1, 0), yan], [Vector3.RIGHT, Vector3(0, 0, -1), Vector3(0, 1, 0), yan]]
	for i in 6:
		if maske & (1 << i) == 0:
			continue
		var f: Array = yz[i]
		var u := (f[1] as Vector3) * h.dot((f[1] as Vector3).abs())
		var w := (f[2] as Vector3) * h.dot((f[2] as Vector3).abs())
		var c := m + (f[0] as Vector3) * h.dot((f[0] as Vector3).abs())
		_dort(o, [c - u - w, c + u - w, c + u + w, c - u + w], f[0], f[1], f[2], f[3])


## z0 → z1 boyunca y0'dan y1'e çıkan duvar (iki yan, üst, iki uç)
static func _rampa(o: Array, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, dip: float) -> void:
	var eg := Vector3(0, y1 - y0, z1 - z0).normalized()
	_dort(o, [Vector3(x1, dip, z0), Vector3(x1, dip, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z0)], Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP, TAS)
	_dort(o, [Vector3(x0, dip, z1), Vector3(x0, dip, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z1)], Vector3.LEFT, Vector3(0, 0, 1), Vector3.UP, TAS)
	_dort(o, [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)], Vector3(1, 0, 0).cross(eg), Vector3(1, 0, 0), eg, HARPUSTA)
	_dort(o, [Vector3(x0, dip, z0), Vector3(x1, dip, z0), Vector3(x1, y0, z0), Vector3(x0, y0, z0)], Vector3.BACK, Vector3(1, 0, 0), Vector3.UP, TAS)
	_dort(o, [Vector3(x1, dip, z1), Vector3(x0, dip, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1)], Vector3.FORWARD, Vector3(-1, 0, 0), Vector3.UP, TAS)


static func _dort(o: Array, p: Array, nr: Vector3, u: Vector3, w: Vector3, kod: int) -> void:
	var n0: int = (o[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for q: Vector3 in p:
		o[Mesh.ARRAY_VERTEX].append(q)
		o[Mesh.ARRAY_NORMAL].append(nr)
		if o[Mesh.ARRAY_TANGENT] != null:
			o[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([u.x, u.y, u.z, 1.0]))
		var kir := clampf(0.30 - q.y * 0.22, 0.02, 0.45) if absf(nr.y) < 0.5 else 0.10
		o[Mesh.ARRAY_COLOR].append(Color(0.92, 0.85, kir, 0.5 + 0.12 * sin(q.x * 3.1 + q.z * 1.7)))
		var uv := Vector2(q.dot(u), -q.dot(w)) * 0.5
		o[Mesh.ARRAY_TEX_UV].append(uv)
		if o[Mesh.ARRAY_TEX_UV2] != null:
			o[Mesh.ARRAY_TEX_UV2].append(uv)
		o[Mesh.ARRAY_CUSTOM0].append(float(kod))
	for i: int in [0, 2, 1, 0, 3, 2]:                    # Godot'un ön yüzü saat yönü
		o[Mesh.ARRAY_INDEX].append(n0 + i)
