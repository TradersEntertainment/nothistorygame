extends RefCounted
## Vefa ve Bozdoğan eteği: mahallenin üstünden geçen su kemeri; nemli moloz evler, yosunlu taş, yalak başında çamaşır, incir ve sarmaşık;
## küçük Vefa kilisesi, kitap ve mum satan birkaç tezgâh. Yeni evler boş arsadadır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Vefa"
const PARCA := ["kilise_hac", "ev_9_sira", "ev_50_sira", "ev_55_sira", "ev_13_sira", "ev_31_dukkan", "ev_44_sira", "su_yalak_a", "su_cesme_b", "carsi_asili_mum", "carsi_tezgah20_c", "carsi_tente24_b", "sarmasik_a", "incir_a",
	"yol_ara25_a", "yol_avlu25", "esya_bez_mavi", "carsi_asili_kumas", "koy_agsirik"]
const GIZLE := ["vefa"]
const EV := {"carp": "ekle"}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 67)
	d.sokaklar(-555.0, -310.0, 58.0, "ara", {"seyrek": 0.04})
	d.koy("kilise_hac", -549.0, -308.6, 270.0, {"olcek": 0.74})
	d.meydan(-549.9, -308.0, 26.0, 24.0, 0.0, {"seyrek": 0.14, "delik": 6.6})
	for v: Vector2 in [Vector2(-561.5, -300.5), Vector2(-538.5, -319.5), Vector2(-539.0, -298.5)]:
		d.bitki("incir", v.x, v.y)
	d.bitki("servi", -560.0, -318.5)
	# kemerin eteği: ayaklara yaslanmış evler, yalak, çeşme
	# kemer ekseni: z = -288 + (x + 640) * 0,2927; kuzey yüzü n yönüne bakar
	var n := Vector2(0.281, -0.96)
	var e := func(x: float, uz: float) -> Vector2: return Vector2(x, -288.0 + (x + 640.0) * 0.2927) + n * uz
	for q: Array in [["ev_50_sira", -582.6, 5.7], ["ev_9_sira", -577.2, 6.1], ["ev_13_sira", -560.6, 6.6]]:
		var p: Vector2 = e.call(q[1], q[2])
		d.ev(q[0], p.x, p.y, 163.7, EV)
	for q: Array in [["su_cesme_b", -571.0, 2.0], ["su_yalak_a", -568.0, 2.6], ["su_yalak_a", -573.6, 2.6]]:
		var p: Vector2 = e.call(q[1], q[2])
		d.koy(q[0], p.x, p.y, 163.7, EV)
	for i in 6:
		var p: Vector2 = e.call(-574.0 + i * 1.05, 6.4)
		d.koy("carsi_asili_kumas", p.x, p.y, 163.7, {"dy": 2.1, "ton": 0.1 + 0.15 * i})
	for x: float in [-574.7, -568.0]:
		var p: Vector2 = e.call(x, 6.4)
		d.koy("koy_agsirik", p.x, p.y, 73.7, {"olcek": Vector3(0.25, 1.05, 1.0)})
	for x: float in [-579.5, -566.0, -586.5]:
		var p: Vector2 = e.call(x, 1.6)
		d.koy("sarmasik_a", p.x, p.y, 163.7)
	d.serp(["esya_sepet_a", "esya_bez_mavi", "esya_kup_b", "esya_bez_kirmizi"], -571.0, -273.0, 2.4, 8, 0.8)
	# kitapçı ve mumcu: kilisenin karşısında
	for q: Array in [[-566.6, -304.0, 90.0], [-566.6, -307.2, 90.0], [-566.6, -310.4, 90.0]]:
		d.koy("carsi_tente24_b", q[0], q[1], q[2])
		d.koy("carsi_tezgah20_c", q[0] + 0.3, q[1], q[2])
		for k in 5:
			d.koy("carsi_asili_mum", q[0] + 1.3, q[1] - 0.95 + k * 0.47, q[2], {"dy": 2.12})
	d.tas_duvar([Vector2(-567.2, -302.0), Vector2(-567.2, -312.4)], 2.8, 0.5, {"carp": "ekle"})
	for v: Array in [[-566.8, -302.6, 90.0], [-566.8, -312.0, 90.0]]:
		d.koy("sarmasik_a", v[0], v[1], v[2])
	d.serp(["ot_a", "ot_c", "ot_b"], -556.0, -296.0, 9.0, 40, 0.7)
	d.serp(["ot_a", "ot_c", "ot_b", "papatya"], -545.0, -322.0, 7.0, 26, 0.7)
	d.bitir(ebeveyn)
