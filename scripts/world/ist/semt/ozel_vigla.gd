extends RefCounted
## Vigla: odun ve kömür iskelesi. Sur dibinde tomruk, kereste ve yarma odun istifleri, siyah kömür yığınları, yüklü eşekler; yokuşta ahşap evler.
## Buradaki debbağ avlusu dönem hatasıydı (halic_yahudi): çizimi kalkar, teknelerin yeri istiflerin, evlerin kutuları yeni evlerin içinde kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Vigla"
const PARCA := ["koy_ahsap", "koy_samanlik", "ev_50_sira", "ev_9_sira", "ev_13_sira", "ev_55_sira", "ev_56_sira", "yol_toprak25_a", "yol_ara25_a", "yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_araba_a", "esya_komur_a", "esya_is_a",
	"esya_kiris_a", "esya_cuval_a", "su_yalak_a", "bag_kuru60_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["halic_yahudi"]
const DN := 184.83          # eski çerçevenin deniz yönü


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1120)
	_yol(d)
	_odun(d)
	_komur(d)
	_evler(d)
	d.bitir(ebeveyn)


static func _yol(d: Diz) -> void:
	d.sokak([Vector2(-446, -368.5), Vector2(-428, -363.6), Vector2(-404, -363.4), Vector2(-386, -361), Vector2(-370, -362)], "toprak", {"serit": 2, "seyrek": 0.02})
	d.sokak([Vector2(-452, -354), Vector2(-438, -345.5), Vector2(-414, -341.5), Vector2(-392, -341), Vector2(-370, -344)], "ara", {"serit": 2, "seyrek": 0.05})
	d.sokak([Vector2(-414.4, -361), Vector2(-414.4, -343)], "basamak", {"serit": 1})
	d.sokak([Vector2(-414.4, -340), Vector2(-413.6, -322), Vector2(-398.0, -317.4)], "basamak", {"serit": 1})


## Aşağı avlu: tomruk istifleri, kereste, yarma odun duvarları, kızak ve araba
static func _odun(d: Diz) -> void:
	d.meydan(-409.0, -369.6, 30.0, 7.5, 0.0, {"parca": "yol_toprak25_a", "seyrek": 0.1})
	for q: Array in [["s2_tomruk_istif", -427.6, -370.6, 84.0], ["s2_tomruk_istif", -420.2, -371.4, 92.0], ["s2_kereste", -412.4, -371.0, 0.0], ["s2_kereste", -406.6, -371.2, 4.0], ["s2_tomruk_istif", -399.2, -368.4, 96.0],
			["s2_odun_istif", -423.6, -359.2, 180.0], ["s2_odun_istif", -419.8, -359.0, 182.0], ["s2_odun_istif", -427.6, -359.6, 176.0], ["s2_odun_istif", -409.0, -359.4, 180.0], ["s2_odun_istif", -405.2, -359.2, 178.0],
			["s2_odun_istif", -401.4, -359.0, 182.0], ["s2_odun_istif", -423.4, -356.6, 0.0], ["s2_odun_istif", -419.6, -356.4, 2.0], ["s2_odun_istif", -407.0, -356.4, 0.0], ["s2_odun_istif", -389.6, -371.6, 90.0], ["s2_odun_istif", -391.6, -371.4, 90.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true, "carp": "ekle"})
	for q: Array in [[-416.4, -367.4, 70.0], [-415.6, -366.8, 100.0], [-403.0, -366.6, 82.0]]:
		d.koy("s2_tomruk", q[0], q[1], q[2], {"egik": true, "olcek": 0.9})
	d.koy("esya_araba_a", -396.8, -364.6, 100.0, {"carp": "ekle"})
	d.koy("s2_tezgah_kuru", -411.4, -366.2, 250.0, {"egik": true})
	for q: Array in [["esya_kiris_a", -409.0, -368.2, 30.0], ["esya_kiris_b", -408.2, -367.8, 60.0], ["esya_kiris_a", -424.0, -367.0, 100.0], ["esya_tahta_b", -414.2, -368.6, 0.0], ["esya_tahta_a", -405.4, -367.6, 40.0], ["esya_kiris_b", -418.6, -361.6, 80.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true})
	d.koy("su_yalak_a", -399.0, -371.8, 0.0, {"carp": "ekle"})
	d.koy("koy_samanlik", -384.4, -369.0, 200.0, {"carp": "ekle"})
	d.hayvan("esek", -398.0, -366.2, 100.0, "dur")
	d.hayvan("esek", -411.6, -362.4, 260.0, "dur", 1)
	d.hayvan("esek", -424.6, -363.4, 80.0, "dur", 2)
	d.hayvan("okuz", -421.0, -366.2, 95.0, "dur")
	d.hayvan("kopek", -405.6, -365.0, 30.0, "yat")


## Yukarı avlu: üç kömür yığını, isli toprak, küfe ve çuvallar
static func _komur(d: Diz) -> void:
	for q: Array in [[-433.4, -353.6, 0.0], [-426.2, -350.6, 70.0], [-404.4, -350.4, 140.0], [-396.6, -351.8, 20.0]]:
		d.koy("s2_komur", q[0], q[1], q[2], {"egik": true, "carp": "ekle", "ton": 0.2})
	for q: Vector2 in [Vector2(-430.0, -350.4), Vector2(-429.4, -355.4), Vector2(-423.0, -352.4), Vector2(-400.6, -349.4), Vector2(-401.0, -353.6), Vector2(-407.4, -353.0), Vector2(-393.4, -350.0)]:
		d.koy("esya_is_" + ["a", "b", "c"][d.r.randi() % 3], q.x, q.y, d.r.randf() * 360.0, {"egik": true, "dy": 0.05, "olcek": 1.5, "golge": false})
		d.koy("esya_komur_" + ["a", "b", "c", "d"][d.r.randi() % 4], q.x + 0.6, q.y + 0.4, d.r.randf() * 360.0, {"egik": true, "dy": 0.04, "golge": false})
	for q: Array in [["esya_cuval_a", -430.4, -352.4], ["esya_cuval_b", -429.6, -352.0], ["esya_cuval_c", -430.0, -351.4], ["esya_sepet_b", -423.4, -350.4], ["esya_sepet_a", -422.8, -351.0], ["esya_cuval_b", -401.2, -351.6], ["esya_cuval_a", -400.6, -352.2],
			["esya_cuval_c", -400.8, -350.8], ["esya_sepet_b", -407.6, -350.6], ["esya_sepet_b", -393.6, -352.6]]:
		d.koy(q[0], q[1], q[2], d.r.randf() * 360.0)
	d.koy("s2_yuk_c", -392.0, -354.4, 30.0, {"egik": true, "carp": "ekle"})
	d.duvar([Vector2(-436.6, -349.4), Vector2(-430.0, -347.8), Vector2(-419.0, -346.4)], ["bag_kuru60_a", "bag_kuru60_b"], 6.0)
	d.hayvan("esek", -399.0, -347.4, 90.0, "dur", 1)


## Eski ev kutularının üstü ve yokuştaki ahşap evler
static func _evler(d: Diz) -> void:
	for q: Array in [["ev_50_sira", -437.4, -311.6, DN], ["ev_9_sira", -432.4, -311.4, DN], ["ev_55_sira", -408.4, -312.0, DN], ["ev_13_sira", -402.4, -311.4, DN], ["ev_56_sira", -393.6, -306.6, DN], ["ev_50_sira", -388.0, -307.2, DN],
			["ev_50_sira", -380.6, -310.4, DN + 180.0],
			["koy_ahsap", -440.0, -337.0, DN - 14.0], ["koy_ahsap", -430.0, -334.6, DN - 6.0], ["ev_9_sira", -422.6, -334.0, DN], ["koy_ahsap", -404.4, -334.4, DN], ["ev_13_sira", -396.8, -334.0, DN + 3.0],
			["koy_ahsap", -444.0, -323.6, 95.0], ["ev_56_sira", -423.6, -314.8, DN], ["ev_9_sira", -418.8, -314.0, DN], ["koy_ahsap", -432.0, -323.4, DN], ["ev_50_sira", -422.4, -324.2, 95.0]]:
		if String(q[0]).begins_with("koy_"):
			d.koy(q[0], q[1], q[2], q[3], {"otur": "orta", "dy": 0.45, "carp": "ekle"})
			var e: Dictionary = Diz.Kit.ek(q[0])
			d.temel(Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), Vector3(q[1], d.h(q[1], q[2]) + 0.45, q[2])), Vector2(e["alt"][0] + 0.35, e["alt"][2] + 0.35), Vector2(e["ust"][0] - 0.35, e["ust"][2] - 0.35))
		else:
			d.ev(q[0], q[1], q[2], q[3], {"carp": Kiyi.uste() if float(q[2]) > -313.0 else "ekle"})
	# eski dış merdivenlerin üstü: evlerin kışlık odunu
	for q: Array in [[-405.0, -319.0, DN], [-404.9, -317.8, DN], [-397.9, -305.0, 95.0]]:
		d.koy("s2_odun_istif", q[0], q[1], q[2], {"olcek": 0.95, "carp": Kiyi.uste(), "otur": "orta"})
	for q: Array in [["incir", -414.8, -331.0], ["dut", -386.0, -334.0], ["cinar", -388.0, -347.0], ["incir", -447.4, -331.0], ["nar", -411.0, -316.0], ["zeytin", -428.0, -304.6], ["servi", -399.4, -326.4], ["dut", -438.8, -326.0]]:
		d.bitki(q[0], q[1], q[2], {"olcek": 0.6 if q[0] == "cinar" else 1.0})
	for q: Array in [[-440.0, -330.0, 6.0, 18], [-400.0, -326.0, 7.0, 24], [-425.0, -329.0, 5.0, 14], [-385.0, -326.0, 6.0, 14], [-436.0, -362.0, 4.0, 8], [-390.0, -356.0, 5.0, 12]]:
		d.serp(["ot_a", "ot_kuru", "ot_b", "ot_c", "cali", "papatya"], q[0], q[1], q[2], q[3], 0.9)
	d.suru("tavuk", -426.0, -339.0, 2.0, 5)
	d.suru("keci", -396.0, -325.0, 3.0, 3, 120.0)
