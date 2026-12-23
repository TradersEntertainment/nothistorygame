extends RefCounted
## Platea: fıçıcılar düzlüğü. Bir uçtan bir uca fıçı, çıta kulesi, çember askısı, yarım fıçılar; surun dışında uzun, düz ahşap kıyı ve fıçı yükleyen tekne.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Platea"
const PARCA := ["ev_31_dukkan", "ev_32_dukkan", "ev_22_dukkan", "ev_50_sira", "koy_samanlik", "galata_vinc", "galata_tekne", "galata_kayik", "yol_toprak25_a", "yol_ara25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_araba_a", "esya_komur_a", "esya_tahta_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1830)
	_avlu(d)
	_kiyi(d)
	d.sokaklar(-660.0, -640.0, 46.0, "ara", {"seyrek": 0.05})
	d.bitir(ebeveyn)


static func _avlu(d: Diz) -> void:
	d.meydan(-677.0, -643.6, 36.0, 15.0, 0.0, {"parca": "yol_toprak25_a", "seyrek": 0.06})
	for q: Array in [["ev_32_dukkan", -696.0, -647.4, 90.0], ["ev_31_dukkan", -696.0, -640.6, 90.0], ["ev_22_dukkan", -660.6, -640.0, 270.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	d.koy("koy_samanlik", -684.6, -649.8, 0.0, {"carp": "ekle"})
	d.koy("koy_samanlik", -678.6, -650.0, 0.0, {"carp": "ekle"})
	for q: Array in [["s2_yuk_a", -689.4, -645.4, 90.0], ["s2_fici_yatik", -689.0, -640.8, 95.0], ["s2_yuk_a", -668.6, -648.6, 0.0], ["s2_fici_yatik", -665.0, -648.2, 5.0], ["s2_yuk_a", -671.8, -636.4, 180.0], ["s2_fici_yatik", -667.6, -636.0, 185.0], ["s2_kereste", -673.4, -650.4, 0.0],
			["s2_cita_kule", -686.0, -643.8, 10.0], ["s2_cita_kule", -684.4, -642.4, 30.0], ["s2_cita_kule", -682.6, -644.0, 5.0], ["s2_cita_kule", -674.6, -646.6, 20.0], ["s2_cita_kule", -672.8, -645.8, 50.0], ["s2_cita_kule", -665.4, -643.6, 15.0], ["s2_cita_kule", -664.6, -641.8, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true, "carp": "ekle"})
	for q: Array in [["s2_cember_aski", -681.6, -647.0, 0.0], ["s2_cember_aski", -676.8, -638.4, 180.0], ["s2_fici_yarim", -680.0, -644.6, 0.0], ["s2_fici_yarim", -678.6, -643.4, 0.0], ["s2_fici_yarim", -670.4, -642.0, 0.0], ["s2_fici_yarim", -669.0, -643.2, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3])
	for i in 34:                                    # biten fıçılar: sıra sıra dizili
		var q := Vector2(-687.6 + 0.78 * (i % 7), -637.2 + 0.76 * (i / 7)) if i < 21 else Vector2(-675.4 + 0.76 * (i % 5), -641.4 + 0.76 * ((i - 21) / 5))
		d.koy("s2_fici" if i % 5 != 3 else "s2_fici_kucuk", q.x + d.r.randf_range(-0.06, 0.06), q.y + d.r.randf_range(-0.06, 0.06), d.r.randf() * 360.0)
	for q: Array in [[-680.0, -644.6], [-670.4, -642.0]]:           # fıçının içindeki kor: çıtayı büker
		d.koy("esya_komur_d", q[0], q[1], 30.0, {"dy": 0.03, "golge": false})
	d.serp(["esya_tahta_a", "esya_tahta_b", "esya_tahta_a", "esya_teker_yatik"], -677.0, -643.0, 9.0, 16, 1.2)
	d.koy("esya_araba_a", -662.4, -634.2, 260.0, {"carp": "ekle"})
	d.koy("s2_tezgah_kuru", -688.4, -648.6, 30.0, {"egik": true})
	d.hayvan("okuz", -665.0, -633.8, 260.0, "dur")
	d.hayvan("esek", -684.4, -640.0, 20.0, "dur", 1)
	d.hayvan("kopek", -676.0, -635.8, 90.0, "yat")
	for q: Array in [["dut", -690.6, -650.6], ["incir", -661.6, -649.0], ["cinar", -676.0, -618.0], ["servi", -664.0, -612.0]]:
		d.bitki(q[0], q[1], q[2], {"olcek": 0.7 if q[0] == "cinar" else 1.0})
	d.serp(["ot_a", "ot_b", "ot_kuru", "papatya"], -672.0, -615.0, 9.0, 30, 0.9)
	d.serp(["ot_a", "ot_b", "ot_kuru"], -640.0, -676.0, 6.0, 20, 0.8)


## Surun dışında düz ahşap kıyı: iki sıra iskele dilimi, vinç, fıçı sıraları, tekne
static func _kiyi(d: Diz) -> void:
	var c := Kiyi.Cer.new(Vector2(-624.6, -669.5), deg_to_rad(96.2 - 180.0))
	for i in 6:
		for k in 2:
			var p := c.p(-24.0 + 6.0 * i, -9.4 + 4.0 * k)
			d.koy("s2_iskele", p.x, p.y, c.yon(180.0), {"y": 0.0, "carp": "ekle", "su": true, "kimlik": "Platea_iskele"})
	var v := c.p(-8.0, -6.2)
	d.koy("galata_vinc", v.x, v.y, c.yon(180.0), {"y": 0.49, "carp": "ekle", "su": true, "kimlik": "Platea_iskele"})
	for q: Array in [["s2_yuk_a", -13.0, -4.6, 0.0], ["s2_yuk_a", -16.4, -4.6, 0.0], ["s2_fici_yatik", -20.0, -5.0, 90.0], ["s2_fici_yatik", 0.4, -4.8, 0.0], ["s2_kereste", 3.4, -5.4, 90.0]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, c.yon(q[3]), {"y": 0.49, "carp": "ekle", "su": true, "kimlik": "Platea_iskele"})
	for i in 14:
		var p := c.p(-4.6 + 0.76 * (i % 7), -3.4 - 0.76 * (i / 7)) if i < 7 else c.p(-22.6 + 0.76 * (i % 7), -2.6)
		d.koy("s2_fici", p.x, p.y, 40.0 * i, {"y": 0.49})
	var t := c.p(-12.0, -12.6)
	d.koy("galata_tekne", t.x, t.y, c.yon(90.0), {"y": 0.0})
	for q: Array in [[2.6, -11.4, 88.0], [6.4, -13.6, 70.0]]:
		var p := c.p(q[0], q[1])
		d.koy("galata_kayik", p.x, p.y, c.yon(q[2]), {"y": 0.02})
	for q: Array in [["s2_halat", -5.4, -8.2], ["s2_halat", -18.4, -8.4], ["esya_sepet_a", 1.6, -7.8]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, 0.0, {"y": 0.49})
	var h := c.p(-2.0, -6.8)
	d.hayvan("esek", h.x, h.y, c.yon(200.0), "dur")
