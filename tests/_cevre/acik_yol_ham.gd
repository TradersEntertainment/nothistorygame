extends Node
## Yol ağının ham verisi: iki dünyanın arazi, su, şehir planı, ordugâh ve kapı verisini tek dosyaya döker
## (D:/oyun_gecici/mini_yol/veri/ham.bin). Ağı bundan scripts/acikdunya/yol_pisir.gd üretir (saf mantık, mini projede).
## Koşu: bash arac/bassiz.sh res://tests/_cevre/acik_yol_ham.tscn
var _g: FileAccess
var _ham := {}


func _yaz(s: String) -> void:
	_g.store_line("%d %s" % [Time.get_ticks_msec(), s])
	_g.flush()


func _izgara(x0: float, z0: float, nx: int, nz: int, g: float, fn: Callable) -> Dictionary:
	var satir: Array = []
	satir.resize(nz)
	var id := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var su := PackedByteArray()
		var h := PackedFloat32Array()
		su.resize(nx)
		h.resize(nx)
		for i in nx:
			var r: Vector2 = fn.call(x0 + (i + 0.5) * g, z0 + (j + 0.5) * g)
			su[i] = int(r.x)
			h[i] = r.y
		satir[j] = [su, h], nz)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var su := PackedByteArray()
	var h := PackedFloat32Array()
	for s: Array in satir:
		su.append_array(s[0])
		h.append_array(s[1])
	return {"x0": x0, "z0": z0, "nx": nx, "nz": nz, "g": g, "tur": su, "h": h}


func _ready() -> void:
	_g = FileAccess.open("D:/oyun_gecici/mini_yol/ham.txt", FileAccess.WRITE)
	_yaz("hazir")
	# ---- eski dünya: 0 kara, 1 su, 2 şehrin içi
	World1453.ground_h(0.0, 200.0)
	World1453.ground_h(-300.0, -300.0)
	World1453.ground_h(-1100.0, -900.0)
	World1453.ground_h(-560.0, -1480.0)
	var e := {}
	e["izgara"] = _izgara(-1650.0, -2300.0, 600, 800, 4.0, func(x: float, z: float) -> Vector2:
		if World1453.is_water(x, z):
			return Vector2(1, -4)
		if World1453.in_city(x, z):
			return Vector2(2, 0)
		return Vector2(0, World1453.ground_h(x, z)))
	_yaz("eski izgara")
	var kiyi := PackedVector2Array()
	for i in 110:
		var z := -320.0 - i * 12.5
		kiyi.append(Vector2(Landmarks1453.shore_xw(z, World1453.SEA_Y, func(x: float, zz: float) -> float:
			return HornWorld.east_surf(x, zz) if zz < -700.0 else SiegeField.city_surf(x, zz)), z))
	e["kiyi"] = kiyi
	e["gaps"] = SiegeField.GAPS
	e["land_gates"] = World1453.LAND_GATES
	e["horn_gates"] = World1453.HORN_GATE_Z
	e["marmara_gates"] = World1453.MARMARA_GATES
	e["yer"] = {}
	for k: String in World1453.LANDMARKS:
		e["yer"][k] = World1453.LANDMARKS[k]
	e["bolge"] = {}
	for k: String in World1453.REGIONS:
		e["bolge"][k] = World1453.region(k).origin
	e["slip"] = World1453.SLIP_TOP
	var g := CityPlan.graph()
	_yaz("plan")
	e["plan"] = {"p": CityPlan._p, "e": CityPlan._e, "w": CityPlan._w, "k": CityPlan._k}
	var ev: Array = []
	for h in CityPlan._houses:
		ev.append(h.duplicate())
	e["ev"] = ev
	e["ayak"] = Landmarks1453.footprints()
	e["cadir"] = _cadirlar()
	e["galata_ev"] = _galata()
	_ham["eski"] = e
	_kaydet()
	_yaz("eski bitti dugum=%d ev=%d" % [CityPlan._p.size(), ev.size()])
	# ---- v2: 0 kara, 1 su, 2 şehrin içi, 3 Galata'nın içi
	var v := {}
	IstGeo.h(0.0, 0.0)
	v["izgara"] = _izgara(-2700.0, -2700.0, 880, 800, 5.0, func(x: float, z: float) -> Vector2:
		var h := IstGeo.h(x, z)
		if IstGeo.sehir_ici(x, z):
			return Vector2(2, h)
		if IstGeo.galata_ici(x, z):
			return Vector2(3, h)
		return Vector2(1 if IstGeo.su(x, z) else 0, h))
	_yaz("v2 izgara")
	v["hat"] = {}
	for ad: String in ["kara_suru", "marmara_suru", "halic_suru", "galata_suru", "blakherna_suru", "zincir"]:
		v["hat"][ad] = IstGeo.yol(ad)
	v["kiyi"] = {}
	for ad: String in ["yarimada", "galata", "anadolu", "trakya"]:
		v["kiyi"][ad] = IstGeo.kiyi(ad)
	v["yerler"] = []
	for y: Dictionary in IstGeo.yerler():
		v["yerler"].append([y["ad"], y["tur"], Vector2(y["w"].x, y["w"].z)])
	v["koy"] = []
	for k: Array in IstGeo.KOYLER:
		v["koy"].append([k[0], IstGeo.w2((k[1] as Vector2).x, (k[1] as Vector2).y), float(k[2]) * IstGeo.S])
	v["plan"] = []
	for it: Dictionary in IstOrdugah.plan():
		v["plan"].append({"kind": it["kind"], "id": it["id"], "pos": it["pos"], "yaw": it["yaw"], "r": it["r"], "olcu": it["olcu"], "args": it["args"]})
	_ham["v2"] = v
	_kaydet()
	_yaz("bitti")
	get_tree().quit()


## SiegeField._camp'in çadırları (Scenery.camp ile aynı rastgele sıra): [x, z, yarıçap]
func _cadirlar() -> PackedVector3Array:
	var out := PackedVector3Array()
	var E := SiegeField.EXT
	var avoid := [Rect2(-E - 50.0, -100.0, E * 2.0 + 100.0, 252.0), Rect2(-20.0, 430.0, 100.0, 100.0)]
	var ab: Array = []
	for m: Mesh in [Scenery.tent_mesh(Color.WHITE), Scenery.tall_tent_mesh(Color.WHITE), Scenery.ridge_tent_mesh(Color.WHITE)]:
		ab.append(maxf(m.get_aabb().size.x, m.get_aabb().size.z) * 0.5)
	_yaz("cadir yaricap %s" % [ab])
	for c: Array in [[Vector3(0, 0, 380), 0.0, 280.0, 1100, 14531], [Vector3(-420, 0, 360), 0.0, 230.0, 480, 14532], [Vector3(420, 0, 360), 0.0, 230.0, 480, 14533],
			[Vector3(0, 0, 420), 60.0, 300.0, 900, 24531], [Vector3(-430, 0, 380), 30.0, 240.0, 450, 24532], [Vector3(430, 0, 380), 30.0, 240.0, 450, 24533]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = c[4]
		var tries := 0
		var placed := 0
		var gs := [0, 0, 0, 0]
		while placed < int(c[3]) and tries < int(c[3]) * 8:
			tries += 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(float(c[1]) * float(c[1]), float(c[2]) * float(c[2])))
			var p: Vector3 = (c[0] as Vector3) + Vector3(sin(a) * r, 0, cos(a) * r)
			if Scenery._blocked(p, avoid):
				continue
			var s := rng.randf_range(1.5, 3.0)
			var g := rng.randi() % 4
			rng.randf()
			rng.randf_range(0.9, 1.1)
			rng.randi()
			placed += 1
			var k: int = (int(gs[g]) * 7 + g) % 5
			gs[g] = int(gs[g]) + 1
			out.append(Vector3(p.x, p.z, s * float(ab[0 if k < 3 else (1 if k == 3 else 2)])))
	return out


## GalataView.build'in evleri (HornWorld'ün verdiği ölçülerle, aynı rastgele sıra): [x, z]
func _galata() -> PackedVector2Array:
	var gc: Vector3 = World1453.LANDMARKS["galata_center"]
	var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
	var hl := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var placed := 0
	var tries := 0
	while placed < 240 and tries < 3000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 150.0 * 0.95
		var q := Vector2(gc.x + cos(a) * r, gc.z + sin(a) * r)
		if HornWorld.north_surf(q.x, q.y) < -1.0 or q.distance_to(Vector2(tw.x, tw.z)) < 7.0:
			continue
		for k in 3:
			rng.randf()
		rng.randf_range(-12, 12)
		rng.randf()
		rng.randi()
		var near := false
		for o in hl:
			near = near or o.distance_to(q) < 11.0
		for k in rng.randi_range(1, 3):
			rng.randf(); rng.randf(); rng.randf(); rng.randf()
		if not near:
			hl.append(q)
		placed += 1
	return hl


func _kaydet() -> void:
	var fa := FileAccess.open_compressed("D:/oyun_gecici/mini_yol/veri/ham.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	fa.store_var(_ham)
	fa.close()
