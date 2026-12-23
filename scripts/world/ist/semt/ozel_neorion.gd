extends RefCounted
## Neorion: surun önünde kumla dolmuş eski tersane limanı. Üç gözlü gemi evinin ikisi ayakta, harap mermer dalgakıran, kumda kalafatçı, kamış.
## Ardında, surun içinde terk edilmiş Ceneviz mahallesi: çatısız ambarlar (içinde büyümüş incir), kırık haçlı arma, moloz, bez barınakta mülteciler.
## Eski katılar yerinde: dalgakıran, kemer ayakları (halic_neorion), iki ambarın duvarları (halic_ceneviz).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const G := preload("res://scripts/world/ist/semt/s2_galata.gd")
const SEMT := "Neorion"
const KUM := "Neorion_kum"            # kum tabanının katıları ve üstündeki gemi evi tek yapı sayılır
const PARCA := ["neorion_gemi_evi", "ceneviz_ambar_yikik", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek", "galata_sur_dilim", "galata_sur_kule", "kiyi_camur60", "kiyi_gomulu60", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "kiyi_baba_b", "galata_tekne", "galata_kayik",
	"incir_a", "sarmasik_a", "ot_d_a", "cali_a", "ev_9_sira", "ev_13_sira", "ceneviz_evi_c", "ceneviz_evi_d", "uskudar_ek_b", "enkaz_ara19_a", "bag_kuru60_yikik", "yol_toprak25_a", "yol_ara25_a", "su_kuyu_c", "kiyi_dip31_a", "dut_a"]
const GIZLE := ["halic_neorion", "halic_ceneviz"]
## Yerel çerçeveler: liman (eserin kendi yeri, −z deniz, k 0,46: w 30, d 25,5), sur (halic_suru_128, +z deniz, +x batı), Ceneviz (−z deniz)
const LIMAN := [-152.791, -310.054, -0.4638]
const SUR := [-175.122, -307.807, 2.6778]
const CEN := [-133.548, -233.777, -0.312]


static func _p(c: Array, x: float, z: float) -> Vector2:
	var b := Basis(Vector3.UP, c[2])
	var w: Vector3 = b * Vector3(x, 0, z)
	return Vector2(c[0] + w.x, c[1] + w.z)


static func _koy(d: Diz, c: Array, ad: String, x: float, z: float, don := 0.0, o := {}) -> void:
	var p := _p(c, x, z)
	d.koy(ad, p.x, p.y, rad_to_deg(c[2]) + don, o)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	G.hazirla_liman()
	var d := Diz.new(SEMT, 131)
	_dalgakiran(d)
	_kumsal(d)
	_mahalle(d)
	d.bitir(ebeveyn)


static func _dalgakiran(d: Diz) -> void:
	# doğu kolu: iki yüzü sırt sırta rıhtım dilimi; ortası çökmüş
	for i in 9:
		var z := -26.0 + i * 5.6
		var yok := i in [4]
		for s: float in [-1.0, 1.0]:
			if yok and s < 0.0:
				continue
			_koy(d, LIMAN, "kiyi_rihtim60_" + ["c", "d"][(i + int(s > 0)) % 2], 31.8 + s * 1.9, z, 90.0 * s, {"y": -0.02 - (0.35 if i in [3, 5] else 0.0), "olcek": Vector3(5.7 / 6.0, 1, 0.40), "ton": 0.6})
	# kuzey kolu: ağzı açık; doğu yarısı ayakta, batısı yarı gömülü
	for i in 11:
		var x := 28.0 - i * 5.8
		if i in [6, 7]:
			continue
		var gom := i > 7
		_koy(d, LIMAN, "kiyi_gomulu60" if gom else "kiyi_rihtim60_" + ["d", "c"][i % 2], x, -25.6 if gom else -28.4, 180.0, {"y": -0.12 - 0.12 * (i % 3), "olcek": Vector3(1.0, 1, 0.5), "ton": 0.6})
		if not gom:
			_koy(d, LIMAN, "kiyi_rihtim60_" + ["c", "d"][i % 2], x, -25.2, 0.0, {"y": -0.05, "olcek": Vector3(1.0, 1, 0.4), "ton": 0.6})
	for i in 3:                                               # gemi evlerinden kalan üç göz (P17), eski kemer ayaklarının tam üstünde; doğuya doğru batmış
		_koy(d, LIMAN, "neorion_gemi_evi", -21.2 + i * 21.2, -27.0, 0.0, {"y": -0.6 * i})
	for q: Array in [[31.8, 6.0, 0.3], [31.6, -14.0, 1.2], [18.0, -27.0, 0.2]]:
		_koy(d, LIMAN, "kiyi_baba_b", q[0], q[1], 0.0, {"y": 0.38, "olcek": 1.3})


## Sur çerçevesinde kuma oturan parça (y: kumun üstü)
static func _kum(d: Diz, ad: String, x: float, z: float, don := 0.0, o := {}) -> void:
	o["y"] = G.kum_y(x, z) + float(o.get("dy", -0.03))
	o.erase("dy")
	_koy(d, SUR, ad, x, z, don, o)


static func _kumsal(d: Diz) -> void:
	# surun rıhtımı önünde kum: gemi evinin doğusunda kalafat yeri, kıyısı girintili, ucu suya eğimli
	_koy(d, SUR, "gs_kumsal", 0.0, 0.0, 0.0, {"y": 0.0})
	if Diz.Bayrak.arsa_acik():
		var b := Basis(Vector3.UP, SUR[2])
		for q: Array in [[-37.0, 11.0, 14.0, 12.0], [-27.0, 12.0, 8.0, 14.0], [-13.0, 13.0, 20.0, 16.0], [0.5, 9.0, 7.0, 8.0]]:
			var p := _p(SUR, q[0], q[1])
			d.govde.append({"id": KUM, "su": true, "xf": Transform3D(b, Vector3(p.x, -0.6 + 0.4, p.y)), "boy": Vector3(q[2], 1.2, q[3])})
	_koy(d, SUR, "gs_gemi_evi", -12.0, 20.6, 0.0, {"y": 0.35, "carp": "ekle", "su": true, "kimlik": KUM})
	_koy(d, SUR, "galata_tekne", -18.9, 14.4, 0.0, {"y": 1.45})
	# kalafat yeri
	_kum(d, "gs_kaburga", -32.5, 14.6, 78.0, {"carp": "ekle", "su": true, "kimlik": KUM})
	_kum(d, "gs_kazan", -27.2, 10.4, 40.0, {"carp": "ekle", "su": true, "kimlik": KUM})
	_kum(d, "gs_capa", -26.4, 17.6, 25.0)
	_kum(d, "s2_tomruk_istif", -36.0, 9.0, 88.0, {"carp": "ekle", "su": true, "kimlik": KUM})
	_kum(d, "s2_kereste", -29.4, 8.6, 5.0)
	_kum(d, "s2_fici", -26.0, 9.2)
	_kum(d, "s2_fici_kucuk", -28.6, 11.4)
	_kum(d, "s2_fici", -25.3, 9.6, 60.0)
	_kum(d, "s2_halat", -28.0, 12.6)
	_kum(d, "s2_ag_kuru", -36.0, 18.6, 10.0)
	_kum(d, "galata_kayik", -29.6, 18.9, 165.0, {"dy": 0.12})
	_kum(d, "galata_kayik", 1.8, 9.6, 200.0, {"dy": 0.12})
	for q: Array in [[-39.5, 17.0, 26], [-24.4, 20.6, 18], [1.0, 13.0, 18], [-34.0, 21.6, 10]]:       # kamış öbekleri: sığ suda, kum kenarında
		for i in q[2]:
			var a: float = d.r.randf() * TAU
			var u: float = sqrt(d.r.randf()) * 2.2
			var x: float = q[0] + cos(a) * u * 1.5
			var z: float = q[1] + sin(a) * u
			_koy(d, SUR, ["ot_d_a", "ot_b_a"][i % 2], x, z, d.r.randf() * 360.0, {"y": maxf(G.kum_y(x, z), -0.5) - 0.05, "olcek": Vector3(1.3, d.r.randf_range(2.6, 4.2), 1.3)})
	for i in 22:
		var x := d.r.randf_range(-41, 3)
		var z := d.r.randf_range(6.5, 13)
		if x > -23.0 and x < -1.0:
			continue
		_kum(d, ["ot_kuru_a", "ot_a_a", "ot_d_a"][i % 3], x, z)


static func _mahalle(d: Diz) -> void:
	for i in 2:
		var x := -22.0 + i * 44.0
		var z := 16.0 + i * 3.0
		_koy(d, CEN, "ceneviz_ambar_yikik", x, z, 0.0, {"y": 3.77})
		_koy(d, CEN, ["incir_a", "dut_a"][i], x - 4.0, z + 0.6, 70.0 * i, {"y": 3.9, "olcek": 1.15})
		_koy(d, CEN, "sarmasik_a", x + 5.4, z - 5.0, 180.0, {"y": 3.7})
		_koy(d, CEN, "sarmasik_a", x - 9.2, z + 1.0, 270.0, {"y": 3.7, "olcek": 1.2})
		for k in 9:
			var p := _p(CEN, x + d.r.randf_range(-8, 8), z - 4.8 - d.r.randf() * 4.0)
			d.koy(["enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c"][k % 3] if k < 4 else "ot_d_a", p.x, p.y, d.r.randf() * 360.0, {"egik": true})
	# yol: sur kapısından yukarı, iki ambarın arasından geçer
	var yol: Array = [Vector2(-121.5, -266.0), Vector2(-129.0, -252.0), Vector2(-138.0, -240.0), Vector2(-141.0, -226.0), Vector2(-146.0, -212.0), Vector2(-156.0, -203.0)]
	var n0 := d.dizim.size()
	d.sokak(yol, "ara", {"seyrek": 0.18})            # arsanın kendi yolu: şehir sokağı değil, S1 döşemez
	for i in range(n0, d.dizim.size()):              # derz toprağı zeminin altında kalır: yalnız taşlar görünür
		d.dizim[i][1] = Transform3D(d.dizim[i][1].basis, d.dizim[i][1].origin - Vector3(0, 0.05, 0))
	# ayakta kalan evler: gevşek üç küme, araları bahçe ve yıkıntı
	for q: Array in [["ceneviz_evi_c", -119.0, -252.5, 285.0], ["ev_13_sira", -111.8, -245.2, 300.0], ["ceneviz_evi_d", -127.6, -236.8, 285.0], ["ev_9_sira", -126.0, -229.0, 280.0],
			["ev_13_sira", -148.6, -246.4, 125.0], ["ceneviz_evi_c", -155.8, -251.0, 140.0], ["ev_9_sira", -134.6, -209.6, 255.0], ["ceneviz_evi_d", -153.6, -211.0, 60.0], ["ev_13_sira", -104.5, -231.0, 190.0], ["ev_9_sira", -98.6, -230.0, 185.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	for q: Array in [[-131.0, -221.0, 200.0, 0.55], [-108.0, -219.0, 170.0, 0.6], [-144.5, -257.0, 150.0, 0.5]]:
		d.koy("ceneviz_ambar_yikik", q[0], q[1], q[2], {"olcek": q[3], "carp": "yok", "otur": "min", "dy": 0.3})
	d.duvar([Vector2(-111.0, -240.5), Vector2(-104.0, -238.6), Vector2(-97.5, -238.0)], ["bag_kuru60_yikik", "bag_kuru60_a"], 6.0)
	d.duvar([Vector2(-157.6, -236.4), Vector2(-154.4, -229.8)], ["bag_kuru60_yikik"], 6.0)
	# mülteciler: bez barınaklar, ocak, kuyu
	for q: Array in [["gs_cadir_a", -147.4, -231.4, 40.0], ["gs_cadir_b", -151.4, -236.6, 95.0], ["uskudar_ek_b", -112.0, -216.4, 200.0], ["gs_cadir_b", -121.6, -219.4, 160.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"carp": "ekle", "otur": "min"})
	for q: Array in [["gs_kazan", -148.6, -235.6, 0.0, 0.62], ["su_kuyu_c", -134.0, -231.6, 90.0, 1.0], ["esya_kup_b", -145.6, -229.6, 0.0, 1.0], ["esya_sepet_a", -149.4, -233.4, 0.0, 1.0], ["esya_cuval_a", -150.2, -233.0, 40.0, 1.0], ["esya_bez_mavi", -146.6, -234.2, 10.0, 1.2], ["s2_fici", -122.6, -221.8, 0.0, 1.0],
			["esya_kup_a", -120.0, -222.4, 0.0, 1.0], ["esya_araba_a", -138.6, -233.0, 25.0, 1.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"olcek": q[4], "otur": "min"})
	for q: Array in [["incir", -112.0, -256.0], ["incir", -140.5, -249.5], ["dut", -103.0, -214.0], ["zeytin", -127.0, -213.0], ["incir", -158.5, -240.0], ["erik", -101.0, -243.0], ["incir", -119.0, -231.0]]:
		d.bitki(q[0], q[1], q[2])
	for q: Array in [[-110.0, -226.0, 7.0, 18], [-130.0, -216.0, 6.0, 14], [-146.0, -222.0, 5.0, 12], [-118.0, -240.0, 5.0, 12], [-104.0, -248.0, 6.0, 12]]:
		d.serp(["ot_d", "ot_a", "ot_kuru", "ot_b", "cali", "papatya"], q[0], q[1], q[2], q[3], 1.0)
	d.suru("keci", -108.0, -227.0, 4.0, 3, 30.0)
	# surun önünde, suda: çürük iskele kazıkları
	for q: Array in [[-116.6, -289.0, 158.0], [-111.4, -300.0, 160.0]]:
		d.koy("gs_kazik", q[0], q[1], q[2], {"y": 0.0})
