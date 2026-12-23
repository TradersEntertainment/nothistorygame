extends RefCounted
## S2 Blakhernai biçici: üç katlı saray (P15 cephe dilimleri, bugünkü sarayın çarpışma kutularına tam ölçü), çökük kanat, yanmış Meryem duvarları,
## Venedikli arbalet sehpası, sancak. v2 (ozel_blakhernai) ve eski dünya bölüm 30 (ozel_blakhernai_eski) aynı kurucuyu kullanır.
## Saray çerçevesi sehir_eser.palace'ınki: gövde x ±13, z −26…−16, boy 16; yan kuleler x ±15,4, z −20, 5,4 m, boy 20; avlu z −44…−26, x ±16; −z şehir yanı.
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Orgu := preload("res://scripts/world/ist/semt/s2_petrion.gd")
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const PARCA := ["saray_cephe25_a", "saray_cephe25_b", "saray_cephe25_c", "saray_cephe25_kapi", "saray_cephe_uc", "saray_govde25", "saray_govde_uc", "saray_avlu24", "saray_avlu24_uc",
	"saray_sutun30_a", "saray_sutun30_b", "saray_set", "saray_kandil", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_ust31", "kiyi_silme31",
	"kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_kapi_tek", "kiyi_gecit", "cati_cumba_konsol", "ev_44_sira", "ev31_sancak_kirmizi", "kiyi_karaka_sancak_venedik",
	"kiyi_karaka_flama_venedik", "carsi_revak_sutun_b", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c", "enkaz_on45_a", "enkaz_kucuk14_a", "enkaz_kucuk14_b", "esya_dokuntu_a", "esya_dokuntu_b",
	"esya_tas_a", "esya_tas_c", "esya_tas_d", "esya_tas_e", "su_kuyu_a", "yol_avlu25"]
const O := 1.3                                       # cephe ölçeği: 2,5 m'lik dilim 2,89 × 1,3
const GEN := 26.0 / 9.0
const KAT1 := 4.36 * O                               # zemin katın silmesi
const KAT2 := KAT1 + 3.74 * O
const USLUP := ["baa", "cab", "bac", "aab", "Kaa", "aab", "bac", "cab", "baa"]
const M_AD := {"a": "saray_cephe25_a", "b": "saray_cephe25_b", "c": "saray_cephe25_c", "K": "saray_cephe25_kapi", "u": "saray_cephe_uc"}

static var _goz := {}


# ---------------------------------------------------------------- saray gözü

## Üç katlı göz: zemin (kemerli kör pencere ya da kapı), orta (mermer korkuluklu yüksek pencere), üst (bezeme kuşağı, çift pencere, saçak). Orta x 0, cephe z 0
static func goz(us: String, kad := 0) -> ArrayMesh:
	var an := "%s|%d" % [us, kad]
	if _goz.has(an):
		return _goz[an]
	var o := Orgu.Or.new()
	var X := [-1.0, 1.0, 0.0] if us == "uuu" else [-0.3, 2.9, 1.25]      # dişler komşu gözün içine geçer
	var sx := O if us == "uuu" else GEN / 2.5
	for q: Array in [[us[0], -0.1, 4.36, 0.0], [us[1], 0.62, 4.36, KAT1 - 0.62 * O], [us[2], 4.36, 8.7, KAT2 - 4.36 * O]]:
		o.al(Orgu.kaynak(M_AD[q[0]], kad), Vector3(X[0], q[1], -2.0), Vector3(X[1], q[2], 1.0), Orgu.olc(Vector3(sx, O, O), Vector3(X[2], 0, 0), Vector3(0, q[3], 0)))
	_goz[an] = o.ag()
	return _goz[an]


## Çatı gözü: iki yana akan kiremit (yerel z 0 ön saçak, −8,34 arka saçak)
static func cati(kad := 0, kalkan := false) -> ArrayMesh:
	var an := "cati|%d|%s" % [kad, kalkan]
	if _goz.has(an):
		return _goz[an]
	var o := Orgu.Or.new()
	var y0 := KAT2 - 4.36 * O
	if kalkan:
		o.al(Orgu.kaynak("saray_govde_uc", kad), Vector3(-1, 7.6, -9), Vector3(1, 10, 0), Orgu.olc(Vector3(1.6, O, 7.7 / 6.74), Vector3(0, 0, -0.93), Vector3(0, y0, 0.0)))
	else:
		o.al(Orgu.kaynak("saray_govde25", kad), Vector3(-0.1, 7.6, -9), Vector3(2.6, 10, 0), Orgu.olc(Vector3(GEN / 2.5, O, 7.7 / 7.07), Vector3(1.25, 0, -0.9), Vector3(0, y0, 0.0)))
	_goz[an] = o.ag()
	return _goz[an]


## İki kademeli düğüm
static func dugum(ebeveyn: Node3D, m0: Mesh, m1: Mesh, xf: Transform3D, ad: String, esik := 38.0) -> void:
	for k in 2:
		var m := [m0, m1][k] as Mesh
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d" % [ad, k]
		mi.mesh = m
		mi.transform = xf
		mi.set_meta("no_walk", true)
		if m1 != null:
			mi.visibility_range_begin = 0.0 if k == 0 else esik
			mi.visibility_range_end = esik if k == 0 else 0.0
		ebeveyn.add_child(mi)


## Aynı ağın dizisi: kademe başına bir MultiMesh; düğüm yapının ortasında durur (kademe uzaklığı oradan ölçülür)
static func _cok(ebeveyn: Node3D, ag: Array, X: Array, orta: Vector3, ad: String, esik := 40.0) -> void:
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ag[k]
		mm.instance_count = X.size()
		for i in X.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, -orta) * (X[i] as Transform3D))
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d" % [ad, k]
		mi.multimesh = mm
		mi.position = orta
		mi.set_meta("no_walk", true)
		mi.visibility_range_begin = 0.0 if k == 0 else esik
		mi.visibility_range_end = esik if k == 0 else 0.0
		ebeveyn.add_child(mi)


static func _d(don: float, x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y, z))


## Saray. L: Diz uzayında saray çerçevesi (v2'de dünya, eski dünyada bölge yereli) · N: düğüm uzayında aynı çerçeve. s dizimi N ile çarpılıp verilir
static func saray(ebeveyn: Node3D, d: RefCounted, s: RefCounted, L: Transform3D, N: Transform3D) -> void:
	var G := {}                                          # göz biçimi → dönüşümler (aynı göz tek MultiMesh)
	# uzun yüzler: sur yanı (z −16) ve avlu yanı (z −26)
	for yuz: Array in [[0.0, -16.0], [180.0, -26.0]]:
		for i in 9:
			var x := (-13.0 + (i + 0.5) * GEN) * (1.0 if yuz[0] == 0.0 else -1.0)
			G.get_or_add(USLUP[i], []).append(N * _d(yuz[0], x, 0, yuz[1]))
		for x: float in [-13.0, 13.0]:
			G.get_or_add("uuu", []).append(N * _d(yuz[0], x, 0, yuz[1]))
	for x: float in [-1.0, 1.0]:
		for i in 3:
			var c := _d(90.0 * x, 13.0 * x, 0, -26.0 + (i + 0.5) * 10.0 / 3.0)
			G.get_or_add(["bab", "cac", "bab"][i], []).append(N * c * Transform3D(Basis.from_scale(Vector3(10.0 / 3.0 / GEN, 1, 1)), Vector3.ZERO))
		dugum(ebeveyn, cati(0, true), null, N * _d(0.0, 12.9 * x, 0, -17.15), "SarayKalkan")
	var orta := N * Vector3(0, 8.0, -21.0)
	for us: String in G:
		_cok(ebeveyn, [goz(us, 0), goz(us, 1)], G[us], orta, "SarayGoz_" + us)
	_cok(ebeveyn, [cati(0), cati(1)], range(9).map(func(i: int) -> Transform3D: return N * _d(0.0, -13.0 + (i + 0.5) * GEN, 0, -17.15)), orta, "SarayCati")
	# yan kuleler
	for x: float in [-1.0, 1.0]:
		s.kule(N * _d(0.0, 15.4 * x, 0, -20.0), 5.4, 5.4, 20.0, {"silme": 13.6})
		var u := Orgu.Or.new()
		Orgu.cubuk(u, Vector3(0, 20.0, 0), Vector3(0, 27.4, 0), 0.13, 18)
		dugum(ebeveyn, u.ag(), null, N * _d(0.0, 15.4 * x, 0, -20.0), "Direk")
		_koy(d, L, "kiyi_karaka_flama_venedik" if x > 0.0 else "ev31_sancak_kirmizi", 15.4 * x, 27.2 if x > 0.0 else 26.9, -20.0, 200.0, {"olcek": 0.8 if x > 0.0 else 1.5})
	# avlu yanının balkonu (eski katı döşeme: x ±4,5, y 10,2–10,5)
	var bc := N * _d(180.0, 0, 0, -27.8)
	s.ust(bc, 9.0, 10.53, 1.8)
	s.silme(bc, 9.0, 10.3)
	for x: float in [-1.0, 1.0]:
		s.silme(N * _d(90.0 * x, 4.5 * x, 0, -26.9), 1.8, 10.3)
	for i in 4:
		_koy(d, L, "cati_cumba_konsol", -3.6 + i * 2.4, 7.55, -26.0, 180.0, {"olcek": Vector3(1.0, 1.0, 1.6)})
	var k := Orgu.Or.new()
	for i in 13:
		Orgu.cubuk(k, Vector3(-4.4 + i * 0.733, 10.5, 0), Vector3(-4.4 + i * 0.733, 11.45, 0), 0.06, 18)
	Orgu.cubuk(k, Vector3(-4.45, 11.5, 0), Vector3(4.45, 11.5, 0), 0.1, 18)
	for x: float in [-4.42, 4.42]:
		Orgu.cubuk(k, Vector3(x, 11.5, 0), Vector3(x, 11.5, 1.7), 0.1, 18)
		for i in 2:
			Orgu.cubuk(k, Vector3(x, 10.5, 0.6 + i * 0.6), Vector3(x, 11.45, 0.6 + i * 0.6), 0.06, 18)
	dugum(ebeveyn, k.ag(), null, N * _d(0.0, 0, 0, -27.72), "BalkonKorkuluk")
	_koy(d, L, "saray_set", 0.0, 0.0, -26.95, 180.0, {"olcek": Vector3(1.9, 0.6, 1.0)})


static func _koy(d: RefCounted, L: Transform3D, parca: String, x: float, y: float, z: float, don: float, o := {}) -> void:
	var w := L * Vector3(x, y, z)
	d.koy(parca, w.x, w.z, rad_to_deg(L.basis.get_euler().y) + don, {"y": w.y, "golge": false}.merged(o, true))


# ---------------------------------------------------------------- kırık duvar

## Kırık duvar: iki yüzü taş örgü, kalınlığı `kal`, tepesi tepe(x) (m); D: x boyunca, ortası 0, dış yüz +z. goz: pencere sütunları (31'lik dilimin sırası),
## goz_kat: pencere katı. kapi: [x0, x1, y] boş bırakılan açıklık. is_f: is payı (yerel konum → 0–1)
static func kirik_duvar(o, D: Transform3D, en: float, kal: float, tepe: Callable, t := {}) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(t.get("tohum", 7))
	var n := maxi(1, roundi(en / 3.1))
	var w := en / n
	var nr := 4
	var goz_: Array = t.get("goz", [])
	var bas: int = o.V.size()
	var kad := int(t.get("kad", 0))
	for yuz in 2:
		if yuz == 1:
			kad = maxi(kad, int(t.get("ic_kad", 0)))              # duvarın iç yüzü daha sade
		var F := D * (Transform3D(Basis.IDENTITY, Vector3(0, 0, kal * 0.5)) if yuz == 0 else Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -kal * 0.5)))
		var tp := tepe if yuz == 0 else func(x: float) -> float: return tepe.call(-x)
		for i in n:
			var g := i if yuz == 0 else n - 1 - i
			for j in nr:
				var pen: bool = goz_.has(g) and j == int(t.get("goz_kat", 1))
				var ad: String = "kiyi_yuz31_m" if pen else ("kiyi_dip31_" + "ab"[r.randi() % 2] if j == 0 else "kiyi_yuz31_" + "abc"[r.randi() % 3])
				var M := Orgu.olc(Vector3(w / 3.1, 1.0, 1.0), Vector3.ZERO, Vector3(-en * 0.5 + (i + 0.5) * w, j * 3.0, 0))
				var par := {"dis": 0.2}
				if pen:                                        # yanmış kepenk ve arka karanlık düşer: göz boş
					par["at"] = func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool: return kat in [14, 16, 21, 22] or (kat == 15 and hi.z < 0.0)
				var x0 := -1.55
				var x1 := 1.55
				if t.has("kapi"):
					var kp: Array = t["kapi"] if yuz == 0 else [-float(t["kapi"][1]), -float(t["kapi"][0]), t["kapi"][2]]
					var a := (float(kp[0]) - M.origin.x) / (w / 3.1)
					var b := (float(kp[1]) - M.origin.x) / (w / 3.1)
					if a < 1.5 and b > -1.5 and j * 3.0 < float(kp[2]) - 0.2:
						if a > x0 + 0.1:
							o.yikik(Orgu.kaynak(ad, kad), Vector3(x0, 0, -1), Vector3(a, 3.0, 1), M, F, tp, 0.4, {})
						if b < x1 - 0.1:
							o.yikik(Orgu.kaynak(ad, kad), Vector3(b, 0, -1), Vector3(x1, 3.0, 1), M, F, tp, 0.4, {})
						if (j + 1) * 3.0 > float(kp[2]) + 0.2:
							o.yikik(Orgu.kaynak(ad, kad), Vector3(maxf(x0, a), float(kp[2]) - j * 3.0, -1), Vector3(minf(x1, b), 3.0, 1), M, F, tp, 0.4, {})
						continue
				o.yikik(Orgu.kaynak(ad, kad), Vector3(x0, 0, -1), Vector3(x1, 3.0, 1), M, F, tp, 0.4, par)
	# tepenin kırık sırtı: basamak basamak moloz taş
	var kp2: Array = t.get("kapi", [])
	var m := maxi(1, roundi(en / 0.4))
	var us := Orgu.kaynak("kiyi_dip31_a", kad)
	for i in m:
		var x := -en * 0.5 + (i + 0.5) * en / m
		var y := float(tepe.call(x))
		if y < 0.15 or (not kp2.is_empty() and x > float(kp2[0]) and x < float(kp2[1]) and y < float(kp2[2])):
			continue
		var u0 := r.randf_range(-1.5, 1.0)
		var c := D * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(x, y - 0.03, 0))
		o.al(us, Vector3(u0, 0.7, -0.2), Vector3(u0 + en / m + 0.02, 0.7 + kal, 0.2), c * Orgu.olc(Vector3.ONE, Vector3(u0 + en / m * 0.5, 0.7 + kal * 0.5, 0), Vector3.ZERO))
	# uçlar
	for yan: float in [-1.0, 1.0]:
		var h := float(tepe.call(yan * en * 0.5))
		if h < 0.3 or t.get("uc", 3) & (1 if yan < 0.0 else 2) == 0:
			continue
		var j := 0
		while j * 3.0 < h:
			o.al(us, Vector3(-kal * 0.5, 0, -0.2), Vector3(kal * 0.5, minf(3.0, h - j * 3.0), 0.2), D * _d(90.0 * yan, yan * en * 0.5, j * 3.0, 0))
			j += 1
	if t.has("is_f"):
		var geri := D.affine_inverse()
		var f: Callable = t["is_f"]
		o.boya_yer(bas, func(p: Vector3) -> float: return f.call(geri * p), Callable(), float(t.get("is_alt", -INF)))


## Pürüzlü tepe çizgisi: [x, y] noktaları arasında; 0,4 m'lik basamak ve ±pay
static func tepe(P: Array, pay := 0.35, tohum := 3) -> Callable:
	return func(x: float) -> float:
		var y := float(P[P.size() - 1][1])
		if x <= float(P[0][0]):
			y = float(P[0][1])
		else:
			for i in P.size() - 1:
				if x >= float(P[i][0]) and x < float(P[i + 1][0]):
					y = lerpf(P[i][1], P[i + 1][1], (x - float(P[i][0])) / (float(P[i + 1][0]) - float(P[i][0])))
					break
		var h := hash(Vector2i(floori(x / 0.45), tohum))
		return y + pay * (float(h % 1000) / 500.0 - 1.0)


## Sarayın çökük doğu kanadı: avlunun x +16 duvarı boyunca cephe gözlerinin kırık kalıntısı; arkası taş örgü, dibi moloz
static func cokuk_kanat(ebeveyn: Node3D, d: RefCounted, L: Transform3D, N: Transform3D) -> void:
	var P := [[-9.0, 10.8], [-7.2, 9.6], [-6.2, 6.4], [-3.0, 5.4], [-1.5, 3.2], [1.0, 2.4], [2.6, 4.6], [4.4, 4.9], [5.6, 2.2], [9.0, 1.2]]
	var tp := tepe(P, 0.4, 11)
	var ag := []
	for kad in 2:
		var o := Orgu.Or.new()
		# yerel x = −(z + 35): palas ucu −9. İç yüz (avluya, −x) cephe dilimleri; dış yüz (+x) kaba taş
		var ic := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(15.62, 0, -35.0))
		for i in 6:
			var us: String = ["b", "a", "c", "b", "a", "b"][i]
			for q: Array in [[us, -0.1, 4.36, 0.0], ["a", 0.62, 4.36, KAT1 - 0.62 * O]]:
				var ad: String = M_AD[q[0]]
				o.yikik(Orgu.kaynak(ad, kad), Vector3(0, q[1], -2.0), Vector3(2.5, q[2], 1.0), Orgu.olc(Vector3(1.2, O, 0.6), Vector3(1.25, 0, 0), Vector3(-7.5 + i * 3.0, q[3], 0)), ic, func(x: float) -> float: return tp.call(-x),
					0.45, {"dis": 0.3, "at": func(_l: Vector3, _h: Vector3, kat: int, _p: int) -> bool: return kat in [14, 21, 22]})
		kirik_duvar(o, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(16.05, 0, -35.0)), 18.0, 0.7, func(x: float) -> float: return tp.call(x) - 0.25, {"tohum": 5, "kad": kad})
		ag.append(o.ag())
	dugum(ebeveyn, ag[0], ag[1], N, "CokukKanat", 45.0)
	var h := Orgu.Or.new()                             # yanık, düşmüş hatıllar
	for q: Array in [[Vector3(15.2, 4.6, -31.4), Vector3(11.4, 0.1, -32.6)], [Vector3(15.0, 5.4, -29.6), Vector3(12.2, 0.15, -30.6)], [Vector3(14.6, 0.9, -34.4), Vector3(10.6, 0.12, -36.8)], [Vector3(13.2, 0.35, -40.2), Vector3(9.8, 0.1, -38.8)]]:
		Orgu.cubuk(h, q[0], q[1], 0.24, 43)
	dugum(ebeveyn, h.ag(), null, N, "Hatil")
	var r := RandomNumberGenerator.new()
	r.seed = 31
	for i in 15:
		var t := r.randf()
		var x := 14.9 - 4.6 * t * t * (0.5 + 0.5 * r.randf())
		var z := -28.2 - r.randf() * 14.6
		var ad: String = (["enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c", "enkaz_on45_a"] if t < 0.6 else ["enkaz_kucuk14_a", "enkaz_kucuk14_b", "esya_dokuntu_a", "esya_tas_c", "esya_tas_e"])[r.randi() % (4 if t < 0.6 else 5)]
		_koy(d, L, ad, x, 0.02 + (0.35 if t < 0.3 else 0.0), z, r.randf() * 360.0, {"olcek": 1.0 + 0.5 * r.randf() * (1.0 - t)})
	_koy(d, L, "carsi_revak_sutun_b", 11.6, 0.0, -34.6, 40.0, {"olcek": 1.25})
	_koy(d, L, "carsi_revak_sutun_b", 9.8, 0.0, -41.2, 200.0, {"olcek": 1.15})


## Batı kolu: avlu duvarına yaslı sütunlu revak (7 göz)
static func revak(d: RefCounted, L: Transform3D) -> void:
	var g := 16.8 / 7.0
	for i in 7:
		_koy(d, L, "saray_avlu24", -15.55, 0.0, -26.7 - i * g, 90.0)
	for i in 8:
		var z := -26.7 - i * g
		_koy(d, L, "saray_sutun30_a" if i % 2 == 0 else "saray_sutun30_b", -15.55 + 3.02, 0.0, z, 90.0)
	for z: float in [-26.7, -26.7 - 16.8]:
		_koy(d, L, "saray_avlu24_uc", -15.55, 0.0, z, 90.0)


## İki yüzlü tek kemer: c ortası dip, +z ön; en × boy × kalınlık; dişli
static func kemer(s: RefCounted, c: Transform3D, en: float, boy: float, kal := 1.5) -> void:
	for yon: float in [0.0, 180.0]:
		var f: Transform3D = Sur.yer(c, 0, 0, 0, yon) * Transform3D(Basis.IDENTITY, Vector3(0, 0, kal * 0.5))
		s.koy("kiyi_kapi_tek", Sur.olcekli(f, Vector3(en / 5.3, boy / 6.0, 1)), 0.5)
		s.dis(f, en, boy, 1.0 if yon > 0.0 else 0.6)
	s.koy("kiyi_gecit", Sur.olcekli(Sur.yer(c, 0, 0, kal * 0.5), Vector3(en / 5.3, boy / 6.0, kal / 7.0)), 0.5)
	s.ust(Sur.yer(c, 0, 0, kal * 0.5), en, boy, kal)
	for x: float in [-1.0, 1.0]:
		s.yuz(Sur.yer(c, x * en * 0.5, 0, 0, 90.0 * x), kal, boy)


static func _w(L: Transform3D, x: float, z: float) -> Vector2:
	var q := L * Vector3(x, 0, z)
	return Vector2(q.x, q.z)


static func _don(L: Transform3D, don: float) -> float:
	return rad_to_deg(L.basis.get_euler().y) + don


## Avlu (şehir yanı): döşeme, 4 m'lik çevre duvarı, kemerli kapı, kuyu, bakımsız bahçe. y0: duvarın taban kotu
static func avlu(_ebeveyn: Node3D, d: RefCounted, s: RefCounted, L: Transform3D, N: Transform3D, y0: float) -> void:
	var m := _w(L, 0, -34.9)
	d.meydan(m.x, m.y, 31.0, 17.6, _don(L, 0.0), {"seyrek": 0.07})
	# avlu duvarı: bugünkü 4 m'lik katının üstüne
	for h: Array in [[Vector2(-16.0, -26.0), Vector2(-16.0, -44.0), Vector2(-3.05, -44.0)], [Vector2(3.05, -44.0), Vector2(16.0, -44.0)]]:
		d.tas_duvar(h.map(func(q: Vector2) -> Vector2: return _w(L, q.x, q.y)), 4.0, 0.8, {"carp": "yok", "y": y0})
	kemer(s, N * _d(180.0, 0, -0.2, -44.0), 6.2, 5.6)
	_koy(d, L, "su_kuyu_a", -6.0, 0.0, -35.0, 20.0)
	for q: Array in [[9.0, -31.0], [-9.4, -40.4], [9.6, -42.0]]:
		var w := _w(L, q[0], q[1])
		d.bitki("servi", w.x, w.y, {"olcek": 0.8})
	for q: Array in [[12.6, -39.0, 3.0, 12], [11.0, -29.5, 2.4, 8], [-11.0, -42.0, 2.0, 7], [2.0, -41.6, 3.0, 6]]:
		var w := _w(L, q[0], q[1])
		d.serp(["ot_a_a", "ot_kuru_a", "ot_c_a", "papatya_a", "ot_d_a"], w.x, w.y, q[2], q[3], 0.5)
	var i := _w(L, 12.7, -36.2)
	d.bitki("incir_a", i.x, i.y, {"olcek": 0.9})


# ---------------------------------------------------------------- yanmış Meryem kilisesi

## Dört isli duvar (çatısız): eski modelin çarpışma öbekleriyle aynı boylar. Yerel: +z batı (nartex), −z apsis; x ±5, z ±6,9
static func meryem(ebeveyn: Node3D, N: Transform3D) -> void:
	dugum(ebeveyn, _meryem(0), _meryem(1), N, "MeryemDuvar", 45.0)
	# içeride düşmüş hatıllar
	var h := Orgu.Or.new()
	for q: Array in [[Vector3(-4.0, 6.6, 1.2), Vector3(0.6, 0.6, 2.6)], [Vector3(-3.8, 5.2, -2.4), Vector3(1.4, 0.4, -1.2)], [Vector3(-2.4, 0.5, 4.6), Vector3(2.6, 1.6, 5.8)], [Vector3(-0.8, 2.3, 6.9), Vector3(1.5, 0.05, 7.9)]]:
		Orgu.cubuk(h, q[0], q[1], 0.26, 34)
	dugum(ebeveyn, h.ag(), null, N, "MeryemHatil")


static func _meryem(kad: int) -> ArrayMesh:
	var isli := func(p: Vector3) -> float:            # pencere ve kapının üstünden göğe uzanan is, tepede kömür karası
		var pen := absf(fposmod(p.x + 1.55, 3.1) - 1.55)
		var dil := smoothstep(4.6, 6.2, p.y) * smoothstep(1.7, 0.3, pen + 0.25 * sin(p.y * 2.3 + p.x))
		var ust_ := smoothstep(5.6, 8.6, p.y + 0.7 * sin(p.x * 1.7) + 0.4 * sin(p.x * 4.1 + p.z))
		return clampf(maxf(dil * 0.95, ust_ * 0.85), 0.0, 1.0)
	var o := Orgu.Or.new()
	# kuzey yan (x −5): uzun, en yüksek; güney yan (x +5) alçak
	kirik_duvar(o, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-4.6, 0, 0)), 13.8, 0.85, tepe([[-7, 7.4], [-4.4, 8.2], [-3.2, 6.6], [-1.2, 7.7], [0.6, 9.3], [3.4, 9.7], [5.0, 8.4], [7, 9.5]], 0.3, 4), {"goz": [1, 3], "goz_kat": 1, "is_f": isli, "kad": kad, "ic_kad": 1, "is_alt": 2.4, "tohum": 21})
	kirik_duvar(o, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.6, 0, 0)), 13.8, 0.85, tepe([[-7, 3.6], [-4.0, 3.9], [-2.4, 2.6], [-0.6, 3.6], [1.2, 4.9], [3.0, 5.2], [4.2, 4.2], [7, 5.0]], 0.3, 5), {"is_f": func(p: Vector3) -> float: return isli.call(p + Vector3(0, 2.6, 0)), "kad": kad, "ic_kad": 1, "is_alt": 2.4, "tohum": 22})
	# batı yüzü: kemerli ana kapı, iki yanında göz; doğu yüzü
	kirik_duvar(o, Transform3D(Basis.IDENTITY, Vector3(0, 0, 6.5)), 9.9, 0.85, tepe([[-5, 8.0], [-3.0, 7.6], [-1.6, 6.6], [0.0, 5.7], [1.5, 4.6], [2.4, 4.0], [5, 3.7]], 0.3, 6), {"goz": [0], "goz_kat": 1, "kapi": [-1.12, 1.12, 3.5], "is_f": isli, "kad": kad, "ic_kad": 1, "is_alt": 2.4, "tohum": 23, "uc": 0})
	kirik_duvar(o, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -6.5)), 9.9, 0.85, tepe([[-5, 5.0], [-2.6, 4.8], [-1.4, 6.8], [0.0, 8.4], [2.2, 9.2], [5, 9.6]], 0.3, 7), {"goz": [1], "goz_kat": 1, "is_f": isli, "kad": kad, "ic_kad": 1, "is_alt": 2.4, "tohum": 24, "uc": 0})
	# ana kapının mermer söveli kemeri: P16 kapısının kemer dilimi
	var k := Orgu.kaynak("kiyi_kapi_tek", kad)
	for yon: float in [0.0, PI]:
		o.al(k, Vector3(-2.1, 0, -0.7), Vector3(2.1, 4.75, 0.4), Transform3D(Basis(Vector3.UP, yon), Vector3(0, 0, 6.5)) * Orgu.olc(Vector3(0.68, 0.82, 0.8), Vector3.ZERO, Vector3(0, 0, 0.44)))
	return o.ag()


## Ayazma: kilisenin güney duvarının dibinde kaynak hücresi; yanında kurna, ikon nişi, ahşap sundurmada üç kandil
## L: Diz uzayında kilise çerçevesi, N: düğüm uzayında; dy: zemin payı; hucre: P17 kaynak hücresi
static func ayazma(ebeveyn: Node3D, d: RefCounted, L: Transform3D, N: Transform3D, dy: float, hucre := true) -> void:
	var a := _w(L, 7.4, -3.4)
	if hucre:
		d.koy("meryem_ayazma", a.x, a.y, rad_to_deg(L.basis.get_euler().y) - 90.0, {"otur": "orta"})
	var kx := 5.13
	var g := _w(L, 6.0, 2.6)
	var y: float = d.ust(g.x, g.y) - L.origin.y + dy
	_koy(d, L, "su_ayazma_kurna", kx, y, 2.6, 90.0, {"olcek": 1.15})
	_koy(d, L, "dini_ikon_nisi", kx, y + 1.7, 0.9, 90.0)
	_koy(d, L, "dini_ikon_nisi", kx, y + 1.7, 4.3, 90.0)
	var o := Orgu.Or.new()
	for z: float in [0.2, 5.0]:
		Orgu.cubuk(o, Vector3(7.5, y - 0.2, z), Vector3(7.5, y + 2.85, z), 0.16, 18)
		Orgu.cubuk(o, Vector3(5.0, y + 3.25, z), Vector3(7.8, y + 2.8, z), 0.13, 18)
	for x: float in [7.5, 6.3]:
		Orgu.cubuk(o, Vector3(x, y + 2.9 + (7.5 - x) * 0.16, -0.2), Vector3(x, y + 2.9 + (7.5 - x) * 0.16, 5.4), 0.13, 18)
	for i in 12:                                         # sundurma tahtası
		Orgu.cubuk(o, Vector3(4.95, y + 3.38, -0.2 + i * 0.5), Vector3(7.95, y + 2.88, -0.2 + i * 0.5), 0.09, 19)
	dugum(ebeveyn, o.ag(), null, N, "Sundurma")
	for i in 3:
		_koy(d, L, "saray_kandil", 6.3, y + 3.0, 1.0 + i * 1.6, 0.0, {"olcek": 0.62})
	var m := _w(L, 7.2, 2.6)
	d.meydan(m.x, m.y, 5.0, 5.0, _don(L, 90.0), {})
	_koy(d, L, "esya_kup_a", 5.8, y, 5.6, 20.0)


# ---------------------------------------------------------------- Venedikli arbaletçinin eşyası

## Arbalet sehpası: iki çatal ayak, üst sırık; dört arbalet dik yaslı (kundak, yay, kiriş, üzengi). Boy 2,1 m
static func sehpa() -> ArrayMesh:
	if _goz.has("sehpa"):
		return _goz["sehpa"]
	var o := Orgu.Or.new()
	for x: float in [-1.0, 1.0]:
		Orgu.cubuk(o, Vector3(x, 0, 0.42), Vector3(x, 1.32, -0.04), 0.075, 19)
		Orgu.cubuk(o, Vector3(x, 0, -0.42), Vector3(x, 1.32, 0.04), 0.075, 19)
		Orgu.cubuk(o, Vector3(x, 0.45, 0.3), Vector3(x, 0.45, -0.3), 0.05, 19)
	Orgu.cubuk(o, Vector3(-1.16, 1.2, 0), Vector3(1.16, 1.2, 0), 0.08, 18)
	Orgu.cubuk(o, Vector3(-1.05, 0.45, 0.24), Vector3(1.05, 0.45, 0.24), 0.05, 19)
	for i in 4:
		var x := -0.75 + i * 0.5
		var a := Vector3(x + 0.03, 0.02, 0.46)            # dipçik yerde, kundak sırığa yaslı
		var b := Vector3(x, 1.38, 0.05)
		Orgu.cubuk(o, a, b, 0.055, 21)
		var y := (b - a).normalized()
		var c := b - y * 0.06
		for yan: float in [-1.0, 1.0]:
			var p1 := c + Vector3(yan * 0.17, 0, 0) - y * 0.015
			var p2 := c + Vector3(yan * 0.32, 0, 0) - y * 0.09
			Orgu.cubuk(o, c, p1, 0.034, 34)
			Orgu.cubuk(o, p1, p2, 0.028, 34)
			Orgu.cubuk(o, p2, a + (b - a) * 0.72, 0.008, 9)
		Orgu.cubuk(o, c, c + y * 0.13, 0.05, 34)
	_goz["sehpa"] = o.ag()
	return _goz["sehpa"]


## Ok demeti fıçısı yerine çatılmış kargı ve pavez direği: sancak direği (boy m) ve bayrağı
static func sancak(ebeveyn: Node3D, d: RefCounted, L: Transform3D, N: Transform3D, x: float, y: float, z: float, don: float, parca := "kiyi_karaka_sancak_venedik", boy := 5.4) -> void:
	var o := Orgu.Or.new()
	Orgu.cubuk(o, Vector3(0, -0.3, 0), Vector3(0, boy, 0), 0.085, 18)
	dugum(ebeveyn, o.ag(), null, N * _d(0.0, x, y, z), "Sancak")
	_koy(d, L, parca, x, y + boy - 0.12, z, don)
