extends RefCounted
## SAKLANMA YERLERİ: dönemine uygun tahta sıra, saman yüklü kağnı ve nöbetçi çadırı kurar (yalnız model ve çarpışma; kural yer_kurali.gd'de).
## Arayüz (static): bank(ust, yer, aci) / saman_arabasi(ust, yer, aci) -> {"tur", "yer", "yon", "goz", "giris", "dugum"} (dünya koordinatı);
##   nobetci_cadiri(ust, yer, aci) -> {"dugum", "on", "arka"} (on: kapının önü, arka: yakalananın salındığı yer). aci derece; ön yüz +z.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Tel := preload("res://scripts/level/talim_model.gd")
const SAMAN_UST := 1.39          # kağnıdaki samanın tepesi (m, yerden)
const ORTA := 0.15               # yükün ortası (kasanın önü boş kalıyor, saman arkadan taşıyordu)
const YUK := [[Vector3(0.03, 0.7, -0.34), 6.0, Vector2(1.42, 1.5)], [Vector3(-0.03, 0.7, 0.42), 174.0, Vector2(1.4, 1.48)],
	[Vector3(-0.02, 0.87, -0.42), 95.0, Vector2(1.3, 1.22)], [Vector3(0.03, 0.88, 0.47), 262.0, Vector2(1.28, 1.2)],
	[Vector3(0.0, 1.05, -0.45), 30.0, Vector2(0.92, 0.95)], [Vector3(0.0, 1.05, 0.5), 200.0, Vector2(0.9, 0.93)]]


static func _kok(ust: Node3D, ad: String, yer: Vector3, aci: float) -> Node3D:
	var k := Node3D.new()
	k.name = ad
	ust.add_child(k)
	k.position = yer
	k.rotation_degrees.y = aci
	return k


static func bank(ust: Node3D, yer: Vector3, aci := 0.0) -> Dictionary:
	var k := _kok(ust, "SaklanBank", yer, aci)
	var d := Dressing.new(int(absf(yer.x * 7.0 + yer.z * 13.0)) + 3)
	d.at(Vector3.ZERO, 0.0)
	d.bench(Vector3.ZERO)
	d.build(k)
	var b := k.global_transform
	return {"tur": "bank", "yer": b * Vector3(0, 0, 0.42), "yon": b.basis.z.normalized(), "goz": 0.0, "giris": b * Vector3(0, 0, 1.1), "dugum": k}


static func saman_arabasi(ust: Node3D, yer: Vector3, aci := 0.0) -> Dictionary:
	var k := _kok(ust, "SaklanSaman", yer, aci)
	if GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85})) == null:
		Props.model(k, "cart", Vector3.ZERO, 0.0, 1.0)
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(yer.x * 31.0 + yer.z * 17.0)) + 11
	# Yük: kasayı dolduran iki alt küme, üstünde ortası çukur iki küme (Tolga aralarında, yalnız gözleri samanın üstünde).
	# Eskiden iki küçük tümsekti: arkasına kimse saklanamazdı
	for s: Array in YUK:
		GModel.koy(k, "saman_yigini2", (s[0] as Vector3) + Vector3(0, 0, ORTA), s[1], {"ayak": s[2], "boy": 2.0, "kat": "bitki"})
	var l: Array = []
	for i in 150:      # iki kümenin yüzünden çıkan saplar (kökleri samanın içinde: YUK'un ağından ölçüldü)
		var a := r.randf() * TAU
		var e := r.randf_range(0.05, 1.15)
		var n := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
		# Saplar yığının yüzüne yatık, aşağı sarkar; tepedekiler kısa (dik dururken uzaktan diken gibi görünüyordu)
		var yat := n.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-0.4, 0.4), r.randf_range(-1, 1))).normalized()
		l.append([Vector3(n.x * 0.42, 0.68 + n.y * 0.62, ORTA + (0.5 if i % 2 else -0.46) + n.z * 0.42), n * r.randf_range(0.25, 0.6) + yat + Vector3(0, -0.25 * cos(e), 0), r.randf_range(0.12, 0.26) * lerpf(1.0, 0.6, n.y)])
	for i in 26:      # yere dökülenler
		l.append([Vector3(r.randf_range(-1.2, 1.2), 0.012, r.randf_range(-1.5, 1.4)), Vector3(r.randf_range(-1, 1), 0.06, r.randf_range(-1, 1)), r.randf_range(0.12, 0.26)])
	Tel.teller(k, l, r, "SamanTel")
	Mutfak.kati(k, Vector3(1.75, 1.5, 2.1), Vector3(0, 0.75, 0))
	Mutfak.kati(k, Vector3(0.3, 0.8, 1.7), Vector3(0, 0.4, 1.85))
	var b := k.global_transform
	return {"tur": "saman", "yer": b * Vector3(0, 0.5, 0.05 + ORTA), "yon": -b.basis.z.normalized(), "goz": SAMAN_UST + 0.08 - 0.5, "giris": b * Vector3(1.55, 0, 0), "dugum": k}


static func nobetci_cadiri(ust: Node3D, yer: Vector3, aci := 0.0) -> Dictionary:
	var k := _kok(ust, "NobetciCadiri", yer, aci)
	if GModel.koy(k, "asker_cadiri2", Vector3.ZERO, 0.0, GModel.gercek_hedef("asker_cadiri2", {"on": "+x", "yaw": 180.0, "kat": "kumas"})) != null:
		Mutfak.kati(k, Vector3(3.0, 2.2, 3.0), Vector3(0, 1.1, 0))
	return {"dugum": k, "on": k.global_transform * Vector3(0, 0, 3.4), "arka": k.global_transform * Vector3(0, 0, -3.4)}
