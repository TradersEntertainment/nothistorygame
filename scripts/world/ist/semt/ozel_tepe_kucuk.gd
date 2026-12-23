extends RefCounted
## Tepelerin küçük yerleri: Pantepoptes ve Lips'in duvarlı avluları, Polyeuktos'un ot bürümüş yıkıntısı, Kalenderhane'nin çeşmeli meydanı,
## Markianos sütununun döşeli köşesi. Kiliseler yer kaydındadır (yer_s2b); burada yalnız çevreleri.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Havariyun"
const PARCA := ["kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "kiyi_kose30_a", "ev_50_sira", "ev_13_sira", "yol_avlu25", "su_kuyu_a", "su_kuyu_b", "su_cesme_a", "su_yalak_a", "servi_a", "cinar_a", "incir_a", "defne_a",
	"zeytin_a", "carsi_revak_sutun_a", "carsi_revak_sutun_b", "enkaz_on45_a", "enkaz_ara19_a", "enkaz_kucuk14_a", "bag_kuru60_yikik", "bag_kuru60_b", "esya_tas_a", "esya_kup_a", "esya_kup_b", "esya_sepet_a", "esya_cuval_a"]
const EK := {"carp": "ekle"}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 89)
	_avlu(d, "Pantepoptes", Rect2(-741.5, -593.0, 30.0, 24.5), Vector2(-727.0, -593.0), [[-736.6, -572.6, 0.0], [-730.4, -572.6, 0.0], [-724.2, -572.6, 0.0]], Vector2(-737.0, -584.0))
	for v: Vector2 in [Vector2(-739.0, -590.0), Vector2(-715.0, -590.4), Vector2(-714.6, -573.0)]:
		d.bitki("servi", v.x, v.y)
	for v: Vector2 in [Vector2(-716.0, -582.0), Vector2(-745.6, -578.0), Vector2(-708.0, -575.0)]:
		d.bitki("zeytin", v.x, v.y)
	_avlu(d, "Lips", Rect2(-1052.0, -371.0, 34.0, 29.5), Vector2(-1018.0, -355.0), [[-1046.4, -345.4, 0.0], [-1040.2, -345.4, 0.0], [-1034.0, -345.4, 0.0], [-1027.8, -345.4, 0.0]], Vector2(-1024.0, -365.0))
	for v: Vector2 in [Vector2(-1049.0, -368.0), Vector2(-1049.0, -350.6)]:
		d.bitki("servi", v.x, v.y)
	for v: Vector2 in [Vector2(-1031.0, -367.0), Vector2(-1042.0, -367.4)]:
		d.bitki("defne", v.x, v.y)
	_polyeuktos(d)
	# Kalenderhane: doğusunda ve kuzeyinde çeşmeli küçük meydan
	d.meydan(-650.0, -211.0, 20.0, 7.5, 0.0, {"seyrek": 0.1, "yolsuz": true})
	d.meydan(-643.5, -196.0, 7.5, 22.0, 0.0, {"seyrek": 0.14, "yolsuz": true})
	d.koy("su_cesme_a", -641.2, -211.4, 270.0, EK)
	for v: Vector2 in [Vector2(-662.0, -211.6), Vector2(-641.5, -202.6), Vector2(-642.0, -186.0)]:
		d.bitki("cinar", v.x, v.y, {"olcek": 0.8})
	d.serp(["esya_kup_a", "esya_kup_b", "esya_sepet_a"], -642.6, -208.6, 1.6, 4, 0.8)
	d.serp(["ot_a", "ot_c", "ot_b"], -652.0, -184.0, 6.0, 22, 0.7)
	# Markianos: sütunun çevresinde kırık döşeme, yalak
	d.meydan(-896.0, -315.0, 20.0, 12.5, 0.0, {"seyrek": 0.2, "yolsuz": true, "delik": 1.8})
	d.koy("su_yalak_a", -902.4, -311.4, 90.0, EK)
	d.koy("carsi_revak_sutun_a", -889.4, -311.0, 25.0, {"carp": "ekle", "yatik": 90.0, "olcek": 1.2})
	for v: Vector2 in [Vector2(-906.4, -318.0), Vector2(-886.6, -317.4)]:
		d.bitki("servi", v.x, v.y)
	d.serp(["ot_a", "ot_kuru", "ot_c"], -896.0, -312.0, 8.0, 26, 1.2)
	d.bitir(ebeveyn)


## Duvarlı avlu: r duvarın orta çizgisi, kapi duvar üstünde bir nokta; hucre [[x, z, yön]]
static func _avlu(d: Diz, ad: String, r: Rect2, kapi: Vector2, hucre: Array, kuyu: Vector2) -> void:
	var o := {"carp": "ekle", "kimlik": ad}
	var K := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = K[i]
		var b: Vector2 = K[(i + 1) % 4]
		var u := (b - a).normalized()
		var s := (kapi - a).dot(u)
		if (kapi - a - u * s).length() < 0.5 and s > 2.0 and s < a.distance_to(b) - 2.0:
			d.tas_duvar([a, a + u * (s - 1.7)], 3.0, 0.7, o)
			d.tas_duvar([a + u * (s + 1.7), b], 3.0, 0.7, o)
			for t: float in [-1.7, 1.7]:                       # kapı babaları
				var p := a + u * (s + t)
				var n := Vector2(-u.y, u.x)
				d.tas_duvar([p - n * 0.55, p + n * 0.55], 4.2, 0.9, o)
		else:
			d.tas_duvar([a, b], 3.0, 0.7, o)
	for i in hucre.size():
		d.ev(["ev_50_sira", "ev_13_sira"][i % 2], hucre[i][0], hucre[i][1], float(hucre[i][2]) + 180.0, {"carp": "ekle", "kimlik": ad, "olcek": Vector3(1.0 if i % 2 == 0 else 1.12, 0.9, 0.62), "ton": 0.45 + 0.08 * i})
	d.koy("su_kuyu_a", kuyu.x, kuyu.y, 0.0, EK)
	var m := r.get_center()
	for q: Array in [[m.x, r.position.y + 2.6, r.size.x - 3.0, 2.5], [m.x, r.end.y - 9.6, r.size.x - 3.0, 2.5]]:
		d.meydan(q[0], q[1], q[2], q[3], 0.0, {"seyrek": 0.12})
	d.serp(["ot_a", "ot_c", "papatya"], r.position.x + 4.0, m.y, 3.0, 14, 0.6)
	d.serp(["esya_kup_a", "esya_sepet_a", "esya_cuval_a"], kuyu.x + 1.4, kuyu.y + 1.4, 1.4, 4, 0.7)


## Polyeuktos: tonozları çökmüş büyük kilise; çevresine savrulmuş mermer, incir ve otlayan sürü
static func _polyeuktos(d: Diz) -> void:
	for v: Array in [[-823.0, -290.0, 20.0, "a"], [-821.4, -286.6, 70.0, "a"], [-779.6, -272.0, 110.0, "a"], [-778.0, -291.0, 35.0, "a"], [-806.0, -259.8, 5.0, "a"]]:
		d.koy("carsi_revak_sutun_a", v[0], v[1], v[2], {"carp": "ekle", "yatik": 90.0, "olcek": 1.35})
	for v: Array in [[-822.6, -273.6, 0.0], [-778.4, -281.6, 40.0], [-795.0, -258.6, 80.0]]:
		d.koy("carsi_revak_sutun_b", v[0], v[1], v[2], {"carp": "ekle", "olcek": 1.3})
	for i in 11:
		var a := d.r.randf() * TAU
		var p := Vector2(-801.5, -280.5) + Vector2(cos(a) * d.r.randf_range(20.0, 24.0), sin(a) * d.r.randf_range(18.0, 21.0))
		d.koy(["enkaz_on45_a", "enkaz_ara19_a", "enkaz_kucuk14_a"][i % 3], p.x, p.y, d.r.randf() * 360.0, {"egik": true, "olcek": d.r.randf_range(0.9, 1.3)})
	for v: Vector2 in [Vector2(-814.0, -269.0), Vector2(-789.0, -292.0), Vector2(-783.0, -262.0), Vector2(-826.0, -296.0)]:
		d.bitki("incir", v.x, v.y)
	d.duvar([Vector2(-828.0, -302.0), Vector2(-816.0, -303.5), Vector2(-804.0, -302.6)], ["bag_kuru60_yikik", "bag_kuru60_b"], 6.0, {"carp": "ekle"})
	d.suru("koyun", -793.0, -254.0, 6.5, 9, 120.0)
	for q: Vector2 in [Vector2(-800.0, -280.0), Vector2(-820.0, -280.0), Vector2(-797.0, -258.0), Vector2(-776.0, -282.0)]:
		d.serp(["ot_a", "ot_c", "ot_kuru", "ot_b", "cali", "gelincik"], q.x, q.y, 12.0, 52, 0.8)
	d.serp(["esya_tas_a", "esya_tas_b", "esya_tas_d", "esya_tas_e"], -800.0, -279.0, 22.0, 40, 0.8)
