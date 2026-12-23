extends RefCounted
## Aetios sarnıcı: uzun, derin gömülü dikdörtgen (gövdesi kuzeybati_semt.gd); beş sıra tuğla beş sıra taş duvar, bir yanı çökük; dipte bostan tarhları, su birikintisi,
## kamış ve otlak, koyunlar; duvardan sarkan incir. Eski çizim gizlenir, çarpışması kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const M := preload("res://scripts/world/ist/semt/s2_manastir.gd")
const SEMT := "Aetios"
const PARCA := ["kiyi_dip31_a", "kiyi_ust31", "bostan_tarh60_lahana", "bostan_tarh60_marul", "bostan_tarh60_sogan", "bostan_tarh60_kara", "bostan_tarh60_bakla", "bostan_dolap", "bostan_ark60_duz", "incir_a",
	"bostan_kulube", "bostan_korkuluk", "bag_kuru60_yikik", "yol_ara25_a"]
const GIZLE := ["aetios"]
const C := Vector2(-1197.0, -658.0)
const DON := -100.0
const Y := 20.26
const K := 0.45


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 43)
	var P := func(x: float, z: float) -> Vector2: return M.w(C, DON, x, z)
	var L := 244.0 * K * 0.5 + 0.9
	var W := 85.0 * K * 0.5 + 0.9
	var q := {"carp": "yok", "y": Y}
	for s: float in [-1.0, 1.0]:
		d.tas_duvar([P.call(-L - 0.9, s * W), P.call(L + 0.9, s * W)], 4.05, 1.8, q)
		d.tas_duvar([P.call(s * L, -W), P.call(s * L, W)], 4.05, 1.8, q)
	# bostan: tarhlar iki yanda, ortada ark ve patika
	var T := ["bostan_tarh60_lahana", "bostan_tarh60_marul", "bostan_tarh60_sogan", "bostan_tarh60_bakla", "bostan_tarh60_kara", "bostan_tarh60_dikili"]
	for i in 13:
		for k in 4:
			var x := -44.0 + i * 6.4
			var z: float = [-14.6, -8.2, 5.0, 11.4][k]
			if (i == 4 and k < 2) or (i > 10 and k > 1) or (i == 0 and k == 3):
				continue
			var p: Vector2 = P.call(x, z)
			d.koy(T[(i * 5 + k * 2) % 6], p.x, p.y, DON + 90.0 * ((i + k) % 2), {"y": Y + 0.02})
	for i in 14:
		var p: Vector2 = P.call(-45.0 + i * 6.0, -3.4)
		d.koy("bostan_ark60_duz", p.x, p.y, DON, {"y": Y})
	d.sokak([P.call(-51.0, 0.6), P.call(0.0, 0.9), P.call(50.0, 0.6)], "toprak", {"serit": 1})
	var a: Vector2 = P.call(-18.4, -11.4)
	d.koy("bostan_dolap", a.x, a.y, DON, {"y": Y, "carp": "ekle"})
	a = P.call(40.0, 12.5)
	d.koy("bostan_kulube", a.x, a.y, DON + 180.0, {"y": Y, "carp": "ekle"})
	for v: Vector2 in [Vector2(-6.0, 5.0), Vector2(20.0, -14.0)]:
		a = P.call(v.x, v.y)
		d.koy("bostan_korkuluk", a.x, a.y, DON + 40.0, {"y": Y})
	# duvar dibinde incir ve nar, çökük köşede moloz; otlakta koyun
	for i in 9:
		a = P.call(-48.0 + i * 12.0, (17.2 if i % 2 == 0 else -17.2))
		d.bitki("incir" if i % 3 != 1 else "nar", a.x, a.y, {"olcek": 0.9})
	for v: Array in [[46.5, -14.0, 20.0], [42.0, -16.0, 70.0], [48.0, -10.0, 100.0]]:
		a = P.call(v[0], v[1])
		d.koy("bag_kuru60_yikik", a.x, a.y, DON + v[2], {"carp": "ekle", "kimlik": "Aetios_moloz"})
	a = P.call(33.0, 8.0)
	d.suru("koyun", a.x, a.y, 5.5, 10, 200.0)
	d.serp(["ot_a", "ot_d", "ot_b", "papatya"], a.x, a.y, 9.0, 60, 0.8)
	a = P.call(46.0, -4.0)
	d.serp(["ot_d", "ot_b", "ot_a"], a.x, a.y, 5.0, 40, 0.5)
	# çevresi: kuru duvar, seyrek ağaç
	d.sokaklar(C.x, C.y, 95.0, "ara", {"seyrek": 0.08})
	for v: Vector2 in [Vector2(-1163.0, -650.0), Vector2(-1156.0, -668.0), Vector2(-1160.0, -683.0), Vector2(-1150.0, -676.0)]:
		d.bitki("zeytin", v.x, v.y)
	d.duvar([Vector2(-1149.6, -682.0), Vector2(-1146.0, -678.0), Vector2(-1143.0, -662.0)], ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik"], 6.0, {"carp": "ekle"})
	d.bitir(ebeveyn)
