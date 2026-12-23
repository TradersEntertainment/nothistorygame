extends RefCounted
## KASIMPAŞA ve Pınarlar Vadisi (y3). Beş işaret: karaya çekilmiş direkli kadırga ormanı · krem keçe çadır, taze kereste · çamur, talaş, yağ ·
## gemi marangozu, öküzcü · dere boyu söğüt, kesik kütük. Gemi, kereste ve çadır yalnız 22 Nisan'dan sonra; öncesinde boş vadi, dere, ağaç.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Kasımpaşa"
const PARCA := ["galata_yuk_a", "galata_yuk_b", "galata_vinc", "rumeli_kalas", "rumeli_tambur", "rumeli_tambur_ayak", "rumeli_iskele_kat", "uskudar_ek_b", "kutuk_a",
	"esya_araba_a", "esya_teker_yatik", "esya_komur_a", "esya_tahta_a", "esya_tahta_b", "esya_kiris_a", "zeytin_a", "dut_a", "ot_a_a", "ot_kuru_a", "cali_a"]
const DERE := [Vector2(-262, -1015), Vector2(-268, -960), Vector2(-264, -915), Vector2(-272, -870), Vector2(-268, -820), Vector2(-276, -775), Vector2(-270, -735)]
## Kıyıda baş denize: [tip, bayrak, x, z, yön, yatma]
const GEMI := [["kalyata", "osmanli", -346, -846, 262, 1.5], ["fusta", "osmanli_yesil", -349, -836, 266, -2.0], ["kalyata", "osmanli_yesil", -345, -826.5, 268, 0.0], ["kadirga", "osmanli", -340, -815, 270, 1.0],
	["fusta", "osmanli", -350, -805, 272, 2.0], ["kalyata", "osmanli", -346, -795, 273, -1.0], ["kalyata", "osmanli_yesil", -350, -785, 276, 0.5], ["fusta", "osmanli_yesil", -357, -775.5, 278, -2.5], ["kalyata", "osmanli", -352, -765, 280, 1.0],
	["fusta", "osmanli", -306, -832, 352, 0.0], ["fusta", "osmanli_yesil", -299, -812, 4, 0.0], ["kalyata", "osmanli", -352, -748, 276, 0.0],
	["kalyata", "osmanli", -351, -858, 258, -1.0], ["fusta", "osmanli_yesil", -354, -738, 280, 1.5], ["fusta", "osmanli", -310, -893, 284, 0.0], ["kalyata", "osmanli_yesil", -318, -883, 280, 1.0], ["fusta", "osmanli", -304, -768, 356, 0.0]]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kz.karsi_temizle(ebeveyn, [[-330, -800, 130], [-290, -930, 90], [-400, -960, 80]])
	var d := Kz.diz(SEMT, 11)
	var gemi := Diz.Kur.tarih_uygun("kizak")
	var dp := PackedVector2Array(DERE)
	Kz.boya(ebeveyn, "KasimZemin", Rect2(-402, -1010, 165, 285), func(x: float, z: float) -> Array:
		var y := Kz.h(x, z)
		var g := Kz.gur(x, z, 11.0)
		var g2 := Kz.gur(x + 90.0, z, 3.5)
		var camur := Color("4d402f").lerp(Color("66543c"), 0.5 + 0.5 * g2)
		var a := (1.0 - smoothstep(0.7, 1.9, y + 0.5 * g)) * smoothstep(-0.6, 0.1, y)
		a = maxf(a, Kz.serit(x, z, dp, 2.2 + 1.2 * g, 4.0) * 0.95)
		var c := camur
		if gemi:
			var cig := smoothstep(0.0, 0.5, 1.0 - Vector2((x + 325.0) / 62.0, (z + 802.0) / 72.0).length() + 0.18 * g)
			if cig * 0.9 > a:
				c = Color("7d6748").lerp(Color("8d7650"), 0.5 + 0.5 * g2).lerp(camur, smoothstep(0.35, 0.9, a))
				a = cig * 0.92
			for t: Array in [[-318, -845, 9, 6], [-312, -776, 11, 7], [-322, -752, 8, 5], [-300, -822, 5, 9]]:
				var tl := Kz.leke(x + 2.0 * g2, z + 2.0 * g, Vector2(t[0], t[1]), Vector2(t[2], t[3]))
				if tl > 0.02:
					c = c.lerp(Color("b79f6c"), tl * 0.85)
					a = maxf(a, tl)
			for q: Array in GEMI:
				var tl := Kz.leke(x, z, Vector2(q[2], q[3]), Vector2(3.4, 14.0), float(q[4]))
				if tl > 0.02:
					c = c.lerp(Color("31281d"), tl * (0.55 + 0.25 * g2))
					a = maxf(a, tl)
		return [c, a])
	Kz.dere(ebeveyn, dp, 2.6)
	Kz.kamis(d, dp, 3.4, 90, 2.6, 0.25)
	for p: Array in [[-262, -958, 1.35], [-273, -930, 1.2], [-258, -900, 1.4], [-279, -878, 1.25], [-263, -842, 1.35], [-276, -806, 1.2], [-264, -782, 1.4], [-283, -758, 1.25]]:
		d.bitki("zeytin", p[0], p[1], {"olcek": p[2]})
	d.serp(["ot_a", "ot_c", "ot_kuru", "ot_b"], -272.0, -850.0, 60.0, 240, 1.2)
	d.serp(["kutuk"], -318.0, -905.0, 46.0, 26, 4.0)
	d.serp(["cali", "ot_kuru", "ot_a"], -330.0, -925.0, 50.0, 50, 3.0)
	if gemi:
		_tersane(ebeveyn, d)
	d.bitir(ebeveyn)


static func _tersane(e: Node3D, d: RefCounted) -> void:
	Kz.gemi(e, GEMI, Diz.Bayrak.arsa_acik())
	var kirisler: Array = []
	var dayak: Array = []
	for q: Array in GEMI:                                    # kızak kirişleri ve yan dayaklar
		var t: Dictionary = Kz.GM.TIPLER[q[0]]
		var b := Basis(Vector3.UP, deg_to_rad(q[4]))
		for u: float in [-0.32, -0.1, 0.12, 0.33]:
			var p := Vector3(q[2], 0, q[3]) + b.z * (u * float(t["L"]))
			kirisler.append(Transform3D(b, Vector3(p.x, Kz.h(p.x, p.z) + 0.02, p.z)))
			for s: float in [-1.0, 1.0]:
				var k := p + b.x * (s * (float(t["B"]) * 0.5 + 0.75))
				dayak.append(Transform3D(b * Basis(Vector3.BACK, deg_to_rad(90.0 + s * 24.0)), Vector3(k.x, Kz.h(k.x, k.z) + 0.95, k.z)))
	Kz.yay(e, "KzKiris", [Kz.kiris(5.6, 0.3, 0.34)], kirisler, {"uz2": 260.0})
	Kz.yay(e, "KzDayak", [Kz.tomruk(2.3, 0.075, 6)], dayak, {"uz2": 160.0})
	var tom: Array = []
	var kir: Array = []
	for y: Array in [[-318, -848, 12, 7, 5], [-311, -843, 12, 6, 4], [-317, -786, 96, 7, 5], [-321, -757, 20, 6, 4], [-330, -738, 8, 7, 5], [-296, -846, 80, 5, 3]]:
		Kz.yigin(tom, y[0], y[1], y[2], y[3], y[4], 0.17)
	for y: Array in [[-313, -773, 96, 4, 4], [-322, -841, 14, 4, 3], [-326, -751, 20, 4, 4]]:
		var b := Basis(Vector3.UP, deg_to_rad(y[2]))
		for k in y[4]:
			for i in y[3]:
				var p := b * Vector3(d.r.randf_range(-0.2, 0.2), 0, (i - (y[3] - 1) * 0.5) * 0.36)
				kir.append(Transform3D(b, Vector3(y[0] + p.x, Kz.h(y[0], y[1]) + 0.06 + k * 0.27, y[1] + p.z)))
	Kz.yay(e, "KzTomruk", [Kz.tomruk(6.0, 0.17, 9), Kz.tomruk(6.0, 0.17, 5)], tom, {"uz": 45.0, "uz2": 420.0})
	Kz.yay(e, "KzKereste", [Kz.kiris(5.0, 0.28, 0.24)], kir, {"uz2": 300.0})
	# iş yerleri: vinç, sundurma, tambur, kalaslar, araba, yük
	d.koy("galata_vinc", -322.0, -806.0, 250.0, {"carp": "ekle"})
	for p: Array in [[-300.0, -858.0, 200.0], [-296.5, -859.2, 200.0], [-296.0, -768.0, 280.0]]:
		d.koy("uskudar_ek_b", p[0], p[1], p[2], {"otur": "min"})
	for p: Array in [[-318.0, -822.0, 90.0], [-324.0, -782.0, 85.0]]:
		d.koy("rumeli_tambur_ayak", p[0], p[1], p[2])
		d.koy("rumeli_tambur", p[0], p[1], p[2], {"dy": 1.1})
	for p: Array in [[-309, -826, 10], [-310.5, -829, 40], [-316, -796, 95], [-314, -798, 80], [-325, -835, 20], [-328, -771, 100], [-306, -760, 15]]:
		d.koy("rumeli_kalas", p[0], p[1], p[2], {"egik": true})
	for p: Array in [[-307, -852, 40], [-315, -788, 280], [-330, -757, 190]]:
		d.koy("galata_yuk_" + ("a" if p[2] < 200 else "b"), p[0], p[1], p[2], {"carp": "ekle"})
	d.koy("esya_araba_a", -300.0, -792.0, 160.0, {"olcek": 1.3})
	d.koy("esya_teker_yatik", -302.5, -790.5, 20.0)
	d.serp(["esya_tahta_a", "esya_tahta_b", "esya_kiris_a"], -314.0, -845.0, 9.0, 16, 1.0)
	d.serp(["esya_tahta_a", "esya_tahta_b", "esya_kiris_a"], -311.0, -776.0, 10.0, 18, 1.0)
	d.koy("esya_komur_a", -326.0, -828.0, 0.0, {"egik": true})
	d.koy("esya_komur_a", -327.0, -790.0, 60.0, {"egik": true})
	# krem keçe çadırlar: dere yamacında gevşek küme; ağzı gemilere
	for c: Array in [["can", -298, -872, 215], ["koni", -291, -866, 240], ["can", -284, -856, 250], ["koni", -304, -881, 200], ["catma", -290, -842, 260], ["can", -285, -824, 268], ["koni", -291, -806, 275],
			["can", -286, -793, 280], ["koni", -292, -752, 290], ["can", -300, -744, 300], ["koni", -309, -738, 310], ["catma", -314, -868, 200], ["koni", -326, -872, 190], ["can", -336, -876, 185]]:
		Kz.cadir(e, c[0], c[1], c[2], c[3])
	Kz.hayvan(e, "okuz", [[-306, -800, 200], [-304.4, -800.6, 200], [-296, -815, 110], [-294, -838, 60]], {"poz": "dur", "takim": ["boyunduruk"]})
	Kz.hayvan(e, "okuz", [[-288, -815, 10], [-283, -806, 140], [-281, -838, 300]], {"poz": "otla"})
