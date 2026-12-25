extends RefCounted
## Kapıdan çıkıp Osmanlı hatlarına varan yolun iki yanı (Bölüm 8y, siperle pazar arası): dinlenen asker ateşleri, silah
## çatmaları, erzak ve odun yığınları, yatan öküzler, ilk çadır sırası. Çıplak kahverengi düzlüktü.
## Yol (x −6…6) ve Hasan'ın yürüdüğü çizgi boş kalır.

const Pisir := preload("res://scripts/npc/hayvan_pisir.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const OvaYolu := preload("res://scripts/level/ova_yolu.gd")


## gy: Callable(x, z) -> float (bölümün zemini)
static func kur(p: Node3D, gy: Callable) -> void:
	if not Mutfak.acik():
		return
	var kok := Node3D.new()
	kok.name = "OrdugahOnu"
	p.add_child(kok)
	var yer := func(x: float, z: float, h := 0.0) -> Vector3: return Vector3(x, float(gy.call(x, z)) + h, z)
	# Siperden pazara giden yolun kendisi: iç içe üç araba izi, ateş ve çadırlara sapan patikalar (yol hiç belli değildi, düzlük
	# tek parça koyu topraktı)
	for y: Array in [[[-1.9, 104.5], [-1.2, 113.0], [-2.1, 124.0], [-1.5, 136.0], [-2.3, 146.0]],
			[[1.5, 104.0], [2.2, 112.0], [1.0, 122.0], [2.0, 133.0], [1.6, 146.5]],
			[[0.4, 104.5], [-0.3, 116.0], [0.9, 128.0], [-0.4, 139.0], [0.2, 147.0]],
			[[1.8, 110.0], [5.0, 114.6], [9.6, 116.4], [15.2, 115.6]],
			[[-1.4, 117.5], [-5.0, 120.6], [-9.0, 121.2], [-15.5, 118.0]],
			[[1.6, 124.0], [6.0, 127.0], [9.4, 127.4], [15.0, 131.0]]]:
		var pts: Array = y.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
		OvaYolu.iz(kok, pts, gy, 80 + int(absf(float((y[0] as Array)[0])) * 10.0) + y.size())
	# Ateş başları: sağda siperin hemen ardında, solda pazara yakın (açık yönleri yola bakar)
	for a: Array in [[10.2, 113.4, PI, 81, 3], [-11.0, 123.6, 0.15, 84, 2]]:
		var at: Vector3 = yer.call(a[0], a[1])
		var ocak := Node3D.new()
		ocak.position = at
		kok.add_child(ocak)
		Mutfak.yer_ocagi(ocak, 0.42, a[3])
		Mutfak.kati(kok, Vector3(0.9, 0.5, 0.9), at + Vector3(0, 0.25, 0))
		Mutfak.ates_basi(kok, at, a[2], a[3], a[4], gy)
	# Silah çatmaları: bölüğün önünde sıra
	for i in 3:
		Mutfak.catma(kok, yer.call(7.6 + i * 1.75, 118.2 + i * 0.35), 3 + i * 2)
	for i in 2:
		Mutfak.catma(kok, yer.call(-7.7 - i * 1.8, 112.6 + i * 0.5), 4 + i * 3)
	# Erzak: sandık, fıçı, küfe, testi (solda siperin ardı)
	var e0: Vector3 = yer.call(-11.2, 108.6)
	for s: Array in [[0.0, 0.0, 1.0, 12.0], [1.18, 0.15, 0.85, -9.0], [0.45, 0.95, 0.8, 34.0]]:
		var q: Vector3 = yer.call(e0.x + s[0], e0.z + s[1])
		Mutfak.sandik(kok, q, Vector3(1.0, 0.52, 0.6) * float(s[2]), s[3])
		Mutfak.kati(kok, Vector3(1.0, 0.52, 0.6) * float(s[2]), q + Vector3(0, 0.26 * float(s[2]), 0), s[3])
	Mutfak.fici(kok, yer.call(-12.4, 109.4), 20.0, 0.92)
	Mutfak.fici(kok, yer.call(-12.5, 110.3), 75.0, 0.84)
	Mutfak.esya(kok, "esya_sepet", yer.call(-9.3, 109.3), Vector3(0.5, 0.38, 0.5), 25.0)
	Mutfak.esya(kok, "esya/el/esya_testi", yer.call(-9.0, 108.6), Vector3(0.24, 0.4, 0.24), 70.0)
	# Odun istifi, su fıçısı, saman (sağda, aşçının önü)
	var od := Node3D.new()
	od.name = "OdunIstifi"
	od.position = yer.call(11.8, 125.4)
	od.rotation_degrees.y = 78.0
	kok.add_child(od)
	Mutfak.odun_istifi(od, Vector3(1.9, 0.78, 0.8), 81)
	Mutfak.kati(od, Vector3(1.9, 0.78, 0.85), Vector3(0, 0.39, 0))
	Mutfak.su_ficisi(kok, yer.call(10.6, 128.4), 0.42, 0.95)
	GModel.koy(kok, "saman_yigini2", yer.call(12.2, 121.4, -0.05), 40.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.6}))
	# Koşumu çözülmüş iki öküz yatar (toplar öküzle çekilir)
	for i in 2:
		var o := MeshInstance3D.new()
		o.name = "Yatan_Okuz"
		o.mesh = Pisir.ag("okuz", 1.38, "yat", 0)
		o.material_override = Pisir.malzeme("okuz")
		o.position = yer.call(12.0 - i * 0.9, 107.6 + i * 1.9)
		o.rotation.y = [-1.9, -1.35][i]
		o.visibility_range_end = 90.0
		kok.add_child(o)
		Mutfak.kati(kok, Vector3(0.9, 1.0, 2.0), (o.position as Vector3) + Vector3(0, 0.5, 0), rad_to_deg(o.rotation.y))
	# Siperle ordugâh arasındaki ilk çadır sırası (yolun duvarının ardında)
	if GModel.acik() and GModel.var_mi("asker_cadiri2"):
		var hd := GModel.gercek_hedef("asker_cadiri2", {"on": "+x", "kat": "kumas"})
		var xs: Array = []
		for i in 6:
			var sx := -1.0 if i % 2 == 0 else 1.0
			var q: Vector3 = yer.call(sx * (18.6 + 1.7 * fposmod(i * 0.43, 1.0)), 108.0 + (i / 2) * 7.2 + (1.6 if i % 2 else 0.0), -0.05)
			xs.append(Transform3D(Basis(Vector3.UP, (0.0 if sx < 0.0 else PI) + 0.35 * sin(i * 2.1)).scaled(Vector3.ONE * (0.94 + 0.14 * fposmod(i * 0.37, 1.0))), q))
		# ikisi eskimiş, boz bez (altısı da aynı ak çadırdı)
		GModel.coklu(kok, "asker_cadiri2", hd, [xs[0], xs[3], xs[4], xs[5]], false)
		var eski := hd.duplicate()
		eski["ton"] = Color(0.80, 0.73, 0.60)
		GModel.coklu(kok, "asker_cadiri2", eski, [xs[1], xs[2]], false)
		cadir_katisi(kok, xs)
	_yolu_ac()


## GModel.coklu ile kurulan asker çadırlarının çarpışması (Night.tent'in silindiri): ilk sıraların içinden yürünüyordu
static func cadir_katisi(kok: Node3D, xs: Array, r := 1.8) -> void:
	var b := StaticBody3D.new()
	b.name = "CadirKati"
	b.set_meta("no_climb", true)
	for xf: Transform3D in xs:
		var u := xf.basis.get_scale().x
		var sh := CylinderShape3D.new()
		sh.radius = r * u
		sh.height = 2.7
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = xf.origin + Vector3(0, 1.35, 0)
		b.add_child(cs)
	kok.add_child(b)


## Uzak yaşam katmanının çadırları yolun ortasına düşmesin (biri tam yolun üstündeydi)
static func _yolu_ac() -> void:
	if IstBaglama.dunya == null or not is_instance_valid(IstBaglama.dunya):
		return
	for h in IstBaglama.dunya.find_children("IstHayat", "", true, false):
		var k: Variant = h.get("K")
		if k is Dictionary and (k as Dictionary).has("cadir"):
			var s: int = k["cadir"].bosalt(func(x: float, z: float) -> bool: return IstBaglama.yerel_icinde(Rect2(-23.0, 36.0, 46.0, 118.0), x, z))
			print("ORDUGAH_ONU yoldan kaldirilan cadir=%d" % s)
			h.call("yenile_hepsi")
