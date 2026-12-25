extends Node
## Geçici (yeni İstanbul 2): değişen kurucular başsız kurulur; betik hatası ve ölçü

func _ready() -> void:
	await get_tree().process_frame
	IstSehir.v2 = true
	var E := load("res://scripts/world/ist/sehir_eser.gd")
	var yh := func(x: float, z: float) -> float: return 0.02 * x + 0.3 * sin(z * 0.05)
	for lod in 3:
		var n := _y("eser%d" % lod)
		E.meydan(n, lod, 55.0, 50.0)
		E.aya_cevre(n, lod, yh, [[Vector2(0, 90), 30.0]])
		E.manastir(n, lod, 22.0, 24.0, 5)
		E.palace(n, lod, true)
		_say(n)
	IstOrdugah.tarih = 424
	var tek := {}
	for it: Dictionary in IstOrdugah.plan():
		var tip := String(it.get("tur2", it["id"])).get_slice("_", 0)
		if tek.get(tip, 0) >= 1 or tip in ["kizak"]:
			continue
		tek[tip] = int(tek.get(tip, 0)) + 1
		for lod in 2:
			var n := _y("%s_l%d" % [it["id"], lod])
			var t0 := Time.get_ticks_msec()
			IstOrdugah.uret(it, n, lod)
			_say(n, " ms=%d" % (Time.get_ticks_msec() - t0))
	for id: String in IstKiliseler.IDS + ["harap_kilise"]:
		for lod in 3:
			var n := _y("%s_l%d" % [id, lod])
			IstKiliseler._run(id, n, 1.0, lod)
			if lod == 0:
				_say(n)
	for t: String in IstGemilerMesh.TIPLER:
		var n := _y("gemi_" + t)
		IstGemiler.build_gemi(n, t, "venedik", 1.0, 0)
		_say(n)
	var p: Dictionary = IstCati.plan()
	print("OLC cati parca=%d sahip=%d rota=%d" % [(p["parca"] as Array).size(), (p["sahip"] as Array).size(), IstCati.rotalar().size()])
	IstCati.red_ad = {"Ds0": true}
	print("OLC cati Ds0 yok: rota=%d" % IstCati.rotalar().size())
	get_tree().quit()


func _y(ad: String) -> Node3D:
	var n := Node3D.new()
	n.name = ad
	add_child(n)
	return n


func _say(n: Node3D, ek := "") -> void:
	var ag := 0
	var uc := 0
	var sk := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		ag += 1
		var m := (c as MeshInstance3D).mesh
		if m != null:
			uc += m.get_faces().size() / 3
	for c in n.find_children("*", "CollisionShape3D", true, false):
		sk += 1
	print("OLC %s ag=%d ucgen=%d sekil=%d%s" % [n.name, ag, uc, sk, ek])
	n.free()
