extends RefCounted
## Manastır çevresi: bugünkü avlunun (kuzeybati_kilise.gd kalıbı) görünmez duvar, hücre ve yemekhane kutularını yeni dille giydirir; ek katı koymaz.
## Yerel eksen eserin kendisi: +z batıdaki ana kapı, −z doğudaki küçük kapı. c: eserin yeri (x, z), don: derece, y: avlunun kotu.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const PARCA := ["kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "yol_avlu25", "servi_a", "asma_a", "ot_a_a", "papatya_a", "esya_kup_a", "esya_kup_b"]


static func w(c: Vector2, don: float, x: float, z: float) -> Vector2:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var p := b * Vector3(x, 0, z)
	return c + Vector2(p.x, p.z)


## o: en (duvarın yarı eni), hx [iç, dış] (hücre kutusunun x aralığı), hucre [parçalar], yemek [parça], ton, asma (bool), servi [[x, z]…], kapi (yarı açıklık)
static func kur(d: Diz, c: Vector2, don: float, y: float, o := {}) -> void:
	var en := float(o.get("en", 23.0))
	var P := func(x: float, z: float) -> Vector2: return w(c, don, x, z)
	var q := {"carp": "yok", "y": y}
	for s: float in [-1.0, 1.0]:
		d.tas_duvar([P.call(s * en, -24.0), P.call(s * en, 24.0)], 3.6, 0.8, q)
		d.tas_duvar([P.call(s * 2.3, 24.0), P.call(s * en, 24.0)], 3.6, 0.8, q)
		d.tas_duvar([P.call(s * 1.8, -24.0), P.call(s * en, -24.0)], 3.6, 0.8, q)
		d.tas_duvar([P.call(s * 2.3, 23.1), P.call(s * 2.3, 24.9)], 5.0, 1.06, q)
	var hx: Array = o.get("hx", [18.4, 22.6])
	var L: Array = o.get("hucre", ["ev_50_sira", "ev_13_sira"])
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var ad: String = L[i % L.size()]
			var e := Diz.Kit.ek(ad)
			var g := float(e["ust"][0]) - float(e["alt"][0])
			var p: Vector2 = P.call(s * (float(hx[0]) + float(hx[1])) * 0.5, -20.0 + (i + 0.5) * 38.0 / 6.0)
			d.koy(ad, p.x, p.y, don - s * 90.0, {"y": y, "olcek": Vector3(38.0 / 6.0 / (g - 0.05), 0.86, 0.56), "ton": float(o.get("ton", 0.5)) + 0.05 * (i % 3)})
	for i in 4:
		var p: Vector2 = P.call(-12.6 + (i + 0.5) * 6.3, -20.6)
		d.koy(String(o.get("yemek", "ev_13_sira")), p.x, p.y, don, {"y": y, "olcek": Vector3(1.22, 1.15, 0.72), "ton": float(o.get("ton", 0.5))})
	# avlu: kapıdan kiliseye geniş yol, hücrelerin önünde şerit
	var a: Vector2 = P.call(0.0, 17.0)
	d.meydan(a.x, a.y, 9.0, 13.0, don, {"seyrek": 0.08})
	for s: float in [-1.0, 1.0]:
		var b: Vector2 = P.call(s * 14.2, 0.0)
		d.meydan(b.x, b.y, 38.0, 5.0, don + 90.0, {"seyrek": float(o.get("seyrek", 0.3))})
	for v: Array in o.get("servi", [[13.0, 20.5], [-13.0, 20.5], [14.4, -15.0]]):
		var p: Vector2 = P.call(v[0], v[1])
		d.bitki("servi", p.x, p.y)
	if o.get("asma", true):
		var p: Vector2 = P.call(-15.2, 6.5)
		d.bitki("asma", p.x, p.y, {"don": don + 90.0})
	for s: float in [-1.0, 1.0]:
		var p: Vector2 = P.call(s * 12.0, 15.5)
		d.serp(["ot_a", "ot_c", "papatya", "ot_b"], p.x, p.y, 7.0, 22, 0.7)
		p = P.call(s * 16.3, 9.0)
		d.koy("esya_kup_" + ("a" if s > 0 else "b"), p.x, p.y, 30.0)
