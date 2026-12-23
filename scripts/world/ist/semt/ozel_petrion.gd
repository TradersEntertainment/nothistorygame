extends RefCounted
## Petrion caddesi (Bölüm 39o, 29 Mayıs gecesi; scripts/level/petrion.gd): hisar duvarının içinde düz, dar taş cadde. Teslim olan mahalle: evler sağlam,
## kepenkler kapalı, kandiller sönük, kimse yok. Çarpışma, kapı yerleri, dam ve cumba eski kutuların: burada yalnız çizim değişir, eski çizim layers = 0.
## Ev cepheleri s2_petrion.gd'de kit dilimlerinden örülür (kapı her evde cephenin tam ortasında).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Orgu := preload("res://scripts/world/ist/semt/s2_petrion.gd")
const SEMT := "Petrion"
const DUNYA := "eski"
const BOLUM := ["39o"]
const PARCA := ["ev_44_sira", "ev_50_sira", "ev_49_firin", "ev_55_sira", "ev_56_sira", "ev_13_sira", "ev_31_dukkan", "ev_9_sira", "petrion_kilise", "petrion_kanat",
	"esya_kapi_mavi", "esya_cardak_asma", "esya_kup_dik", "esya_kup_a", "esya_kup_b", "dini_ikon_nisi", "cati_cumba22", "cati_cumba_konsol", "su_kuyu_b", "su_yalak_a", "esya_mesale_ayak",
	"yol_doseme25_a", "yol_doseme25_b", "yol_doseme25_c", "yol_doseme25_d", "yol_doseme25_e", "yol_doseme25_f", "yol_doseme25_kr1", "yol_doseme25_kr2",
	"enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c", "enkaz_kucuk14_a", "enkaz_kucuk14_b", "enkaz_on45_a", "esya_kiris_a", "esya_kiris_b", "esya_dokuntu_a", "esya_dokuntu_b",
	"esya_tas_d", "esya_tas_e", "esya_tas_f", "esya_kirinti_a", "esya_kirinti_b", "esya_sepet_a", "esya_sepet_b", "esya_ot_a", "esya_ot_b", "esya_ot_d", "sur_dibi_a", "sur_dibi_b",
	"ot_a_a", "ot_c_a", "sarmasik_a", "sarmasik_b", "kapari_a", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_silme31", "kiyi_ust31",
	"kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_gecit", "kiyi_kanat", "kiyi_etek31"]
const YOL := ["yol_doseme25_a", "yol_doseme25_b", "yol_doseme25_c", "yol_doseme25_d", "yol_doseme25_e", "yol_doseme25_f"]

## Evler (petrion.gd sırası: 0–7 sol, 8–15 sağ; 5, 6 kilise; 8–11 tek katlı düz dam). Listedeki altı evin işareti ayrıca _isaret'te
const EVLER := {
	0: {"kapi": "ev_44_sira", "sag": "ev_50_sira", "sol": "ev_44_sira", "ust": "ev_31_dukkan", "cati": "ev_55_sira", "pal": 20},
	1: {"kapi": "ev_56_sira", "sag": "ev_13_sira", "sol": "ev_56_sira", "ust": "ev_55_sira", "cati": "ev_50_sira", "cumba": 0.4, "siva": 9, "pal": 31, "kpal": 18},
	2: {"kapi": "ev_50_sira", "sag": "ev_44_sira", "sol": "ev_50_sira", "ust": "ev_31_dukkan", "cati": "ev_56_sira", "pal": 19, "H": 6.15},
	3: {"kapi": "ev_49_firin", "sag": "ev_49_firin", "sol": "ev_49_firin", "ust": "ev_44_sira", "cati": "ev_49_firin", "cumba": 0.5, "siva": 7, "pal": 18, "kpal": 19},
	7: {"kapi": "ev_9_sira", "sag": "ev_44_sira", "sol": "ev_50_sira", "ust": "ev_31_dukkan", "cati": "ev_56_sira", "pal": 60, "kirik": true},
	8: {"kapi": "ev_9_sira", "sag": "ev_50_sira", "sol": "ev_55_sira", "pal": 20},
	9: {"mavi": true, "sag": "ev_44_sira", "sol": "ev_50_sira", "pal": 46},
	10: {"kapi": "ev_56_sira", "sag": "ev_13_sira", "sol": "ev_13_sira", "siva": 6, "pal": 18, "kpal": 20},
	11: {"kapi": "ev_49_firin", "sag": "ev_49_firin", "sol": "ev_49_firin", "pal": 19},
	12: {"kapi": "ev_44_sira", "sag": "ev_55_sira", "sol": "ev_44_sira", "ust": "ev_55_sira", "cati": "ev_50_sira", "siva": 11, "pal": 31},
	13: {"kapi": "ev_9_sira", "sag": "ev_50_sira", "sol": "ev_44_sira", "ust": "ev_44_sira", "cati": "ev_55_sira", "cumba": 0.45, "siva": 5, "pal": 20, "kpal": 19},
	14: {"kapi": "ev_50_sira", "sag": "ev_44_sira", "sol": "ev_50_sira", "ust": "ev_31_dukkan", "cati": "ev_49_firin", "pal": 18},
	15: {"kapi": "ev_56_sira", "sag": "ev_56_sira", "sol": "ev_13_sira", "ust": "ev_55_sira", "cati": "ev_56_sira", "cumba": 0.4, "siva": 8, "pal": 30, "kpal": 18}}
const YANAN := {"kapi": "ev_44_sira", "sag": "ev_44_sira", "sol": "ev_50_sira", "cati": "ev_55_sira", "pal": 19}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var k: Node = ebeveyn
	while k != null and not k is Petrion:
		k = k.get_parent()
	if k == null:
		return                                       # 39o'nun Petrion caddesi kurulmamış bölgesi
	var p := k as Petrion
	_eskiyi_gizle(p)
	var d := Diz.bolge(SEMT, "petrion", 39)
	var s := Sur.new(39)
	_evler(p, ebeveyn, s, d)
	_kilise(p, d)
	_kapi(s)
	_cadde(d)
	_moloz(p, ebeveyn, d)
	_isaret(d)
	_ayrinti(d)
	for q: Array in s.dizim:
		q[1] = d.taban * (q[1] as Transform3D)
	Kur.diz(ebeveyn, s.dizim)
	d.bitir(ebeveyn)


## Eski kutu, silindir ve küreler (alev, ışık, asker, ateş ve ufuk dumanı kalır); çarpışma gövdeleri durur
static func _eskiyi_gizle(p: Petrion) -> void:
	for c in p.get_children():
		if c is MeshInstance3D and not c is Sprite3D and ((c as MeshInstance3D).mesh is PrimitiveMesh):
			(c as MeshInstance3D).layers = 0
		elif c is StaticBody3D:
			for m in c.get_children():
				if m is MeshInstance3D:
					(m as MeshInstance3D).layers = 0
	for q: Node3D in [p.church_l, p.church_r]:
		for c in q.get_children():
			if String(c.name).begins_with("S2"):
				c.free()
			elif c is MeshInstance3D:
				(c as MeshInstance3D).layers = 0
	for q: Array in p.doors:
		for c in (q[3] as Node).get_children():
			if String(c.name).begins_with("S2"):
				c.free()


static func _cer(idx: int) -> Transform3D:            # cephenin ortası, dip: +z caddeye bakar
	var sol := idx < Petrion.ROWS
	return Transform3D(Basis(Vector3.UP, PI * 0.5 if sol else -PI * 0.5), Vector3(-Petrion.HALF if sol else Petrion.HALF, 0, -2.0 - (idx % Petrion.ROWS) * Petrion.HOUSE_L))


static func _evler(p: Petrion, ebeveyn: Node3D, s: Sur, d: Diz) -> void:
	var tab := ebeveyn.global_transform.affine_inverse() * p.global_transform
	for q: Array in p.doors:
		var idx: int = q[0]
		var c := _cer(idx)
		var e: Array = Orgu.yanan_ev(YANAN) if idx == Petrion.FIRE_IDX else Orgu.ev(EVLER[idx])
		Orgu.dugum(ebeveyn, e[0], tab * c, "Ev%d" % idx)
		if e[1] != null:
			var kapi := q[3] as Node3D
			Orgu.dugum(kapi, e[1], kapi.transform.affine_inverse() * c, "S2Kanat")
		if idx >= 8 and idx < 12:                       # düz dam: taş kaplama, saçak silmesi
			s.ust(c, 8.02, 3.205, 7.0)
			s.silme(c, 7.9, 3.0)
	# açıkta kalan yan yüzler: kapı aralığı, damların üstü, caddenin ucu
	for q: Array in [[-8.0, 1.945, 0.0, 6.0, 0.0], [8.0, 1.945, 0.0, 3.1, 0.0], [8.0, -30.05, 0.0, 6.0, 0.0], [-8.0, -61.95, 180.0, 6.0, 0.0], [8.0, -61.95, 180.0, 6.0, 0.0]]:
		s.yuz(Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], q[4], q[1])), 7.0, q[3])


static func _kilise(p: Petrion, d: Diz) -> void:
	var z := Petrion.CHURCH_Z
	# ön yüz (kapı, yerel −z) caddeye bakar; 13 cm batar: kapı önünün kırık taşları cadde döşemesinin altında kalır
	d.koy("petrion_kilise", -(Petrion.HALF + 6.0), z, -90.0, {"y": -0.13, "ton": 0.5})
	for yan: float in [-1.0, 1.0]:                      # menteşe: sol kanat z − 1,25'ten +z'ye, sağ kanat karşıdan
		var k := MeshInstance3D.new()
		k.name = "S2Kanat"
		k.mesh = Kit.ag("petrion_kanat", 0)
		k.transform = Transform3D(Basis(Vector3(0, 0, -yan), Vector3.UP * 0.97, Vector3(1, 0, 0)), Vector3(0.02, 0, 0))
		k.set_meta("no_walk", true)
		(p.church_l if yan < 0.0 else p.church_r).add_child(k)


static func _kapi(s: Sur) -> void:
	var c := Transform3D(Basis.IDENTITY, Vector3(0, 0, Petrion.GATE_Z + 1.5))
	var T := 3.0
	var o := 4.0 / 3.4
	var h := 6.4 / 6.0
	for y: float in [0.0, 180.0]:
		var yz := Sur.yer(c, 0, 0, 0, y) * Transform3D(Basis.IDENTITY, Vector3(0, 0, T * 0.5))
		s.yuz(yz, 40.0, 9.6, {"bosluk": [[-2.65 * o, 2.65 * o, 0.0, 6.4]]})
		s.koy("kiyi_kapi_tek", Sur.olcekli(yz, Vector3(o, h, 1)), 0.5)
		s.silme(yz, 40.0, 7.3)
		s.dis(yz, 40.0, 9.6, 1.0 if y == 0.0 else 0.6)
	s.ust(Sur.yer(c, 0, 0, T * 0.5), 40.0, 9.6, T)
	s.koy("kiyi_gecit", Sur.olcekli(Sur.yer(c, 0, 0, T * 0.5), Vector3(o, h, T / 7.0)), 0.5)
	for x: float in [-1.64, 1.64]:
		s.koy("kiyi_kanat", Sur.yer(c, x * o, 0.0, T * 0.5 - 0.72, 90.0), 0.5)


static func _cadde(d: Diz) -> void:
	for i in 15:
		for j in 4:
			var ad: String = YOL[d.r.randi() % YOL.size()]
			if d.r.randf() < 0.12:
				ad = ["yol_doseme25_kr1", "yol_doseme25_kr2"][d.r.randi() % 2]
			var ters := d.r.randf() < 0.5
			var x := -3.42 + j * 2.28
			d.koy(ad, x, 7.2 - i * 5.0 - (5.0 if ters else 0.0), -90.0 if ters else 90.0, {"y": 0.012, "ton": d.r.randf_range(0.36, 0.6), "olcek": Vector3(1.0, 1.0, 0.915)})


static func _moloz(p: Petrion, ebeveyn: Node3D, d: Diz) -> void:
	var tab := ebeveyn.global_transform.affine_inverse() * p.global_transform
	var n := 0
	for c in p.get_children():
		if not c is StaticBody3D or absf(c.position.z - Petrion.RUBBLE_Z) > 0.4 or absf(c.position.x) > Petrion.HALF:
			continue
		var b := Vector3.ZERO
		for q in c.get_children():
			if q is CollisionShape3D and (q as CollisionShape3D).shape is BoxShape3D:
				b = ((q as CollisionShape3D).shape as BoxShape3D).size
		if b.x < 0.5:
			continue
		Orgu.dugum(ebeveyn, Orgu.blok(b, 100 + n), tab * (c as Node3D).transform, "Blok%d" % n)
		var ust := (c as Node3D).transform * Vector3(0, b.y * 0.5, 0)
		d.koy(["enkaz_kucuk14_a", "enkaz_kucuk14_b"][n % 2], ust.x, ust.z, d.r.randf() * 360.0, {"y": ust.y - 0.06, "olcek": 0.8})
		n += 1
	var i := 0
	for q: Array in [[-3.6, -1.35, 10.0], [-1.7, -1.4, 185.0], [0.3, -1.3, 20.0], [-3.2, 1.35, 170.0], [-1.2, 1.4, -8.0], [0.9, 1.3, 195.0]]:
		d.koy(["enkaz_ara19_a", "enkaz_ara19_c", "enkaz_on45_a", "enkaz_ara19_b"][i % 4], q[0], Petrion.RUBBLE_Z + q[1], q[2], {"y": 0.0, "olcek": Vector3(1.0, 0.75, 1.0)})
		i += 1
	d.koy("esya_kiris_a", -2.4, Petrion.RUBBLE_Z + 1.9, 64.0, {"y": 0.02})
	d.koy("esya_kiris_b", 0.2, Petrion.RUBBLE_Z - 1.9, 110.0, {"y": 0.02})
	d.serp(["esya_tas_d", "esya_tas_e", "esya_tas_f", "esya_kirinti_a", "esya_kirinti_b", "esya_dokuntu_a", "esya_dokuntu_b"], -0.9, Petrion.RUBBLE_Z + 2.6, 2.4, 9, 0.7)
	d.serp(["esya_tas_d", "esya_tas_f", "esya_kirinti_a", "esya_dokuntu_b"], -0.9, Petrion.RUBBLE_Z - 2.6, 2.2, 7, 0.7)


## Kapı işaretleri (ipucu sırası: mavi kapı ve balık, kuyunun karşısı, asmalı avlu ve iki küp, ikon nişi, kırık kepenk, cumbalı ev)
static func _isaret(d: Diz) -> void:
	var h := Petrion.HALF
	var z9 := -2.0 - 1 * 8.0
	d.koy("esya_kapi_mavi", h, z9, 270.0, {"y": 0.0, "golge": false})
	var w := Petrion.WELL
	d.koy("su_kuyu_b", w.x, w.z, 90.0, {"y": 0.0})
	d.koy("su_yalak_a", 3.95, w.z + 2.3, 90.0, {"y": 0.0, "olcek": 0.8})
	var z12 := -2.0 - 4 * 8.0
	d.koy("esya_cardak_asma", h, z12, 270.0, {"y": 0.0, "golge": false})
	for k in 2:
		d.koy("esya_kup_dik", h - 0.6, z12 + 1.6 + k * 0.8, 40.0 + k * 130.0, {"y": 0.0, "olcek": 0.95})
	d.koy("dini_ikon_nisi", h, -2.0 - 6 * 8.0, 270.0, {"y": 2.72})
	var f := Petrion.FIRE_HOUSE
	d.koy("cati_cumba22", -h, f.z + 1.6, 90.0, {"y": 0.0})
	d.koy("cati_cumba_konsol", -h, f.z + 1.6, 90.0, {"y": 0.0})


static func _ayrinti(d: Diz) -> void:
	var h := Petrion.HALF
	# meşale ayakları: alev ve ışık eskisinin
	for q: Vector2 in [Vector2(-2.4, 3.6), Vector2(2.4, 3.6), Vector2(-(h - 0.4), Petrion.CHURCH_Z - 2.4)]:
		d.koy("esya_mesale_ayak", q.x, q.y, 0.0 if q.x > -4.0 else 90.0, {"y": 0.0, "olcek": 1.28, "golge": false})
	# duvar dibi: ot öbekleri, kırıntı; kapı önleri boş
	for yan: float in [-1.0, 1.0]:
		for i in 8:
			var zc := -2.0 - i * 8.0
			if yan < 0.0 and i in [5, 6]:
				continue
			for q: float in [-3.5, -2.7, -1.6, 1.7, 2.6, 3.6]:
				if d.r.randf() < 0.42:
					continue
				var ad: String = ["sur_dibi_a", "sur_dibi_b", "esya_ot_a", "esya_ot_b", "esya_ot_d", "ot_c_a"][d.r.randi() % 6]
				var duvar := ad.begins_with("sur")
				d.koy(ad, yan * (h - (0.02 if duvar else d.r.randf_range(0.12, 0.3))), zc + q + d.r.randf_range(-0.3, 0.3), (90.0 if yan < 0.0 else 270.0) if duvar else d.r.randf() * 360.0,
					{"y": 0.0, "olcek": d.r.randf_range(0.8, 1.15), "golge": false})
	# kapı aralığı ve kimsesiz eşya
	d.koy("esya_sepet_a", -3.95, -15.6, 30.0, {"y": 0.0, "golge": false})
	d.koy("esya_kup_a", 3.95, -44.4, 200.0, {"y": 0.0})
	d.koy("esya_sepet_b", 4.0, -12.4, 100.0, {"y": 0.0})
	d.koy("sarmasik_a", -8.0, 1.99, 0.0, {"y": 0.0})
	d.koy("sarmasik_b", h - 0.02, -39.4, 270.0, {"y": 0.0, "olcek": 1.0})
