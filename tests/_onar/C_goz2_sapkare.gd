extends Node3D
## İkinci göz (C): ilk mızrakta en uzun kare. --hazir: doku önceden ısıtılmış (denetim); --eski: doku ana iş parçacığında (önceki sürüm)
func _ready() -> void:
	var ar := OS.get_cmdline_user_args()
	var s := Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(s)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.4, 3)
	if "--hazir" in ar:
		Blades._mizrak_mat(false)
	if "--eski" in ar:
		var m := StandardMaterial3D.new()
		Blades._mz["ahsap"] = m
	for i in 200:
		await get_tree().process_frame
	var k: Array[float] = []
	var t0 := Time.get_ticks_usec()
	if "--eski" in ar:
		(Blades._mz["ahsap"] as StandardMaterial3D).albedo_texture = load("res://tests/_onar/C_goz2_blades_once.gd")._sap_dokusu()
	s.equip("spear")
	for i in 60:
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		k.append((t - t0) / 1000.0)
		t0 = t
	var ilk := k[0]
	k.sort()
	print("SAPKARE %s ilk kare %.1f ms, en uzun uc %.1f %.1f %.1f, ortanca %.1f" % [str(ar), ilk, k[-1], k[-2], k[-3], k[30]])
	get_tree().quit()
