extends RefCounted
## ÜSKÜDAR (v2): form 12'nin çevresinde yürünen köy. Yerleşim P12'nin uskudar.json'ı, v2 kıyısına oturtulmuş hâli `ozel_uskudar_veri.gd`.
## Yamaç dik (%25): her ev kendi taş setinin üstünde durur (set duvarı bizim, dokusu P12'nin moloz ve kesme taşı). Yükseklikler çizilen arazi
## ağından (LOD 0, 6 m hücre) okunur; S1 `IstGeo.duzle` çağırırsa set, yol ve evler kendileri uyar.
## P12 parçaları (mescit, iskele, avlu, ek, kıyı, set) malzemeye göre tek ağda birleşir: bütün köy 5–6 çizim.
const SEMT := "Üsküdar"
const BOLUM := []
const DUNYA := "v2"
const PARCA := [
	"uskudar_mescit", "uskudar_iskele", "uskudar_avlu", "uskudar_cekek", "uskudar_yelkenli", "uskudar_kiyi", "uskudar_ek_a",
	"uskudar_ek_b", "uskudar_ek_c", "ev_13_sira", "ev_22_dukkan", "ev_31_dukkan", "ev_32_dukkan", "ev_44_sira", "ev_49_firin",
	"ev_50_sira", "ev_55_sira", "ev_56_sira", "ev_9_sira", "koy_ahir", "koy_ahsap", "koy_bagevi", "koy_balikci", "koy_kerpic",
	"koy_osmanli", "koy_samanlik", "su_kuyu_b", "su_yalak_a", "su_yalak_b", "bostan_gubre", "koy_esya_kumes", "koy_esya_horoz",
	"koy_esya_tavuk_a", "koy_esya_tavuk_b", "bag_dalcit30", "avlu_ip34_a", "kiyi_ag_yigin",
	"kiyi_balik_sergi28", "esya_araba_a", "esya_araba_el", "esya_teker_dik", "esya_cuval_a", "esya_cuval_b", "esya_cuval_c",
	"esya_sepet_a", "esya_sepet_b", "esya_kufe", "esya_testi_a", "esya_testi_b", "kayik_1", "kayik_2", "kayik_govde_0",
	"kayik_govde_1", "kayik_govde_2", "sal_0", "kopru_fici_0", "cali_a", "cinar_a", "defne_a", "fistik_cami_a", "incir_a",
	"servi_a", "zeytin_a", "ot_a_a", "ot_kuru_a", "sur_dibi_a"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const ESLE := preload("res://scripts/world/ist/semt/ozel_s3_esle.gd")
const V := preload("res://scripts/world/ist/semt/ozel_uskudar_veri.gd")
const Zemin := preload("res://scripts/level/zemin.gd")
## Evden eve değişen sıva çarpanı (semt_ev.gd SIVA'sı ile aynı aralık)
const SIVA := [Color(1.0, 1.0, 1.0), Color(0.93, 0.86, 0.76), Color(1.04, 0.90, 0.82), Color(0.88, 0.88, 0.86), Color(1.06, 1.02, 0.92), Color(0.97, 0.92, 0.80)]
const HUC := 6.0            # arazinin LOD 0 hücresi
const KOK0 := -2304.0       # hücre ızgarasının başı (dunya.gd CX0)
const R_K0 := 28.0          # çekirdek evi k0: ortadan (yüzden ≤ 23 m)
const R_K1 := 300.0         # köyün k1'i: köyün ortasından
const MOLOZ := Vector4(0.0, 0.70117, 0.99170, 2.32422)      # P12 b atlası: u0, v üst, v alt, boy (m); en 8 m (duzen.py)
const KESME := Vector4(0.0, 0.70752, 0.99219, 2.27734)      # P12 a atlası
const KAPI := Rect2(0.26660, 0.63379, 0.25195, 0.36523)     # P12 d atlası kapi_b
static var _yh := {}
static var _dunya: Node3D
static var sayim := {}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not S3.tam(PARCA):
		return
	_yh.clear()
	sayim.clear()
	_dunya = ebeveyn
	while _dunya != null and not _dunya.has_method("_karsi_kiyilar"):
		_dunya = _dunya.get_parent() as Node3D
	if _dunya != null:
		_eskiyi_gizle(_dunya)
	var kok := Node3D.new()
	kok.name = "Uskudar"
	ebeveyn.add_child(kok)
	var kot := PackedFloat32Array()
	for e: Array in V.EV:
		kot.append(_kot(e))
	_p12(kok, kot, _setler(kot))
	_evler(kok, kot)
	_agaclar(kok)
	_esyalar(kok)
	_zemin(kok, kot)
	_isiklar(kok, kot)
	kok.add_child(ESLE.new())
	S3.isaretle(kok)
	if not _zmal.shader.code.contains("b9_uygula"):      # zemin ağı araziyle aynı BİRLİK kuralından geçer (gorsel_dil.gd), arazi çevrilmişse kopya zaten öyledir
		kok.get_node("Zemin").remove_meta("birlik_yok")


# ------------------------------------------------------------------ yer

static func _dug(i: int, j: int) -> float:
	var k := Vector2i(i, j)
	if not _yh.has(k):
		_yh[k] = IstGeo.h(KOK0 + i * HUC, KOK0 + j * HUC)
	return _yh[k]


## Çizilen arazi yüzü (LOD 0 üçgenleri): IstGeo.h ile arası yamaçta 20 cm'yi bulur
static func yuz(x: float, z: float) -> float:
	var u := (x - KOK0) / HUC
	var v := (z - KOK0) / HUC
	var i := floori(u)
	var j := floori(v)
	u -= i
	v -= j
	var b := _dug(i + 1, j)
	var c := _dug(i, j + 1)
	if u + v <= 1.0:
		var a := _dug(i, j)
		return a + (b - a) * u + (c - a) * v
	var d := _dug(i + 1, j + 1)
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


static func _yer(x: float, z: float, yaw: float, y := 0.0, olcek := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * olcek), Vector3(x, y, z))


static func _ayak(xf: Transform3D, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	var o := Vector2(1e9, -1e9)
	for i in 7:
		for j in 7:
			var p := xf * Vector3(lerpf(x0, x1, i / 6.0), 0, lerpf(z0, z1, j / 6.0))
			var h := yuz(p.x, p.z)
			o = Vector2(minf(o.x, h), maxf(o.y, h))
	return o


## Döşeme kotu: gövdenin altındaki en yüksek toprak − 12 cm (yamaç eve girmez; alçak yan set duvarıyla dolar)
static func _kot(e: Array) -> float:
	var g: Array = V.GOVDE[e[0]]
	return _ayak(_yer(e[1], e[2], e[3]), g[0], g[1], g[2], g[3]).y - 0.12


static func _mescit_kot() -> float:
	return _ayak(_yer(V.MESCIT[0], V.MESCIT[1], V.MESCIT[2]), -9.6, 10.6, -7.5, 11.0).y - 0.15


# ------------------------------------------------------------------ eski çizim

## dunya.gd'nin kutu evleri ve çokgen ağaçları bütün kıyılarla aynı çoklu ağda: yalnız köyün içindeki örnekler sıfıra iner (kusak_maskele gibi)
static func _eskiyi_gizle(d: Node3D) -> void:
	var pol := PackedVector2Array()
	for p: Array in V.SINIR:
		pol.append(Vector2(p[0], p[1]))
	var ev_pol: PackedVector2Array = Geometry2D.offset_polygon(pol, 75.0)[0]      # turuncu kutu evler köyün hemen arkasında da kalmasın
	var n := 0
	for c in d.get_children():
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("Karsi_"):
			continue
		var al := ev_pol if String(c.name).begins_with("Karsi_ev") else pol
		var mm := (c as MultiMeshInstance3D).multimesh
		for k in mm.instance_count:
			var xf := mm.get_instance_transform(k)
			if xf.basis.get_scale().x > 0.001 and Geometry2D.is_point_in_polygon(Vector2(xf.origin.x, xf.origin.z), al):
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin - Vector3(0, 50, 0)))
				n += 1
	sayim["gizlenen"] = n


# ------------------------------------------------------------------ ağ birleştirme

## parca: [[ağ, dönüşüm], …] → malzemesi aynı yüzeyler tek yüzey. `ilk`: malzeme kimliği → [hazır SurfaceTool, malzeme] (set duvarları)
static func _birlestir(parca: Array, ilk := {}) -> ArrayMesh:
	var st := {}
	var mal := {}
	for k: String in ilk:
		(ilk[k][0] as SurfaceTool).index()      # append_from dizinli ekler: elle yazılan köşeler de dizinli olmalı
		st[k] = ilk[k][0]
		mal[k] = ilk[k][1]
	for q: Array in parca:
		var m: Mesh = _damga(q[0], (q[1] as Transform3D).basis)
		for s in m.get_surface_count():
			var ml := m.surface_get_material(s)
			var k := str(ml.get_instance_id())
			if not st.has(k):
				var t := SurfaceTool.new()
				t.begin(Mesh.PRIMITIVE_TRIANGLES)
				if m is ArrayMesh and (m as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0:
					t.set_custom_format(0, SurfaceTool.CUSTOM_R_FLOAT)
				st[k] = t
				mal[k] = ml
			(st[k] as SurfaceTool).append_from(m, s, q[1])
	var o := ArrayMesh.new()
	for k: String in st:
		(st[k] as SurfaceTool).commit(o)
		o.surface_set_material(o.get_surface_count() - 1, mal[k])
	return o


## P12'nin duvar damgası (UV2.x / 8 = yön, 1…16): birleşen parçanın dönüşü köşelere işlendiği için damga da döner
static var _dam := {}
static func _damga(m: Mesh, b: Basis) -> Mesh:
	var d := posmod(-roundi(b.get_euler().y / (TAU / 16.0)), 16)
	if d == 0 or not (m is ArrayMesh):
		return m
	var an := "%d|%d" % [m.get_instance_id(), d]
	if _dam.has(an):
		return _dam[an]
	var o := ArrayMesh.new()
	var degisti := false
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		if a[Mesh.ARRAY_CUSTOM0] != null or a[Mesh.ARRAY_TEX_UV2] == null:
			_dam[an] = m      # P12 parçası değil: damga taşımaz
			return m
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		for i in u.size():
			var k := floori(u[i].x / 8.0 + 0.5)
			if k > 0 and k < 17:
				u[i].x += 8.0 * (posmod(k - 1 + d, 16) + 1 - k)
				degisti = true
		a[Mesh.ARRAY_TEX_UV2] = u
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		o.surface_set_material(s, m.surface_get_material(s))
	_dam[an] = o if degisti else m
	return _dam[an]


static func _koy(ana: Node3D, ad: String, m: Mesh, bas: float, son: float, golge: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.visibility_range_begin = bas
	mi.visibility_range_end = son
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ana.add_child(mi)
	return mi


# ------------------------------------------------------------------ taş setler

## Mescidin yüzey sırası (parcalar.json): atlasların malzemesi parçanın kendisinden alınır, kitin adlarına bağlanmaz
static func _p12_mal(harf: String) -> Material:
	var m: Mesh = S3.k().ag("uskudar_mescit", 1)
	return m.surface_get_material(["a", "b", "c", "d", "h"].find(harf))


class Duvar:
	## P12 atlasından taş duvar ören küçük yardımcı: yüzeyler dünya metresinde. a kesme taş, b moloz, d kapı
	var a := SurfaceTool.new()
	var b := SurfaceTool.new()
	var d := SurfaceTool.new()
	var uc := 0


	func _init() -> void:
		for s: SurfaceTool in [a, b, d]:
			s.begin(Mesh.PRIMITIVE_TRIANGLES)


	## dörtgen: p0 sol alt, p1 sağ alt, p2 sağ üst, p3 sol üst (dışarıdan bakınca)
	func dort(s: SurfaceTool, p: Array, uv: Array, n: Vector3, r: Array, t: Vector3) -> void:
		var dik := absf(n.y) < 0.6
		var kk := 8.0 * (1 + posmod(roundi(atan2(n.x, -n.z) / (TAU / 16.0)), 16)) if dik else 0.0
		for i: int in [0, 2, 1, 0, 3, 2]:
			var w: Vector3 = p[i]
			s.set_normal(n)
			s.set_tangent(Plane(t, 1.0))
			s.set_uv(uv[i])
			s.set_uv2(Vector2(fposmod((w.x * t.x + w.z * t.z) / 16.0, 2.0) + kk, w.y / 16.0) if dik else Vector2(fposmod(w.x / 16.0, 2.0), w.z / 16.0))
			s.set_color(r[i])
			s.add_vertex(w)
		uc += 2


	static func uv(q: Vector4, u: float, v: float) -> Vector2:
		return Vector2(q.x + u / 8.0, lerpf(q.z, q.y, clampf(v / q.w, 0.0, 1.0)))


	## A'dan B'ye duvar yüzü (dışarıdan bakınca A solda): üstü `ust`, altı arazinin 40 cm altı. Üst sıra kesme taş, 5 cm taşkın;
	## moloz yüz aşağı doğru dışarı yatar (%4): set duvarı dik kutu gibi durmaz
	func yuz(A: Vector2, B: Vector2, ust: float, alt: Callable) -> void:
		var L := A.distance_to(B)
		if L < 0.05:
			return
		var t := Vector3((B.x - A.x) / L, 0, (B.y - A.y) / L)
		var n := Vector3(-t.z, 0, t.x)
		var m := maxi(1, ceili(L / 1.9))
		var u0 := absf(A.x * 0.71 + A.y * 1.37)
		var kes := 0.26
		var c := n * 0.05
		for i in m:
			var P := A.lerp(B, float(i) / m)
			var Q := A.lerp(B, float(i + 1) / m)
			var ha: float = alt.call(P.x, P.y)
			var hb: float = alt.call(Q.x, Q.y)
			var ua := u0 + L * i / m
			var ub := u0 + L * (i + 1) / m
			dort(a, [Vector3(P.x, ust - kes, P.y) + c, Vector3(Q.x, ust - kes, Q.y) + c, Vector3(Q.x, ust, Q.y) + c, Vector3(P.x, ust, P.y) + c],
				[uv(KESME, ua, 0.02), uv(KESME, ub, 0.02), uv(KESME, ub, 0.30), uv(KESME, ua, 0.30)], n, [Color(0.92, 0.4, 0.2, 0), Color(0.92, 0.4, 0.2, 0), Color(1, 0.35, 0.2, 0), Color(1, 0.35, 0.2, 0)], t)
			dort(a, [Vector3(P.x, ust, P.y) + c, Vector3(Q.x, ust, Q.y) + c, Vector3(Q.x, ust, Q.y) - n * 0.34, Vector3(P.x, ust, P.y) - n * 0.34],
				[uv(KESME, ua, 0.62), uv(KESME, ub, 0.62), uv(KESME, ub, 0.90), uv(KESME, ua, 0.90)], Vector3.UP, [Color(1, 0.3, 0.35, 0), Color(1, 0.3, 0.35, 0), Color(0.9, 0.3, 0.5, 0), Color(0.9, 0.3, 0.5, 0)], t)
			var y1 := ust - kes
			var r := 0
			while y1 > minf(ha, hb) - 0.39 and r < 4:
				var y0 := y1 - MOLOZ.w
				var pa := clampf(ha - 0.4, y0, y1)
				var pb := clampf(hb - 0.4, y0, y1)
				var k := 3.1 * r
				dort(b, [_e(P, pa, ust, n), _e(Q, pb, ust, n), _e(Q, y1, ust, n), _e(P, y1, ust, n)],
					[uv(MOLOZ, ua + k, pa - y0), uv(MOLOZ, ub + k, pb - y0), uv(MOLOZ, ub + k, y1 - y0), uv(MOLOZ, ua + k, y1 - y0)], n, [_kir(pa, ha), _kir(pb, hb), _kir(y1, hb), _kir(y1, ha)], t)
				y1 = y0
				r += 1


	func _e(p: Vector2, y: float, ust: float, n: Vector3) -> Vector3:
		return Vector3(p.x, y, p.y) + n * (ust - y) * 0.04


	func _kir(y: float, h: float) -> Color:
		return Color(0.80 + 0.20 * smoothstep(-0.1, 0.7, y - h), 0.45, 0.75 * (1.0 - smoothstep(0.3, 1.5, y - h)), 0)


static func _y(p: Vector3, h: float) -> Vector3:
	return Vector3(p.x, h, p.z)


## Her evin seti: ön seki 1,4 m, yanlar 35 cm; merdiven ön sekinin ucundan yana iner
static func _setler(kot: PackedFloat32Array) -> Duvar:
	var w := Duvar.new()
	var alt := func(x: float, z: float) -> float: return yuz(x, z)
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		var xf := _yer(e[1], e[2], e[3])
		var L := kot[i] - 0.03
		var x0: float = g[0] - 0.35
		var x1: float = g[1] + 0.35
		var z1: float = g[3] + 1.4
		_cevre(w, xf, x0, x1, float(g[2]) - 0.30, z1, L, alt)
		if e[6] == 1:
			var s: float = e[5]
			_basamak(w, xf, Vector3(x1 if s > 0 else x0, 0, float(g[3]) + 0.75), Vector3(s, 0, 0), 0.64, L, alt, 20)
		# yüksek setin altında ahır kapısı
		var orta := xf * Vector3(-0.18 * (x1 - x0) * float(e[5]), 0, z1)
		var yk := yuz(orta.x, orta.z)
		if L - yk > 2.15:
			var n := xf.basis.z
			var t := xf.basis.x
			var c := Vector3(orta.x, 0, orta.z) + n * (0.04 * (L - yk) + 0.045)
			var up := Vector3.UP
			w.dort(w.d, [c - t * 0.58 + up * (yk - 0.12), c + t * 0.58 + up * (yk - 0.12), c + t * 0.58 + up * (yk + 1.72) - n * 0.05, c - t * 0.58 + up * (yk + 1.72) - n * 0.05],
				[Vector2(KAPI.position.x, KAPI.end.y), KAPI.end, Vector2(KAPI.end.x, KAPI.position.y), KAPI.position], n, [Color(0.75, 0.5, 0.6, 0), Color(0.75, 0.5, 0.6, 0), Color(0.9, 0.5, 0.2, 0), Color(0.9, 0.5, 0.2, 0)], t)
	# mescidin sekisi ve kapısının önünden düz inen basamaklar
	var mx := _yer(V.MESCIT[0], V.MESCIT[1], V.MESCIT[2])
	var ml := _mescit_kot() - 0.03
	_cevre(w, mx, -10.3, 11.3, -9.2, 11.7, ml, alt)
	_basamak(w, mx, Vector3(0, 0, 11.7), Vector3(0, 0, 1), 1.25, ml, alt, 24)
	# rıhtımın kara yüzü: P12 parçasında bu yüz yok (toprağa gömülü sayılmış), alçak uçta içi görünüyordu
	var ix := _yer(V.ISKELE[0], V.ISKELE[1], V.ISKELE[2])
	var ia := ix * Vector3(12, 0, -7)
	var ib := ix * Vector3(-13, 0, -7)
	w.yuz(Vector2(ia.x, ia.z), Vector2(ib.x, ib.z), 1.02, alt)
	return w


static func _cevre(w: Duvar, xf: Transform3D, x0: float, x1: float, z0: float, z1: float, L: float, alt: Callable) -> void:
	var k: Array[Vector2] = []
	for q: Vector2 in [Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0, z0)]:
		var p := xf * Vector3(q.x, 0, q.y)
		k.append(Vector2(p.x, p.z))
	for s in 4:
		var A := k[s]
		var B := k[(s + 1) % 4]
		var M := (A + B) * 0.5
		if minf(minf(yuz(A.x, A.y), yuz(B.x, B.y)), yuz(M.x, M.y)) < L - 0.06:      # toprak setten yüksekse duvar görünmez
			w.yuz(A, B, L, alt)


## bas: ilk basamağın dibi (yerel), yon: iniş yönü (yerel birim), yar: yarı en. Basamak 20 × 29 cm, toprağa varınca biter
static func _basamak(w: Duvar, xf: Transform3D, bas: Vector3, yon: Vector3, yar: float, L: float, alt: Callable, enc: int) -> void:
	var d := xf.basis * yon
	var o := xf * bas
	var y := Vector3.UP.cross(d)      # aşağıdan bakana göre sağ
	var K := KESME
	var c0 := Color(0.86, 0.4, 0.45, 0)
	var c1 := Color(1.0, 0.35, 0.3, 0)
	for n in enc:
		var a := o + d * (0.29 * n)
		var b := o + d * (0.29 * (n + 1))
		var m := (a + b) * 0.5
		var ust := L - 0.2 * (n + 1)
		var h: float = alt.call(m.x, m.z)
		if ust <= h - 0.02:
			break
		var dip := h - 0.35
		var u := 1.7 * n + fposmod(absf(o.x), 6.0)
		w.dort(w.a, [_y(b - y * yar, ust), _y(b + y * yar, ust), _y(a + y * yar, ust), _y(a - y * yar, ust)],
			[Duvar.uv(K, u, 0.62), Duvar.uv(K, u + 2 * yar, 0.62), Duvar.uv(K, u + 2 * yar, 0.92), Duvar.uv(K, u, 0.92)], Vector3.UP, [c1, c1, c0, c0], y)
		var r0 := maxf(ust - 0.24, dip)
		w.dort(w.a, [_y(b - y * yar, r0), _y(b + y * yar, r0), _y(b + y * yar, ust), _y(b - y * yar, ust)],
			[Duvar.uv(K, u, 0.02), Duvar.uv(K, u + 2 * yar, 0.02), Duvar.uv(K, u + 2 * yar, 0.28), Duvar.uv(K, u, 0.28)], d, [c0, c0, c1, c1], y)
		var h1 := minf(ust - dip, MOLOZ.w)
		for s: float in [1.0, -1.0]:
			var p := (b if s > 0 else a) + y * yar * s
			var q := (a if s > 0 else b) + y * yar * s
			var v := 4.0 - 0.29 * n * s
			w.dort(w.b, [_y(p, ust - h1), _y(q, ust - h1), _y(q, ust), _y(p, ust)],
				[Duvar.uv(MOLOZ, v, MOLOZ.w - h1), Duvar.uv(MOLOZ, v + 0.29, MOLOZ.w - h1), Duvar.uv(MOLOZ, v + 0.29, MOLOZ.w), Duvar.uv(MOLOZ, v, MOLOZ.w)], y * s, [c0, c0, c1, c1], -d * s)


# ------------------------------------------------------------------ P12 parçaları

static func _p12(kok: Node3D, kot: PackedFloat32Array, w: Duvar) -> void:
	var L := []      # [ad, dönüşüm]
	L.append(["uskudar_mescit", _yer(V.MESCIT[0], V.MESCIT[1], V.MESCIT[2], _mescit_kot())])
	L.append(["uskudar_iskele", _yer(V.ISKELE[0], V.ISKELE[1], V.ISKELE[2])])
	for q: Array in V.EK:
		var e: Array = V.EV[q[1]]
		L.append([q[0], _yer(e[1], e[2], e[3], kot[q[1]]) * Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), Vector3(q[2], -0.12, 0))])
	for q: Array in V.AVLU:
		var xf := _yer(q[0], q[1], q[2])
		var a := _ayak(xf, -5.5, 5.5, 0.2, 8.5)
		xf.origin.y = lerpf(a.x, a.y, 0.6)
		L.append(["uskudar_avlu", xf])
	for q: Array in V.KIYI:
		if q[0] == "uskudar_cekek":      # kumsalın eğimine yatar
			var xf := _yer(q[1], q[2], q[3])
			var on := xf * Vector3(0, 0, 2.6)
			var ar := xf * Vector3(0, 0, -3.1)
			var y0 := maxf(yuz(on.x, on.z), -0.1)
			var y1 := yuz(ar.x, ar.z)
			xf *= Transform3D(Basis(Vector3.RIGHT, atan2(y1 - y0, 5.7)), Vector3.ZERO)
			xf.origin.y = y0 + (y1 - y0) * 2.6 / 5.7
			L.append([q[0], xf])
		else:
			L.append([q[0], _yer(q[1], q[2], q[3], -0.12)])
	var ilk := {}
	for q: Array in [["a", w.a], ["b", w.b], ["d", w.d]]:
		var ml := _p12_mal(q[0])
		ilk[str(ml.get_instance_id())] = [q[1], ml]
	var k1 := []
	var k2 := []
	for q: Array in L:
		k1.append([S3.k().ag(q[0], 1), q[1]])
		if q[0] != "uskudar_kiyi":
			k2.append([S3.k().ag(q[0], 2), q[1]])
	_koy(kok, "P12_k1", _birlestir(k1, ilk), 0.0, R_K1, true)
	_koy(kok, "P12_k2", _birlestir(k2), R_K1, 0.0, false)
	sayim["set_ucgen"] = w.uc


# ------------------------------------------------------------------ evler

static func _evler(kok: Node3D, kot: PackedFloat32Array) -> void:
	var F := IstGeo.w2(2900.0, 1900.0)
	var K := S3.k()
	var ob := [{}, {}, {}]      # öbek → tür → [dönüşüm, ton]: 0 iskelenin çevresi, 1 ve 2 köyün iki ucu (karşı uçtan bakınca k2 yeter)
	var k2 := [[], [], []]
	var koy := [[], [], []]      # P16 köy evleri: az sayıda çok tür, k1'leri öbek başına tek ağ
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var xf := _yer(e[1], e[2], e[3], kot[i])
		var sv: Color = SIVA[(i * 5 + i / 6) % 6]
		if (e[0] == "ev_44_sira" or e[0] == "ev_55_sira") and i % 3 != 0:      # iki katlıların sıvası aşı kırmızısı: köyde azı öyle kalsın
			sv = Color(0.98, 1.38, 1.55) * sv
		var ton := Color(0.15 + 0.75 * fmod((i + 1) * 0.618, 1.0), sv.r, sv.g, sv.b)      # x taş tonu, yzw sıva (semt_kit _ev_golgelendirici)
		var d := Vector2(e[1], e[2]) - F
		var b := 0 if d.length() < 112.0 else (1 if d.dot(Vector2(0.72, -0.69)) > 0.0 else 2)
		k2[b].append([K.ag(e[0], 2), xf])
		if e[4] == 1:
			S3.coklu(kok, "Ev%02d_k0" % i, K.ag(e[0], 0), [xf], [], [ton], 0.0, R_K0, true)
			S3.coklu(kok, "Ev%02d_k1" % i, K.ag(e[0], 1), [xf], [], [ton], R_K0, R_K1, true)
			continue
		if String(e[0]).begins_with("koy_"):
			koy[b].append([K.ag(e[0], 1), xf])
			continue
		if not ob[b].has(e[0]):
			ob[b][e[0]] = [[], []]
		ob[b][e[0]][0].append(xf)
		ob[b][e[0]][1].append(ton)
	for b in 3:
		var ab := _kutusu(k2[b])
		var R := R_K1 if b == 0 else Vector2(ab.size.x, ab.size.z).length() * 0.5 + 40.0
		for a: String in ob[b]:
			var mi := S3.coklu(kok, "Ev%s_%s_k1" % ["OBU"[b], a], K.ag(a, 1), ob[b][a][0], [], ob[b][a][1], 0.0, R, true)
			mi.custom_aabb = ab      # görünme aralığı kutunun ortasından ölçülür: öbeğin bütün türleri k1 → k2 birlikte geçsin
		if not koy[b].is_empty():
			_koy(kok, "EvKoy%s_k1" % "OBU"[b], _birlestir(koy[b]), 0.0, R, true).custom_aabb = ab
		_koy(kok, "Ev%s_k2" % "OBU"[b], _birlestir(k2[b]), R, 0.0, false)


static func _kutusu(L: Array) -> AABB:
	var ab := AABB()
	for i in L.size():
		var q: AABB = (L[i][1] as Transform3D) * (L[i][0] as Mesh).get_aabb()
		ab = q if i == 0 else ab.merge(q)
	return ab


# ------------------------------------------------------------------ ağaçlar

static func _agaclar(kok: Node3D) -> void:
	var K := S3.k()
	var F := IstGeo.w2(2900.0, 1900.0)
	var uzak := {}
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var i := 0
	for q: Array in V.AGAC + V.CALI:
		i += 1
		var yakin := Vector2(q[1], q[2]).distance_to(F) < 46.0
		var ad := S3.bitki(q[0], i % 2 if yakin else 0)
		var m: Mesh = K.ag(ad, 0)
		var s: float = q[3] / S3.bitki_boy(q[0], i % 2 if yakin else 0)
		var xf := _yer(q[1], q[2], r.randf() * 360.0, yuz(q[1], q[2]) - (0.07 if q[0] == "servi" else 0.02) * float(q[3]), s)
		var ton := Color(r.randf_range(0.25, 0.85), 0, 0, 0)
		if yakin:
			S3.coklu(kok, "Agac%03d_k0" % i, m, [xf], [], [ton], 0.0, 17.0, true)
			S3.coklu(kok, "Agac%03d_k1" % i, K.ag(ad, 1), [xf], [], [ton], 17.0, 150.0, true)
			if q[0] == "cali":
				continue
			S3.coklu(kok, "Agac%03d_k2" % i, K.ag(ad, 2), [xf], [], [ton], 150.0, R_K1, false)
			ad += "|u"
		if not uzak.has(ad):
			uzak[ad] = [[], []]
		uzak[ad][0].append(xf)
		uzak[ad][1].append(ton)
	for ad: String in uzak:
		var yakin := ad.ends_with("|u")
		S3.coklu(kok, "Agac_%s_k2" % ad.replace("|", "_"), K.ag(ad.trim_suffix("|u"), 2), uzak[ad][0], [], uzak[ad][1], R_K1 if yakin else 0.0, 200.0 if ad.contains("cali") else 0.0, not yakin)
	# bağ: sıra sıra kütük
	var bag := [[]]
	for p: Array in V.BAG:
		var k: Array[Vector2] = []
		for c: Array in p:
			k.append(Vector2(c[0], c[1]))
		var nu := roundi((k[0].distance_to(k[1]) + k[3].distance_to(k[2])) * 0.5 / 2.0)
		var nv := roundi((k[0].distance_to(k[3]) + k[1].distance_to(k[2])) * 0.5 / 2.3)
		var y := rad_to_deg(-(k[1] - k[0]).angle())
		for v in nv:
			for u in nu:
				if r.randf() < 0.05:
					continue
				var a := (u + 0.5 + r.randf_range(-0.12, 0.12)) / nu
				var b := (v + 0.5 + r.randf_range(-0.05, 0.05)) / nv
				var w := k[0].lerp(k[1], a).lerp(k[3].lerp(k[2], a), b)
				bag[0].append(_yer(w.x, w.y, y + r.randf_range(-25, 25), yuz(w.x, w.y) - 0.04, r.randf_range(0.85, 1.2)))
	S3.coklu(kok, "Bag", _asma(), bag[0], [], [], 0.0, 330.0, true)
	# set diplerinde ve konma düzünün çevresinde ot
	var obek := Vector2.ZERO
	var ot := {"ot_a": [[], []], "ot_kuru": [[], []], "sur_dibi": [[], []]}
	for n in 520:
		var p: Vector2
		if n < 260:
			var e: Array = V.EV[r.randi() % 11]
			var g: Array = V.GOVDE[e[0]]
			var yan := r.randi() % 4
			var a := r.randf()
			var o := r.randf_range(0.45, 1.0)
			var y := Vector3(lerpf(g[0], g[1], a), 0, float(g[3]) + 1.45 + o)
			if yan == 1:
				y.z = float(g[2]) - 0.3 - o
			elif yan > 1:
				y = Vector3((float(g[1]) + 0.35 + o) if yan == 2 else (float(g[0]) - 0.35 - o), 0, lerpf(g[2], g[3], a))
			var w := _yer(e[1], e[2], e[3]) * y
			p = Vector2(w.x, w.z)
		else:
			if (n - 260) % 5 == 0:      # beşli öbekler
				obek = F + Vector2.from_angle(r.randf() * TAU) * r.randf_range(8.0, 46.0)
			p = obek + Vector2(r.randfn(0.0, 0.8), r.randfn(0.0, 0.8))
			if p.distance_to(F) < 6.5:
				continue
		if _yol_payi(p) > 0.05 or _ev_ici(p) or yuz(p.x, p.y) < 1.4:
			continue
		var ad: String = ["ot_a", "ot_kuru", "sur_dibi"][n % 3]
		ot[ad][0].append(_yer(p.x, p.y, r.randf() * 360.0, yuz(p.x, p.y) - 0.03, r.randf_range(0.8, 1.5)))
		ot[ad][1].append(Color(r.randf_range(0.3, 0.8), 0, 0, 0))
	for ad: String in ot:
		S3.coklu(kok, "Ot_" + ad, K.ag(S3.bitki(ad), 0 if ad == "ot_kuru" else 1), ot[ad][0], [], ot[ad][1], 0.0, 70.0, false)


## Kadeh budanmış alçak asma: burkulmuş gövde, mayıs başının seyrek taze yaprakları (köşe renkli, 52 üçgen)
static func _asma() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 53
	var hal := [[Vector3(0, -0.05, 0), 0.075], [Vector3(0.05, 0.28, 0.02), 0.055], [Vector3(-0.03, 0.55, 0.05), 0.07]]
	for s in 2:
		for k in 3:
			var q: Array[Vector3] = []
			for c: Vector2i in [Vector2i(s, k), Vector2i(s, k + 1), Vector2i(s + 1, k + 1), Vector2i(s + 1, k)]:
				var a := TAU * (c.y % 3) / 3.0 + c.x * 0.7
				q.append((hal[c.x][0] as Vector3) + Vector3(cos(a), 0, sin(a)) * float(hal[c.x][1]))
			var n := (q[2] - q[0]).cross(q[1] - q[0]).normalized()
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_color(Color("4a3a2b") if i < 2 else Color("5d4a37"))
				st.add_vertex(q[i])
	for k in 20:      # yapraklar gövdenin başında dağınık bir top: yönleri ayrı ayrı
		var a := TAU * k * 0.382 + r.randf_range(-0.4, 0.4)
		var y := r.randf_range(-1.0, 1.0)
		var m := Vector3(cos(a), 0, sin(a)) * sqrt(maxf(1.0 - y * y, 0.05)) * r.randf_range(0.16, 0.34) + Vector3(0, 0.68 + y * 0.30, 0)
		var n := (Vector3(cos(a), 0, sin(a)) * r.randf_range(0.3, 1.0) + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(0.2, 1.0), r.randf_range(-0.4, 0.4))).normalized()
		var u := n.cross(Vector3(r.randf() - 0.5, 0.2, r.randf() - 0.5)).normalized() * r.randf_range(0.10, 0.15)
		var v := n.cross(u).normalized() * r.randf_range(0.09, 0.13)
		var c := Color("56702e").lerp(Color("8d9f4a"), r.randf()).darkened(0.30 * clampf(0.5 - y * 0.5, 0.0, 1.0))
		for p: Vector3 in [m - u, m - v, m + u, m - u, m + u, m + v]:
			st.set_normal(n)
			st.set_color(c)
			st.add_vertex(p)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.vertex_color_is_srgb = true
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	ml.roughness = 1.0
	ml.metallic_specular = 0.0
	st.set_material(ml)
	return st.commit()


static func _ev_ici(p: Vector2) -> bool:
	for e: Array in V.EV:
		if absf(float(e[1]) - p.x) + absf(float(e[2]) - p.y) > 14.0:
			continue
		var q := _yer(e[1], e[2], e[3]).affine_inverse() * Vector3(p.x, 0, p.y)
		var g: Array = V.GOVDE[e[0]]
		if q.x > float(g[0]) - 0.4 and q.x < float(g[1]) + 0.4 and q.z > float(g[2]) - 0.35 and q.z < float(g[3]) + 1.5:
			return true
	return false


static func _yol_payi(p: Vector2) -> float:
	var o := 0.0
	for y: Array in V.YOL:
		var c: Array = y[0]
		var en: float = y[1]
		for i in c.size() - 1:
			var a := Vector2(c[i][0], c[i][1])
			if absf(a.x - p.x) + absf(a.y - p.y) > 9.0:
				continue
			var d := Geometry2D.get_closest_point_to_segment(p, a, Vector2(c[i + 1][0], c[i + 1][1])).distance_to(p)
			o = maxf(o, 1.0 - smoothstep(en * 0.36, en * 0.72, d))
	return o


# ------------------------------------------------------------------ eşya

static func _esya_yer(q: Array) -> Transform3D:
	var xf := _yer(q[1], q[2], q[3], 0.0, q[4])
	if q[5] == 2:
		xf.origin.y = 0.02
	elif q[5] == 0:
		xf.origin.y = yuz(q[1], q[2]) - 0.03
	elif q[5] == 3:      # fıçı kitte yatık durur (uzun ekseni z, ortası sıfır)
		xf = Transform3D(xf.basis * Basis(Vector3.RIGHT, PI * 0.5), xf.origin + Vector3(0, yuz(q[1], q[2]) + 0.67 * float(q[4]), 0))
	elif q[5] == 4:
		var ab: AABB = S3.k().ag(q[0], 0).get_aabb()
		xf.origin.y = _ayak(xf, ab.position.x * 0.9, ab.end.x * 0.9, ab.position.z * 0.9, ab.end.z * 0.9).x
	else:      # dört uçtan düzlem: eğime yatar
		var ab: AABB = S3.k().ag(q[0], 0).get_aabb()
		var a := maxf(ab.size.x * 0.42, 0.25)
		var b := maxf(ab.size.z * 0.42, 0.25)
		var c := ab.get_center()
		var u: Array[Vector3] = []
		for k: Vector2 in [Vector2(a, 0), Vector2(-a, 0), Vector2(0, b), Vector2(0, -b)]:
			var p := xf * Vector3(c.x + k.x, 0, c.z + k.y)
			u.append(Vector3(p.x, yuz(p.x, p.z), p.z))
		var ex := (u[0] - u[1]).normalized()
		var n := (u[2] - u[3]).cross(ex).normalized()
		var B := Basis(ex, n, ex.cross(n)).orthonormalized().scaled(Vector3.ONE * float(q[4]))
		xf = Transform3D(B, (u[0] + u[1] + u[2] + u[3]) * 0.25 - B * Vector3(c.x, 0, c.z) - Vector3(0, 0.03, 0))
		if String(q[0]).begins_with("kayik"):      # teknenin sıfırı su çizgisi: karada omurgası toprağa oturur
			var p := xf * Vector3(c.x, 0, c.z)
			xf.origin.y += 0.26 * float(q[4]) + clampf(yuz(p.x, p.z) - (u[0].y + u[1].y + u[2].y + u[3].y) * 0.25, 0.0, 0.25)
	return xf


static func _esyalar(kok: Node3D) -> void:
	var F := IstGeo.w2(2900.0, 1900.0)
	var ob := {}
	for q: Array in V.ESYA:
		var g := "su" if String(q[0]).get_slice("_", 0) in ["kayik", "sal", "kopru"] else ("a" if (Vector2(q[1], q[2]) - F).dot(Vector2(-0.729, 0.684)) > 0.0 else "b")
		if not ob.has(g):
			ob[g] = [[], []]
		var xf := _esya_yer(q)
		ob[g][0].append([S3.k().ag(q[0], 0), xf])
		ob[g][1].append([S3.k().ag(q[0], 1), xf])
	for g: String in ob:
		var R := 22.0 if g == "su" else 32.0
		_koy(kok, "Esya_%s_k0" % g, _birlestir(ob[g][0]), 0.0, R, true)
		_koy(kok, "Esya_%s_k1" % g, _birlestir(ob[g][1]), R, 190.0, true)
	# açıkta demirli iki yelkenli
	for q: Array in [[-46.0, 52.0, 20.0], [88.0, 74.0, 205.0]]:
		var o := _yer(V.ISKELE[0], V.ISKELE[1], V.ISKELE[2]) * Vector3(q[0], 0, q[1])
		var a := S3.anit(kok, "uskudar_yelkenli", _yer(o.x, o.z, float(V.ISKELE[2]) + float(q[2])), 60.0, 250.0)
		a.name = "Yelkenli%d" % int(q[0])


# ------------------------------------------------------------------ zemin: arazinin kendi malzemesi, üstünde yol ve meydan aşınması

static var _zmal: ShaderMaterial
static func _zemin(kok: Node3D, kot: PackedFloat32Array) -> void:
	var px := 0.4
	var alan := Rect2(V.YOL[0][0][0][0], V.YOL[0][0][0][1], 0, 0)
	for y: Array in V.YOL:
		for p: Array in y[0]:
			alan = alan.expand(Vector2(p[0], p[1]))
	for e: Array in V.EV:
		alan = alan.expand(Vector2(e[1], e[2]))
	alan = alan.grow(9.0)
	var W := ceili(alan.size.x / px)
	var H := ceili(alan.size.y / px)
	alan.size = Vector2(W, H) * px
	var d := {}      # sözlük: lambda dışarıdaki diziyi kopyalar, sözlüğü paylaşır
	var bayt := PackedByteArray()
	bayt.resize(W * H * 4)
	d["b"] = bayt
	bayt = PackedByteArray()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var huc := {}
	var gur := FastNoiseLite.new()
	gur.frequency = 0.22
	gur.seed = 3
	var yaz := func(p: Vector2, kanal: int, g: float) -> void:
		var i := int((p.x - alan.position.x) / px)
		var j := int((p.y - alan.position.y) / px)
		if i < 0 or j < 0 or i >= W or j >= H or g <= 0.0:
			return
		var k := (j * W + i) * 4 + kanal
		if kanal == 0:      # kenarı dağınık: ayak izi cetvelle çizilmez
			g *= 0.80 + 0.45 * gur.get_noise_2d(p.x, p.y)
		d["b"][k] = maxi(d["b"][k], int(clampf(g, 0, 1) * 255.0))
		huc[Vector2i(floori((p.x - KOK0) / HUC), floori((p.y - KOK0) / HUC))] = true
	for yi in V.YOL.size():
		var en: float = V.YOL[yi][1]
		var c: Array = V.YOL[yi][0]
		for i in c.size() - 1:
			var a := Vector2(c[i][0], c[i][1])
			var b := Vector2(c[i + 1][0], c[i + 1][1])
			var t := (b - a).normalized()
			var n := t.orthogonal()
			var L := a.distance_to(b)
			var s := 0.0
			while s < L:
				var u := -en * 0.75
				while u <= en * 0.75:
					var p := a + t * s + n * u
					yaz.call(p, 0, 1.1 * (1.0 - smoothstep(en * 0.28, en * 0.80, absf(u))))
					# teker izi (kağnı aralığı 1,3 m), ortasında hayvan izi
					yaz.call(p, 1, (1.0 - smoothstep(0.12, 0.34, absf(absf(u) - 0.66))) * (0.52 if yi == 0 else 0.42))
					if absf(u) < 0.42 and r.randf() < 0.22:
						yaz.call(p, 1, r.randf_range(0.35, 0.6))
					u += px * 0.8
				s += px * 0.8
	# evlerin merdiveninden en yakın yola çiğnenmiş patika; konma düzünden sahil yoluna inen iz
	var iz := []
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		var s: float = e[5]
		var xf := _yer(e[1], e[2], e[3])
		var L := kot[i] - 0.03
		var bx: float = (float(g[1]) + 0.35) if s > 0 else (float(g[0]) - 0.35)
		var n := 0
		while n < 20 and e[6] == 1:
			var q := xf * Vector3(bx + s * (n + 0.5) * 0.29, 0, float(g[3]) + 0.75)
			if L - 0.2 * (n + 1) <= yuz(q.x, q.z):
				break
			n += 1
		var o := xf * Vector3(bx + s * (n * 0.29 + 0.5), 0, float(g[3]) + 0.75)
		iz.append([Vector2(o.x, o.z), 0.95, 17.0])
	var o_ := IstGeo.w2(2900.0, 1900.0)
	iz.append([o_, 1.5, 17.0])
	for q: Array in iz:
		var p0: Vector2 = q[0]
		var en_yakin := Vector2.INF
		for y: Array in V.YOL:
			for i in (y[0] as Array).size() - 1:
				var c := Geometry2D.get_closest_point_to_segment(p0, Vector2(y[0][i][0], y[0][i][1]), Vector2(y[0][i + 1][0], y[0][i + 1][1]))
				if c.distance_to(p0) < en_yakin.distance_to(p0):
					en_yakin = c
		var L := p0.distance_to(en_yakin)
		if L > float(q[2]):
			continue
		var t := (en_yakin - p0) / maxf(L, 0.01)
		var kiv := r.randf_range(-0.6, 0.6)
		var gec := true
		for k in 8:
			if k > 1 and _ev_ici(p0.lerp(en_yakin, k / 8.0)):
				gec = false
		if not gec:
			continue
		var s := 0.0
		while s <= L:
			var m := p0 + t * s + t.orthogonal() * kiv * sin(PI * s / maxf(L, 0.01))
			var u := -1.2
			while u <= 1.2:
				yaz.call(m + t.orthogonal() * u, 0, 0.72 * (1.0 - smoothstep(float(q[1]) * 0.3, float(q[1]) * 0.85, absf(u))))
				u += px * 0.7
			s += px * 0.7
	for a in 80:      # konma düzü: çiğnenmiş, kenarı dağınık
		var p := o_ + Vector2.from_angle(r.randf() * TAU) * 3.4 * sqrt(r.randf())
		for b in 9:
			yaz.call(p + Vector2(b % 3 - 1, b / 3 - 1) * px, 0, 0.55 - 0.09 * p.distance_to(o_))
	# bağın sürülmüş toprağı: sıra araları açık, kütük dipleri koyu
	for p: Array in V.BAG:
		var k: Array[Vector2] = []
		for c: Array in p:
			k.append(Vector2(c[0], c[1]))
		var U := k[0].distance_to(k[1])
		var W_ := k[0].distance_to(k[3])
		var nv := roundi((W_ + k[1].distance_to(k[2])) * 0.5 / 2.3)
		var a := 0.0
		while a <= 1.0:
			var b := 0.0
			while b <= 1.0:
				var c := absf(fposmod(b * nv, 1.0) - 0.5) * 2.0
				var ke := smoothstep(0.0, 0.05, minf(a, 1.0 - a)) * smoothstep(0.0, 0.08, minf(b, 1.0 - b))
				yaz.call(k[0].lerp(k[1], a).lerp(k[3].lerp(k[2], a), b), 0, (0.42 + 0.22 * c) * ke)
				b += px * 0.8 / W_
			a += px * 0.8 / U
	var pol := PackedVector2Array()
	var kut := Rect2(V.MEYDAN[0][0], V.MEYDAN[0][1], 0, 0)
	for p: Array in V.MEYDAN:
		pol.append(Vector2(p[0], p[1]))
		kut = kut.expand(Vector2(p[0], p[1]))
	var yy := kut.position.y
	while yy < kut.end.y:
		var xx := kut.position.x
		while xx < kut.end.x:
			var p := Vector2(xx, yy)
			if Geometry2D.is_point_in_polygon(p, pol):
				var k := 1e9
				for i in pol.size():
					k = minf(k, Geometry2D.get_closest_point_to_segment(p, pol[i], pol[(i + 1) % pol.size()]).distance_to(p))
				yaz.call(p, 0, 1.05 * smoothstep(-0.4, 4.0, k))
				if r.randf() < 0.05:
					yaz.call(p, 1, r.randf_range(0.35, 0.6))
			xx += px
		yy += px
	# yapı dibi: temas kararması ve toprak eteği
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		var xf := _yer(e[1], e[2], e[3])
		for o: float in [0.1, 0.45, 0.8, 1.15]:
			var k := [Vector2(float(g[0]) - 0.35 - o, float(g[2]) - 0.3 - o), Vector2(float(g[1]) + 0.35 + o, float(g[2]) - 0.3 - o), Vector2(float(g[1]) + 0.35 + o, float(g[3]) + 1.4 + o), Vector2(float(g[0]) - 0.35 - o, float(g[3]) + 1.4 + o)]
			for s in 4:
				var A: Vector2 = k[s]
				var B: Vector2 = k[(s + 1) % 4]
				var m := ceili(A.distance_to(B) / 0.36)
				for q in m:
					var p := A.lerp(B, float(q) / m)
					var P := xf * Vector3(p.x, 0, p.y)
					yaz.call(Vector2(P.x, P.z), 3, 0.85 * (1.0 - o / 1.5))
	var img := Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, d["b"])
	var z2: ShaderMaterial = Zemin.v2_malzeme()
	_zmal = z2.duplicate()
	var sh := Shader.new()
	# aynı ekran yerinde, arazinin binde 5 önünde: kaba arazi kademesi (12–48 m hücre) yolu örtmez, titreşme olmaz
	sh.code = z2.shader.code.replace("\tlxz = VERTEX.xz;", "\tlxz = VERTEX.xz;\n\tPOSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.995, 1.0);") \
		.replace("\t\tc = mix(c, sik, yol);", "\t\tsik = mix(sik, c_kum.rgb * vec3(1.04, 0.96, 0.84) * (0.92 + 0.16 * Q.y), smoothstep(10.0, 3.0, ly) * 0.70);\n\t\tc = mix(c, sik, yol);")      # kıyıya inen yol kumlanır
	_zmal.shader = sh
	_zmal.set_shader_parameter("asinma", ImageTexture.create_from_image(img))
	_zmal.set_shader_parameter("asinma_alan", Vector4(alan.position.x, alan.position.y, alan.size.x, alan.size.y))
	_zmal.set_shader_parameter("asinma_acik", 1.0)
	_zmal.set_shader_parameter("asinma_yerel", 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ren := {}
	for h: Vector2i in huc:
		if maxf(maxf(_dug(h.x, h.y), _dug(h.x + 1, h.y)), maxf(_dug(h.x, h.y + 1), _dug(h.x + 1, h.y + 1))) < 0.05:
			continue
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var k := h + q
			var x := KOK0 + k.x * HUC
			var z := KOK0 + k.y * HUC
			var y := _dug(k.x, k.y)
			var nn := Vector3(-(_dug(k.x + 1, k.y) - _dug(k.x - 1, k.y)) / (2 * HUC), 1.0, -(_dug(k.x, k.y + 1) - _dug(k.x, k.y - 1)) / (2 * HUC)).normalized()
			if not ren.has(k):
				ren[k] = _dunya.call("_renk", x, z, y, 1.0 - nn.y) if _dunya != null else Color("86735a")
			st.set_normal(nn)
			st.set_color(ren[k])
			st.add_vertex(Vector3(x, y + 0.02, z))
	# setlerin toprak yüzü
	for i in V.EV.size():
		var e: Array = V.EV[i]
		var g: Array = V.GOVDE[e[0]]
		_duz(st, _yer(e[1], e[2], e[3]), kot[i] - 0.045, float(g[0]) - 0.33, float(g[1]) + 0.33, float(g[2]) - 0.28, float(g[3]) + 1.36)
	_duz(st, _yer(V.MESCIT[0], V.MESCIT[1], V.MESCIT[2]), _mescit_kot() - 0.045, -10.2, 11.2, -9.1, 11.6)
	st.set_material(_zmal)
	_koy(kok, "Zemin", st.commit(), 0.0, 420.0, false)
	sayim["zemin_hucre"] = huc.size()


static func _duz(st: SurfaceTool, xf: Transform3D, L: float, x0: float, x1: float, z0: float, z1: float) -> void:
	for q: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		var p := xf * Vector3(q.x, 0, q.y)
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.40, 0.33, 0.25, 0.12))
		st.add_vertex(Vector3(p.x, L, p.z))


# ------------------------------------------------------------------ gece

const CAM := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform float guc = 0.0;
void fragment() {
	vec2 u = (UV - 0.5) * 2.0;
	float hale = pow(clamp(1.0 - length(u), 0.0, 1.0), 2.2) * 0.42;
	vec2 c = u / COLOR.rg;
	float ic = step(abs(c.x), 1.0) * step(abs(c.y), 1.0);
	vec2 k = abs(fract((c * 0.5 + 0.5) * vec2(2.0, 3.0)) - 0.5);
	float kafes = smoothstep(0.47, 0.42, max(k.x, k.y));
	float isi = 1.0 - 0.55 * clamp(length(c * vec2(0.8, 0.7) - vec2(0.0, 0.25)), 0.0, 1.0);
	ALBEDO = (vec3(0.62, 0.30, 0.10) * hale + vec3(1.0, 0.58, 0.22) * ic * kafes * isi * 0.95) * guc * COLOR.b;
}
"""
static var _cam: Shader
static func _isiklar(kok: Node3D, kot: PackedFloat32Array) -> void:
	if _cam == null:
		_cam = Shader.new()
		_cam.code = CAM
	var m := ShaderMaterial.new()
	m.shader = _cam
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for q: Array in V.ISIK:
		var e: Array = V.EV[q[0]]
		var xf := _yer(e[1], e[2], e[3], kot[q[0]])
		var c := xf * Vector3(q[1], q[2], float(q[3]) + 0.06)
		var w := 1.5
		var h := 1.8
		for i: int in [0, 1, 2, 0, 2, 3]:
			var u: Vector2 = [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)][i]
			st.set_uv(u * Vector2(0.5, -0.5) + Vector2(0.5, 0.5))
			st.set_color(Color(float(q[4]) * 0.5 / w, float(q[5]) * 0.5 / h, 0.65 + 0.35 * fmod(n * 0.618, 1.0)))
			st.add_vertex(c + xf.basis.x * u.x * w + Vector3.UP * u.y * h)
		n += 1
	st.set_material(m)
	var mi := _koy(kok, "Pencere_isik", st.commit(), 0.0, 900.0, false)
	mi.visible = false
	var L: Array[OmniLight3D] = []
	for q: Array in V.FENER:
		var y: float = q[1]
		if q[6] == 1:
			y += yuz(q[0], q[2])
		elif q[6] == 2:
			y += _mescit_kot()
		var o := OmniLight3D.new()
		o.light_color = Color("ff9a48")
		o.light_energy = q[5]
		o.omni_range = q[4]
		o.omni_attenuation = 1.3
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 220.0
		o.distance_fade_length = 60.0
		o.position = Vector3(q[0], y, q[2])
		o.visible = false
		kok.add_child(o)
		L.append(o)
	var bag: WeakRef = weakref(mi)
	S3.mal_ekle(m, func(mal: ShaderMaterial, kip: String) -> void:
		var k: MeshInstance3D = bag.get_ref()
		if k == null:
			return
		mal.set_shader_parameter("guc", 1.0 if kip == "gece" else 0.8)
		k.visible = kip == "gece" or kip == "aksam"
		for o: Variant in L:
			if is_instance_valid(o):
				o.visible = kip == "gece")
