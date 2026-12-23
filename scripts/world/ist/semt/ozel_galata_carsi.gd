extends RefCounted
## Galata çarşısı: haç sütunlu taş meydan, kemerli açık loca, renkli tenteli tezgâhlar, bakımlı İtalyan cepheleri, tek çınar.
## San Domenico ile Palazzo Comune'nin yamaca oyulu tabanlarına istinat duvarları ve taş merdivenler.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const GIZLE := ["meydan_11", "meydan_12", "meydan_13", "meydan_15", "meydan_16", "meydan_18"]          # eski turuncu kuyu ve çeşmeler: yerlerine kit kuyusu
const SEMT := "Galata (Pera)"
const PARCA := ["galata_loca", "galata_meydan", "galata_doseme", "galata_sokak", "galata_pazar_a", "galata_pazar_b", "galata_istinat", "galata_istinat_b", "galata_merdiven", "galata_duvar", "ceneviz_evi_a", "ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d",
	"carsi_tente24_a", "carsi_tezgah20_b", "cinar_a", "su_kuyu_b", "su_kuyu_c", "yol_ara25_a", "yol_yokus25_a", "yol_avlu25", "galata_yuk_a", "galata_yuk_b", "kiyi_dip31_a"]
const EV := ["ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d", "ceneviz_evi_a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 53)
	_meydan(d)
	_sokak(d)
	_tabanlar(d)
	d.bitir(ebeveyn)


static func _meydan(d: Diz) -> void:
	d.koy("galata_meydan", -143.0, -587.5, 0.0, {"egik": true, "dy": 0.1, "carp": "ekle"})
	for q: Array in [[-160.5, -588.5, 8.0], [-126.0, -588.5, 0.0], [-142.0, -578.6, 0.0], [-129.6, -578.6, 0.0], [-154.4, -578.8, 0.0], [-143.0, -596.6, 0.0], [-131.0, -595.4, 0.0]]:
		d.koy("galata_doseme", q[0], q[1], q[2], {"egik": true, "dy": 0.09})
	d.koy("galata_loca", -133.0, -601.2, 0.0, {"otur": "max", "dy": 0.05, "carp": "ekle"})
	# doğu kenarı: bakımlı cepheler batıya bakar; kuzeybatıda bir ev San Michele'nin yanında
	d.ev("ceneviz_evi_b", -113.6, -583.2, 270.0)
	d.ev("ceneviz_evi_a", -113.4, -590.2, 270.0)
	d.ev("ceneviz_evi_d", -112.8, -597.4, 262.0)
	d.ev("ceneviz_evi_c", -161.5, -602.0, 90.0)
	for q: Array in [["a", -152.0, -582.0, 0.0], ["b", -147.4, -582.4, 4.0], ["a", -137.0, -582.2, -3.0], ["b", -132.4, -582.0, 2.0], ["a", -127.6, -589.0, 92.0], ["b", -127.4, -593.4, 86.0], ["b", -156.0, -588.0, 268.0]]:
		d.koy("galata_pazar_" + q[0], q[1], q[2], q[3], {"carp": "ekle", "ton": 0.2 + 0.6 * d.r.randf()})
	for q: Array in [["galata_yuk_a", -123.0, -582.0, 40.0], ["galata_yuk_b", -140.6, -600.0, 90.0], ["galata_yuk_b", -157.6, -583.0, 10.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true})
	for q: Array in [["c", -197.6, -553.9, 17.0], ["b", -183.9, -598.3, 107.0], ["c", -215.1, -585.4, 17.0], ["b", -155.3, -600.5, 17.0], ["c", -145.7, -631.5, 107.0], ["b", -143.2, -577.9, 107.0]]:
		d.koy("su_kuyu_" + q[0], q[1], q[2], q[3])
	d.bitki("cinar", -153.2, -592.6, {"olcek": 0.72})


static func _sokak(d: Diz) -> void:
	d.sokak([Vector2(-162.0, -575.0), Vector2(-141.0, -574.8), Vector2(-127.1, -574.0)], "ara")
	d.sokak([Vector2(-183.9, -621.3), Vector2(-180.4, -610.8), Vector2(-175.2, -600.1), Vector2(-170.0, -589.4), Vector2(-166.4, -578.8), Vector2(-165.6, -568.4), Vector2(-167.9, -558.3)], "ara")
	d.sokak([Vector2(-133.5, -607.0), Vector2(-145.3, -599.6), Vector2(-162.2, -587.2)], "ara", {"serit": 1})


## Yamaca oyulu iki taban: çukurun kenarında istinat duvarı, kuzeyde iki kat; köşede iki kol taş merdiven
static func _tabanlar(d: Diz) -> void:
	_istinat(d, [Vector2(-201.0, -592.4), Vector2(-178.2, -592.4)], 9.0, 0.0)
	_istinat(d, [Vector2(-178.0, -592.0), Vector2(-178.0, -563.0)], 9.0, 270.0)
	_istinat(d, [Vector2(-158.6, -569.6), Vector2(-139.0, -569.6)], 9.8, 0.0)
	_istinat(d, [Vector2(-139.0, -569.4), Vector2(-139.0, -556.0)], 9.8, 270.0)
	_istinat(d, [Vector2(-158.6, -569.4), Vector2(-158.6, -562.5)], 9.8, 90.0)


## Çizgi boyunca yüzü `don` yönüne bakan duvar; dışarıdaki toprağın kotuna dek 3,6 m'lik katlar, her kat 0,5 m geride
static func _istinat(d: Diz, P: Array, y0: float, don: float) -> void:
	var a: Vector2 = P[0]
	var b: Vector2 = P[1]
	var n := maxi(1, roundi(a.distance_to(b) / 6.0))
	var arka := Vector2(-sin(deg_to_rad(don)), -cos(deg_to_rad(don)))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var ust := -INF
		for u: float in [0.05, 0.5, 0.95]:
			var q := a.lerp(b, (i + u) / n) + arka * 3.0
			ust = maxf(ust, d.h(q.x, q.y))
		var kat := 0
		var y := y0 - 0.3
		while y < ust - 0.4 and kat < 3:
			var boy := minf(3.67, ust + 0.55 - y)
			d.koy("galata_istinat" if (i + kat) % 3 != 1 else "galata_istinat_b", p.x + arka.x * 0.5 * kat, p.y + arka.y * 0.5 * kat, don,
				{"y": y, "olcek": Vector3(a.distance_to(b) / n / 6.0, maxf(boy, 1.2) / 3.67, 1.0), "ton": 0.45})
			y += boy - 0.02
			kat += 1
