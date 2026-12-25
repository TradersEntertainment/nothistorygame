extends RefCounted
## SAKLANMA YERLERİ: dönemine uygun tahta sıra, saman yüklü kağnı ve nöbetçi çadırı kurar (yalnız model ve çarpışma; kural yer_kurali.gd'de).
## Arayüz (static): bank(ust, yer, aci) / saman_arabasi(ust, yer, aci) -> {"tur", "yer", "yon", "goz", "giris", "dugum"} (dünya koordinatı);
##   nobetci_cadiri(ust, yer, aci) -> {"dugum", "on"} (on: kapının 2,6 m önü). aci derece; ön yüz +z.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Tel := preload("res://scripts/level/talim_model.gd")
const SAMAN_UST := 1.58          # kağnıdaki samanın tepesi (m, yerden)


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
	# Yük: ortası çukur iki küme (Tolga aralarına girer), kasanın dışına az taşar
	for s: Array in [[Vector3(0.05, 0.62, -0.42), 8.0, Vector2(1.75, 1.35), 0.92], [Vector3(-0.06, 0.6, 0.5), 172.0, Vector2(1.7, 1.3), 0.86]]:
		GModel.koy(k, "saman_yigini2", s[0], s[1], {"ayak": s[2], "boy": s[3], "kat": "saman"})
	var l: Array = []
	for i in 90:
		var a := r.randf() * TAU
		var u := r.randf_range(0.55, 0.95)
		var y := r.randf_range(0.82, 1.42)
		l.append([Vector3(cos(a) * u * 0.8, y, sin(a) * u), Vector3(cos(a), r.randf_range(-0.1, 1.1), sin(a)), r.randf_range(0.14, 0.34)])
	for i in 26:      # yere dökülenler
		l.append([Vector3(r.randf_range(-1.2, 1.2), 0.012, r.randf_range(-1.5, 1.4)), Vector3(r.randf_range(-1, 1), 0.06, r.randf_range(-1, 1)), r.randf_range(0.12, 0.26)])
	Tel.teller(k, l, r, "SamanTel")
	Mutfak.kati(k, Vector3(1.75, 1.35, 2.1), Vector3(0, 0.675, 0))
	Mutfak.kati(k, Vector3(0.3, 0.8, 1.7), Vector3(0, 0.4, 1.85))
	var b := k.global_transform
	return {"tur": "saman", "yer": b * Vector3(0, 0.5, 0.05), "yon": -b.basis.z.normalized(), "goz": SAMAN_UST + 0.1 - 0.5, "giris": b * Vector3(1.55, 0, 0), "dugum": k}


static func nobetci_cadiri(ust: Node3D, yer: Vector3, aci := 0.0) -> Dictionary:
	var k := _kok(ust, "NobetciCadiri", yer, aci)
	if GModel.koy(k, "asker_cadiri2", Vector3.ZERO, 0.0, GModel.gercek_hedef("asker_cadiri2", {"on": "+x", "yaw": 180.0, "kat": "kumas"})) != null:
		Mutfak.kati(k, Vector3(3.0, 2.2, 3.0), Vector3(0, 1.1, 0))
	return {"dugum": k, "on": k.global_transform * Vector3(0, 0, 3.4)}
