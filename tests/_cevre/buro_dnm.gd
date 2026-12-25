extends Node3D
## buro: hırdavat, minibüs ve çuval kuruluyor mu (betik hatası araması)
func _ready() -> void:
	var t := Time.get_ticks_msec()
	var s: Node3D = load("res://scripts/level/hardware_store.gd").new()
	add_child(s)
	print("DNM dukkan ", Time.get_ticks_msec() - t, " ms, dugum ", s.find_children("*", "", true, false).size())
	t = Time.get_ticks_msec()
	var n := Node3D.new()
	add_child(n)
	load("res://scripts/level/buro_esya.gd").leblebi_cuvali(n, Vector3(20, 0, 20))
	print("DNM cuval ", Time.get_ticks_msec() - t, " ms")
	for q: Node in n.find_children("*", "MeshInstance3D", true, false):
		print("DNM  ", q.name, " ", (q as MeshInstance3D).get_aabb())
	for q: Node in s.find_children("*", "MeshInstance3D", true, false):
		var m := (q as MeshInstance3D).mesh
		if m and m.get_faces().size() > 180000:
			print("DNM agir ", q.get_path(), " ", m.get_faces().size() / 3)
	print("DNM bitti")
	get_tree().quit()
