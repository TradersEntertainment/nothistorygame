extends RefCounted
## Blakhernai (v2): sura yaslı bakımsız büyük saray (bir kanadı çökük), şehir yanında taş korkuluklu teras ve yabanî bahçe, Venedikli arbaletçinin sehpaları ve
## sancakları; 1434'te yanan Meryem kilisesinin isli dört duvarı, yanında ayazma ve kandiller; iki sıra mazgallı Anemas zindanı ve sütun gövdeli İsaakios kulesi.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Orgu := preload("res://scripts/world/ist/semt/s2_petrion.gd")
const B := preload("res://scripts/world/ist/semt/s2_blakhernai.gd")
const SEMT := "Blakhernai"
const GIZLE := ["blakherna", "blakhernai_kilise", "anemas"]
const PARCA := ["saray_cephe25_a", "saray_cephe25_b", "saray_cephe25_c", "saray_cephe25_kapi", "saray_cephe_uc", "saray_govde25", "saray_govde_uc", "saray_avlu24", "saray_avlu24_uc",
	"saray_sutun30_a", "saray_sutun30_b", "saray_set", "saray_kandil", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_ust31", "kiyi_silme31",
	"kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_kapi_tek", "kiyi_gecit", "cati_cumba_konsol", "ev_44_sira", "ev31_sancak_kirmizi", "kiyi_karaka_sancak_venedik",
	"kiyi_karaka_flama_venedik", "carsi_revak_sutun_b", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c", "enkaz_on45_a", "enkaz_kucuk14_a", "enkaz_kucuk14_b", "esya_dokuntu_a", "esya_dokuntu_b",
	"esya_tas_a", "esya_tas_c", "esya_tas_d", "esya_tas_e", "su_kuyu_a", "yol_avlu25",
	"anemas", "meryem_ayazma", "su_ayazma_kurna", "dini_ikon_nisi", "kiyi_angelos_kule", "kiyi_komnen34_a", "kiyi_komnen34_b", "kiyi_komnen34_dip", "kiyi_deniz_korkuluk50",
	"servi_a", "servi_b", "nar_a", "incir_a", "defne_cali_a", "defne_cali_b", "cali_a", "ot_a_a", "ot_b_a", "ot_c_a", "ot_d_a", "ot_kuru_a", "papatya_a", "gelincik_a", "kapari_a", "sarmasik_a", "sarmasik_b", "sur_dibi_a", "sur_dibi_b",
	"esya_is_a", "esya_is_b", "esya_is_c", "esya_isdil_a", "esya_isdil_b", "esya_isdil_c", "esya_ok_a", "esya_ok_b", "esya_cuval_a", "esya_sepet_a", "esya_kup_a", "yol_ara25_a", "yol_ara25_b", "yol_ara25_c", "yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c"]
const SARAY := Vector3(-1151.235, 6.714, -1170.718)
const SARAY_YON := -2.2503
const KILISE := Vector2(-1104.194, -1120.558)
const ANEMAS := Vector3(-1099.09, 3.5, -1184.08)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 1434)
	var s := Sur.new(1435)
	var L := Transform3D(Basis(Vector3.UP, SARAY_YON), SARAY)
	B.saray(ebeveyn, d, s, L, L)
	B.cokuk_kanat(ebeveyn, d, L, L)
	B.revak(d, L)
	B.avlu(ebeveyn, d, s, L, L, SARAY.y)
	_teras(ebeveyn, d, L)
	_kilise(ebeveyn, d)
	_anemas(d, s)
	_surdibi(d, L)
	Kur.diz(ebeveyn, s.dizim)
	d.bitir(ebeveyn)


static func _w(L: Transform3D, x: float, z: float) -> Vector2:
	var q := L * Vector3(x, 0, z)
	return Vector2(q.x, q.z)


static func _don(L: Transform3D, don: float) -> float:
	return rad_to_deg(L.basis.get_euler().y) + don


## Teras: avlu kapısının önü; taş korkuluk, kırık döşeme, bakımsız bahçe, Venedikli nöbet yeri
static func _teras(ebeveyn: Node3D, d: Diz, L: Transform3D) -> void:
	var m := _w(L, 0, -49.0)
	d.meydan(m.x, m.y, 35.0, 8.4, _don(L, 0.0), {"seyrek": 0.24})
	for x: float in [-15.0, -10.0, -5.0, 5.0, 10.0, 15.0]:
		if x == 10.0:                                   # devrilmiş parça
			var f := _w(L, x - 0.4, -54.1)
			d.koy("kiyi_deniz_korkuluk50", f.x, f.y, _don(L, 168.0), {"y": d.h(f.x, f.y) + 0.28, "olcek": Vector3(0.8, 0.6, 1.0)})
			continue
		var q := _w(L, x, -53.4)
		d.koy("kiyi_deniz_korkuluk50", q.x, q.y, _don(L, 180.0), {"olcek": Vector3(0.96, 1.0, 1.0), "otur": "min"})
	for x: float in [-17.4, 17.4]:
		for z: float in [-50.9, -46.0]:
			var q := _w(L, x, z)
			d.koy("kiyi_deniz_korkuluk50", q.x, q.y, _don(L, 90.0 * signf(x)), {"olcek": Vector3(0.94, 1.0, 1.0), "otur": "min"})
	# sehpalar ve sancaklar
	for q: Array in [[-7.6, -46.4, 8.0], [-11.2, -47.0, -14.0], [6.9, -46.6, -6.0]]:
		var w := _w(L, q[0], q[1])
		B.dugum(ebeveyn, B.sehpa(), null, Transform3D(Basis(Vector3.UP, deg_to_rad(_don(L, 180.0 + q[2]))), Vector3(w.x, d.ust(w.x, w.y) + 0.02, w.y)), "Sehpa")
	for x: float in [-3.9, 3.9]:
		var w := _w(L, x, -45.6)
		B.sancak(ebeveyn, d, L, L, x, d.h(w.x, w.y) - SARAY.y, -45.6, 200.0, "kiyi_karaka_sancak_venedik", 7.6)
	var n := _w(L, -14.6, -52.2)
	B.sancak(ebeveyn, d, L, L, -14.6, d.h(n.x, n.y) - SARAY.y, -52.2, 160.0, "ev31_sancak_kirmizi", 5.0)
	for q: Array in [["esya_ok_a", -9.4, -48.4], ["esya_ok_b", -6.0, -48.0], ["esya_cuval_a", -13.0, -46.2], ["esya_sepet_a", 8.8, -46.0], ["esya_kup_a", -13.6, -45.6]]:
		var w := _w(L, q[1], q[2])
		d.koy(q[0], w.x, w.y, 37.0 * float(q[1]))
	# yabanî bahçe
	for q: Array in [["servi", -15.4, -48.6, 1.0], ["servi", 15.6, -49.2, 1.05], ["servi", 15.2, -45.6, 0.85], ["nar_a", 11.0, -50.6, 0.95], ["defne_cali_a", 12.8, -47.0, 1.0], ["defne_cali_b", -16.2, -45.4, 1.0], ["defne_cali_a", 7.8, -51.6, 0.9],
			["servi", -20.6, -50.0, 1.0], ["servi", -21.4, -44.0, 0.9], ["servi", 20.8, -47.0, 1.0], ["nar_a", -21.0, -39.6, 1.0]]:
		var w := _w(L, q[1], q[2])
		d.bitki(q[0], w.x, w.y, {"olcek": q[3]})
	for q: Array in [[11.6, -49.4, 4.2, 22], [-13.0, -50.6, 3.6, 14], [0.0, -56.0, 5.0, 14], [14.0, -57.0, 5.0, 18], [-14.0, -57.0, 5.0, 18], [-20.0, -42.0, 4.0, 14], [20.0, -40.0, 4.0, 14]]:
		var w := _w(L, q[0], q[1])
		d.serp(["ot_a_a", "ot_b_a", "ot_c_a", "ot_kuru_a", "ot_d_a", "papatya_a", "gelincik_a"], w.x, w.y, q[2], q[3], 0.6)
	# kapıdan sokağa inen taş yol (sokak verisinde yok: sarayın kendi yolu); iki yanında eski servi dizisi, araları kapanmış çalı
	var yol := [Vector2(-1104.4, -1139.0), Vector2(-1098.5, -1137.6), Vector2(-1091.0, -1138.6), Vector2(-1085.0, -1139.4)]
	for i in yol.size():
		var a: Vector2 = yol[i]
		for yan: float in [-1.0, 1.0]:
			if (i == 2 and yan < 0.0) or (i == 3 and yan > 0.0):       # kesilmiş ya da kurumuş
				d.koy("esya_tas_d", a.x + 0.4, a.y + 4.4 * yan, 40.0 * i)
				continue
			d.bitki("servi", a.x, a.y + 4.4 * yan, {"olcek": 0.72 + 0.07 * ((i * 3 + int(yan)) % 4)})
			d.bitki("defne_cali_a" if i % 2 == 0 else "defne_cali_b", a.x + 2.6, a.y + 4.2 * yan, {"olcek": 0.62})
	d.sokak([_w(L, 0, -53.6), Vector2(-1098.5, -1137.6), Vector2(-1083.5, -1139.6)], "ara", {"serit": 2, "seyrek": 0.12})


static func _kilise(ebeveyn: Node3D, d: Diz) -> void:
	var y := INF
	for q: Vector2 in [Vector2(-7, -5), Vector2(7, -5), Vector2(7, 5), Vector2(-7, 5), Vector2.ZERO]:
		y = minf(y, d.h(KILISE.x + q.x, KILISE.y + q.y))
	var N := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(KILISE.x, y - 0.15, KILISE.y))
	B.meryem(ebeveyn, N)
	# pencere ve kapı üstünde alevin dili, yerde kömür ve is
	for q: Array in [[5.08, 3.45, 5.1, 90.0, 1.5], [-5.08, 4.7, 5.1, -90.0, 1.7], [-3.3, 5.15, 6.97, 0.0, 1.5], [0.2, 3.9, 6.98, 0.0, 1.6], [-5.08, -1.6, 4.9, -90.0, 1.5]]:
		var p := Vector3(q[0], q[2], q[1]) if absf(q[0]) > 5.0 else Vector3(q[0], q[1], q[2])
		B._koy(d, N, "esya_isdil_" + "abc"[int(absf(q[1]) * 3.0) % 3], p.x, p.y, p.z, q[3], {"olcek": q[4]})
	for q: Array in [[0.2, 8.6, "a", 1.2], [-3.4, 8.3, "b", 1.0], [6.4, 3.4, "c", 1.1], [6.2, -3.0, "a", 1.0]]:
		var w := _w(N, q[0], q[1])
		d.koy("esya_is_" + String(q[2]), w.x, w.y, 50.0 * float(q[1]), {"egik": true, "dy": 0.03, "olcek": q[3], "golge": false})
	var r := RandomNumberGenerator.new()
	r.seed = 1434
	for i in 20:                                        # duvar dibine yığılan taş
		var yan := i % 4
		var t := r.randf_range(-1.0, 1.0)
		var p: Vector2 = [Vector2(5.9 + r.randf() * 0.9, t * 6.6), Vector2(-5.9 - r.randf() * 0.9, t * 6.6), Vector2(signf(t) * (1.9 + absf(t) * 3.2), 7.9 + r.randf() * 0.8), Vector2(t * 4.8, -7.8 - r.randf() * 0.8)][yan]
		if yan == 0 and p.y > -2.0 and p.y < 6.6:            # ayazma yanı açık
			continue
		var w := _w(N, p.x, p.y)
		d.koy(["enkaz_ara19_a", "enkaz_ara19_b", "enkaz_kucuk14_a", "enkaz_kucuk14_b", "esya_dokuntu_a", "esya_tas_d"][r.randi() % 6], w.x, w.y, r.randf() * 360.0, {"egik": true, "olcek": 0.9 + 0.4 * r.randf()})
	for q: Array in [[0.0, 7.7, "enkaz_on45_a", 6.0], [-0.6, 5.0, "enkaz_ara19_c", 40.0]]:
		B._koy(d, N, q[2], q[0], 0.12, q[1], q[3], {"olcek": 0.8})
	# içinde büyüyen incir, tepede kapari; yanında servi
	var ic := _w(N, -1.6, -1.8)
	d.bitki("incir_a", ic.x, ic.y, {"olcek": 1.35})
	for q: Array in [[7.8, -9.4, 1.05], [-8.2, 8.8, 0.95], [-9.0, -7.0, 1.1], [10.8, 9.6, 1.0]]:
		var w := _w(N, q[0], q[1])
		d.bitki("servi", w.x, w.y, {"olcek": q[2]})
	for q: Array in [[8.0, -5.0, 3.0, 12], [-8.0, 0.0, 3.2, 14], [0.0, 11.0, 3.4, 12], [0.0, -11.0, 3.4, 14]]:
		var w := _w(N, q[0], q[1])
		d.serp(["ot_a_a", "ot_c_a", "ot_kuru_a", "ot_d_a", "papatya_a"], w.x, w.y, q[2], q[3], 0.5)
	B.ayazma(ebeveyn, d, N, N, 0.0)


## Anemas: P17 gövdesi 1,25 ölçekle bugünkü katının ölçüsünde; dış perdeye ve teras yüzüne iki sıra küçük mazgal
static func _anemas(d: Diz, s: Sur) -> void:
	var A := Transform3D(Basis(Vector3.UP, deg_to_rad(140.0)), ANEMAS)
	d.koy("anemas", ANEMAS.x, ANEMAS.z, 140.0, {"y": ANEMAS.y, "olcek": 1.25})
	var c := A * B._d(0.0, 0, -0.3, 7.12 + 0.45)          # dış perde: 25,5 × 6,75
	for j in 2:
		for i in 5:
			s.koy("kiyi_komnen34_b", Sur.olcekli(Sur.yer(c, -12.75 + (i + 0.5) * 5.1, j * 3.5, 0.0), Vector3(5.1 / 5.15, 3.5 / 3.4, 1.0)))
	s.ust(c, 25.5, 7.0, 0.5)
	s.silme(c, 25.5, 6.85)
	for x: float in [-1.0, 1.0]:
		s.yuz(Sur.yer(c, 12.75 * x, 0, -0.24, 90.0 * x), 0.48, 7.0)
	# teras yüzü (iki basamağın iki yanı): 3,9 m, iki sıra
	for q: Array in [[-12.75, -3.3], [-0.2, 12.75]]:
		var en := float(q[1]) - float(q[0])
		var f := A * B._d(180.0, (float(q[0]) + float(q[1])) * 0.5, -0.3, -4.9 - 0.26)
		var n := roundi(en / 2.6)
		for j in 2:
			for i in n:
				s.koy("kiyi_komnen34_b", Sur.olcekli(Sur.yer(f, -en * 0.5 + (i + 0.5) * en / n, j * 2.05, 0.0), Vector3(en / n / 5.15, 2.05 / 3.4, 0.6)))
		s.silme(f, en, 4.02)
	# İsaakios Angelos kulesi: zindanın batısına bitişik; yüzünde sıra sıra devşirme sütun gövdesi
	if Bayrak.arsa_acik():
		var k := A * B._d(180.0, 19.0, 0, 4.2)
		var y := INF
		for q: Vector2 in [Vector2(-5, 0), Vector2(5, 0), Vector2(5, 8), Vector2(-5, 8)]:
			var w := k * Vector3(q.x, 0, q.y)
			y = minf(y, d.h(w.x, w.z))
		k.origin.y = y - 0.1
		s.koy("kiyi_angelos_kule", k, 0.5)
		s.yuz(k * B._d(180.0, 0, 0, 0), 9.6, 18.0)
		s.dis(k * B._d(180.0, 0, 0, 0), 9.6, 18.0)
		s.ust(k * B._d(0.0, 0, 0, 7.6), 9.4, 18.4, 7.4)
		d.govde.append({"id": "blak_isaakios", "xf": k * Transform3D(Basis.IDENTITY, Vector3(-0.15, 9.5, 3.9)), "boy": Vector3(9.8, 19.0, 7.8)})
		var iz := PackedVector2Array()
		for q: Vector2 in [Vector2(-5, 0), Vector2(5, 0), Vector2(5, 8), Vector2(-5, 8)]:
			var w := k * Vector3(q.x, 0, q.y)
			iz.append(Vector2(w.x, w.z))
		d.iz.append(["blak_isaakios", iz, y, true])
	for q: Array in [[-7.0, -6.2, 0.0], [6.0, -6.1, 0.0], [10.5, 8.2, 180.0], [2.0, 8.2, 180.0], [-8.0, 8.2, 180.0]]:
		var w := A * Vector3(q[0], 0, q[1])
		d.koy("sur_dibi_" + ("a" if q[0] > 0.0 else "b"), w.x, w.z, 140.0 + 180.0 - q[2])
	for q: Array in [[-3.0, -9.5, 4.0, 14], [9.0, -9.0, 3.6, 12], [0.0, 11.0, 4.0, 14], [22.0, -8.0, 4.0, 12]]:
		var w := A * Vector3(q[0], 0, q[1])
		d.serp(["ot_a_a", "ot_b_a", "ot_kuru_a", "cali_a", "kapari_a"], w.x, w.z, q[2], q[3], 0.6)
	for q: Array in [[14.6, -9.0, 1.05], [-15.5, -4.0, 1.0], [-16.2, 1.5, 0.9]]:
		var w := A * Vector3(q[0], 0, q[1])
		d.bitki("servi", w.x, w.z, {"olcek": q[2]})


## Sarayın yanları ve sur dibi: sarmaşık, çalı, dökülmüş taş
static func _surdibi(d: Diz, L: Transform3D) -> void:
	for q: Array in [["sarmasik_a", 18.15, -20.0, 90.0], ["sarmasik_b", 13.6, -24.0, 90.0], ["sarmasik_b", -18.15, -21.0, 270.0], ["sarmasik_a", 16.5, -32.0, 90.0]]:
		var w := _w(L, q[1], q[2])
		d.koy(q[0], w.x, w.y, _don(L, q[3]), {"otur": "min", "olcek": 1.3})
	for q: Array in [[21.0, -24.0, 3.6, 14], [-21.0, -26.0, 3.6, 14], [20.0, -33.0, 3.0, 10], [-20.0, -34.0, 3.0, 10]]:
		var w := _w(L, q[0], q[1])
		d.serp(["ot_a_a", "ot_kuru_a", "cali_a", "ot_d_a", "esya_tas_a", "esya_tas_c"], w.x, w.y, q[2], q[3], 0.7)
