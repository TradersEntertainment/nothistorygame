extends RefCounted
## Petrion (v2): Haliç suruna yaslanan küçük hisar mahallesi. Petrion Kapısı'ndan yukarı tek düz taş cadde; iki yanında bitişik sağlam ev, ortada kuyu,
## asmalı avlu, mavi kapılı balıkçı evi; caddenin üst ucunda iç duvar ve tek kemer. Kepenkler kapalı, bez perde ve insan yok.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Orgu := preload("res://scripts/world/ist/semt/s2_petrion.gd")
const SEMT := "Petrion"
const PARCA := ["ev_44_sira", "ev_50_sira", "ev_49_firin", "ev_55_sira", "ev_56_sira", "ev_13_sira", "ev_31_dukkan", "ev_9_sira", "esya_kapi_mavi", "esya_cardak_asma",
	"esya_kup_dik", "esya_kup_a", "esya_kup_b", "esya_sepet_a", "esya_sepet_b", "dini_ikon_nisi", "su_kuyu_a", "su_yalak_a", "yol_avlu25", "yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c",
	"yol_doseme25_a", "yol_doseme25_b", "yol_doseme25_c", "yol_doseme25_d", "asma_a", "incir_a", "nar_a", "servi_a", "servi_b", "sarmasik_a", "sarmasik_b", "sur_dibi_a", "sur_dibi_b",
	"ot_a_a", "ot_b_a", "ot_c_a", "kapari_a", "papatya_a", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_silme31", "kiyi_ust31",
	"kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_gecit", "esya_temel_a", "esya_temel_c", "enkaz_ara19_a", "esya_tas_d", "esya_tas_e"]
const A := Vector2(-823.1, -771.8)      # caddenin sur dibindeki ucu
const B := Vector2(-801.9, -743.9)
const D := Vector2(0.605, 0.797)        # yukarı
const YAN := Vector2(0.797, -0.605)     # caddenin doğu yanı
const DON_D := -52.8                    # doğu yanındaki evin önü caddeye
const DON_B := 127.2


static func _p(u: float, v: float) -> Vector2:      # caddenin çerçevesi: u yukarı, v doğuya
	return A + D * u + YAN * v


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 1453)
	var s := Sur.new(1454)
	_cadde(d)
	_evler(d, ebeveyn)
	_hisar(d, s)
	_kuyu(d)
	_avlu(d)
	Kur.diz(ebeveyn, s.dizim)
	d.bitir(ebeveyn)


static func _cadde(d: Diz) -> void:
	for i in 6:                                          # düz taş cadde: iki sıra geniş döşeme taşı, basamaksız
		var c := _p(0.5 + i * 5.0, 0)
		d.meydan(c.x, c.y, 5.0, 5.0, DON_D, {"parca": "yol_doseme25_" + "abcdab"[i]})
	d.sokaklar(A.x - 8.0, A.y + 6.0, 26.0, "ara", {"seyrek": 0.05})


static func _evler(d: Diz, ebeveyn: Node3D) -> void:
	# batı yanı: dördü bitişik. [parça, cadde boyunca orta, yarı en, ön derinlik]
	for q: Array in [["ev_44_sira", 6.6, 5.0], ["ev_50_sira", 12.15, 3.5], ["ev_49_firin", 24.6, 3.5]]:
		var p := _p(q[1], -(2.9 + float(q[2])))
		d.ev(q[0], p.x, p.y, DON_B)
	_mavi_ev(d, ebeveyn, 18.4)
	# doğu yanı: sur dibinde bir ev, kuyu meydanının üstünde bir ev
	var e := _p(5.2, 2.9 + 3.5)
	d.ev("ev_55_sira", e.x, e.y, DON_D)
	d.ev("ev_56_sira", -800.3, -765.6, 0.0)              # kuyunun kuzeyi
	d.ev("ev_50_sira", -837.4, -762.0, 219.7)            # kapıdan çıkan öteki yokuşta, iç duvarın ucuna yaslı
	# işaretler: ikon nişi evler arasında, küpler kapı yanında
	var n := _p(13.9, -2.93)
	d.koy("dini_ikon_nisi", n.x, n.y, DON_B, {"y": d.h(n.x, n.y) + 1.55})


## Balıkçının evi: 7,85 m cephe, ortada mavi kapı ve oyma balık (s2_petrion örgüsü); katı kutusu arsa kuralıyla
static func _mavi_ev(d: Diz, ebeveyn: Node3D, u: float) -> void:
	if not Bayrak.arsa_acik():
		return
	var olc := 0.78                                   # 7,85 → 6,1 m: caddenin parseli
	var c := _p(u, -2.95)
	var y := -INF
	for t: float in [-3.0, 0.0, 3.0]:
		var q := _p(u + t, -2.7)
		y = maxf(y, d.h(q.x, q.y))
	y += 0.04
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(DON_B)), Vector3(c.x, y, c.y))
	var e: Array = Orgu.ev({"mavi": true, "sag": "ev_44_sira", "sol": "ev_44_sira", "pal": 46, "ust": "ev_31_dukkan", "cati": "ev_56_sira", "H": 6.0})
	Orgu.dugum(ebeveyn, e[0], xf * Transform3D(Basis.from_scale(Vector3(olc, 0.94, 0.9)), Vector3.ZERO), "MaviEv")
	d.koy("esya_kapi_mavi", c.x, c.y, DON_B, {"y": y, "golge": false, "olcek": Vector3(olc, 0.94, 1.0)})
	d.temel(xf, Vector2(-3.05, -6.2), Vector2(3.05, 0.0))
	var o := xf * Vector3(0, 3.2, -3.15)
	d.govde.append({"id": "petrion_mavi", "xf": Transform3D(xf.basis, o), "boy": Vector3(6.1, 6.4, 6.3)})
	var iz := PackedVector2Array()
	for q: Vector2 in [Vector2(-3.05, -6.3), Vector2(3.05, -6.3), Vector2(3.05, 0), Vector2(-3.05, 0)]:
		var w := xf * Vector3(q.x, 0, q.y)
		iz.append(Vector2(w.x, w.z))
	d.iz.append(["petrion_mavi", iz, y, true])
	var k := _p(u + 2.3, -2.4)
	d.koy("esya_kup_dik", k.x, k.y, 20.0)


## İç duvar: kemerden batıya sıra evlerin arkasını dolanıp dik sokağa, doğuya büyük evin köşesine. Dişli, 4,6 m; kalınlık 1,1
static func _hisar(d: Diz, s: Sur) -> void:
	var u := 29.0
	var kb := _p(u, -3.1)
	var kd := _p(u, 3.1)
	for hat: Array in [[kb, Vector2(-814.4, -744.9), Vector2(-822.4, -747.4), Vector2(-826.6, -753.0), Vector2(-832.6, -755.2), Vector2(-834.8, -757.2)], [Vector2(-799.2, -756.0), kd]]:
		d.tas_duvar(hat, 4.4, 1.1)
		for i in hat.size() - 1:
			_dis(d, s, hat[i], hat[i + 1], 4.4)
	# kemer: iki yüz, içi; ayakları caddenin dışında
	var o := _p(u, 0)
	var y := minf(d.h(kb.x, kb.y), d.h(kd.x, kd.y)) - 0.1
	var c := Transform3D(Basis(Vector3.UP, atan2(D.x, D.y)), Vector3(o.x, y, o.y))
	var en := 6.4 / 5.3
	var boy := 6.4 / 6.0
	for yon: float in [0.0, 180.0]:
		s.koy("kiyi_kapi_tek", Sur.olcekli(Sur.yer(c, 0, 0, 0, yon) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.75)), Vector3(en, boy, 1)), 0.5)
		s.dis(Sur.yer(c, 0, 0, 0, yon) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.75)), 6.4, 6.4, 1.0 if yon > 0.0 else 0.6)
	s.koy("kiyi_gecit", Sur.olcekli(Sur.yer(c, 0, 0, 0.75), Vector3(en, boy, 1.5 / 7.0)), 0.5)
	s.ust(Sur.yer(c, 0, 0, 0.75), 6.4, 6.4, 1.5)
	for x: float in [-1.0, 1.0]:                      # kemer kulesinin duvardan yukarı kalan yan yüzü
		s.yuz(Sur.yer(c, x * 3.2, 0, 0, 90.0 * x), 1.5, 6.4)


static func _dis(d: Diz, s: Sur, a: Vector2, b: Vector2, boy: float) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 3.1))
	var en := a.distance_to(b) / n
	var don := atan2(-(b - a).y, (b - a).x)
	if not Bayrak.arsa_acik():
		return
	for k in n:
		var q0 := a.lerp(b, float(k) / n)
		var q1 := a.lerp(b, float(k + 1) / n)
		var m := (q0 + q1) * 0.5
		var u := maxf(d.h(q0.x, q0.y), d.h(q1.x, q1.y)) + boy
		s.dis(Transform3D(Basis(Vector3.UP, don), Vector3(m.x, 0, m.y)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.55)), en, u, 0.8)


static func _kuyu(d: Diz) -> void:
	var k := _p(22.6, 5.2)
	d.meydan(k.x, k.y, 7.5, 7.5, DON_D, {})
	d.koy("su_kuyu_a", k.x, k.y, 30.0)
	var y := _p(19.6, 6.6)
	d.koy("su_yalak_a", y.x, y.y, DON_D + 90.0)
	d.bitki("incir_a", -803.2, -753.4, {"olcek": 0.9})
	d.serp(["ot_a_a", "ot_c_a", "papatya_a"], -803.4, -753.0, 1.8, 7, 0.5)


## Asmalı avlu: alçak taş duvarın üstünden caddeye taşan asma
static func _avlu(d: Diz) -> void:
	d.tas_duvar([_p(9.4, 3.0), _p(12.2, 3.0)], 2.1, 0.45)
	d.tas_duvar([_p(13.9, 3.0), _p(17.4, 3.0), _p(17.4, 7.0)], 2.1, 0.45)
	var a := _p(13.4, 5.6)
	d.koy("asma_a", a.x, a.y, DON_D, {"olcek": 1.0, "dy": -0.05})
	var c := _p(13.05, 3.2)
	d.koy("esya_cardak_asma", c.x, c.y, DON_D)
	for q: Array in [["esya_kup_a", 15.6, 4.2], ["esya_sepet_a", 16.4, 4.9], ["esya_kup_dik", 11.2, 4.0]]:
		var p := _p(q[1], q[2])
		d.koy(q[0], p.x, p.y, 40.0 * float(q[1]))
	var n := _p(10.6, 8.6)
	d.bitki("nar_a", n.x, n.y)
	# evlerin arkası, hisar içi bahçe
	for q: Array in [["servi", -823.6, -755.6], ["servi", -827.4, -760.2], ["nar_a", -817.6, -750.4], ["asma_a", -826.4, -756.8]]:
		d.bitki(q[0], q[1], q[2])
	d.serp(["ot_a_a", "ot_b_a", "ot_c_a", "papatya_a"], -825.0, -757.5, 5.5, 26, 0.7)
	d.serp(["ot_a_a", "ot_c_a", "ot_b_a"], -815.0, -748.5, 3.5, 14, 0.7)
	for q: Array in [[2.4, -2.95, 1], [9.4, -2.95, 1], [15.2, -2.95, 1], [21.6, -2.95, 1], [1.8, 2.95, -1], [8.2, 2.95, -1], [16.2, 2.72, -1]]:
		var p := _p(q[0], q[1])
		d.koy("sur_dibi_" + ("a" if int(q[0]) % 2 == 0 else "b"), p.x, p.y, DON_B if int(q[2]) > 0 else DON_D)
