extends Node3D
## Eski dünya şeridi (kod_22) kurucularının başsız denemesi: hepsi üç katmanda kurulur; ağıl ve esir çitinin kapısı ışınla ölçülür.
## bassiz.sh res://tests/_cevre/ed_kur.tscn



func _yap(ad: String, x: float, f: Callable) -> Node3D:
	var n := Node3D.new()
	n.name = ad.validate_node_name()
	n.position = Vector3(x, 0, 0)
	add_child(n)
	f.call(n)
	var ag := 0
	var kati := 0
	for c in n.find_children("*", "", true, false):
		ag += int(c is GeometryInstance3D)
		kati += int(c is CollisionShape3D)
	print("KUR %s ag=%d kati=%d" % [ad, ag, kati])
	return n


func _isin(a: Vector3, b: Vector3) -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
	return "bos" if h.is_empty() else "DOLU %.2f" % a.distance_to(h["position"])


func _ready() -> void:
	var x := 0.0
	var yer := {}
	for lod in 3:
		for ad: String in ["dokumhane", "barutcu", "esir", "tercuman", "agil"]:
			yer["%s%d" % [ad, lod]] = x
			_yap("%s lod%d" % [ad, lod], x, func(n: Node3D) -> void: (load("res://scripts/world/ist/ordugah_yerleske.gd") as GDScript).call("build_" + ad, n, 0.35, lod, 1))
			x += 60.0
		for ad: String in ["mermerkule", "balikci", "kayikhane", "agsehpa", "kayalar"]:
			_yap("%s lod%d" % [ad, lod], x, func(n: Node3D) -> void: (load("res://scripts/world/ist/marmara_kiyi.gd") as GDScript).call("build_" + ad, n, 0.35, lod))
			x += 90.0
		for ad: String in ["galata_tersane", "galata_bag", "galata_rihtim"]:
			_yap("%s lod%d" % [ad, lod], x, func(n: Node3D) -> void: IstGalata.build(ad, n, 0.35, lod))
			x += 90.0
		for ad: String in ["bag", "bostan", "bugday", "cayir", "bahce"]:
			_yap("yama %s lod%d" % [ad, lod], x, func(n: Node3D) -> void: IstBitkiYama.patch(n, ad, Vector2(24, 24), 1.0, lod, 5, func(a: float, b: float) -> float: return a * 0.1 + 0.4 * sin(b * 0.3)))
			x += 60.0
	for i in 4:
		await get_tree().physics_frame
	for lod in 1:
		var a := Vector3(yer["agil0"], 0.6, 0.0)
		print("AGIL kapi=", _isin(a + Vector3(0, 0, 16), a + Vector3(0, 0, 6.0)), " yan=", _isin(a + Vector3(5, 0, 16), a + Vector3(5, 0, 8.0)), " arka=", _isin(a + Vector3(0, 0, -16), a + Vector3(0, 0, -8.0)))
		var e := Vector3(yer["esir0"], 0.6, 0.0)
		print("ESIR kapi=", _isin(e + Vector3(0, 0, 9), e + Vector3(0, 0, 5.0)), " yan=", _isin(e + Vector3(11, 0, 0.7), e + Vector3(6.5, 0, 0.7)), " arka=", _isin(e + Vector3(0.7, 0, -9), e + Vector3(0.7, 0, -5.0)))
	print("KUR bitti")
	get_tree().quit()
