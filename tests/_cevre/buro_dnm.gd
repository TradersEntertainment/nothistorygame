extends Node3D
## buro: tören zemini, düğün önü ve çuval kuruluyor mu (betik hatası araması)
func _ready() -> void:
	var T: GDScript = load("res://scripts/level/toren.gd")
	var n := Node3D.new()
	add_child(n)
	T.zemin(n, Vector3(8, 0, -50.8))
	T.askerler(n, Vector3(8, 0, -50.8))
	for q in n.get_children():
		print("DNM ", q.name, " ", q.get_class())
	await get_tree().process_frame
	await get_tree().process_frame
	for q in n.find_children("Spear", "Node3D", true, false):
		print("DNM mizrak tam_dik=", q.get_meta("tam_dik", false), " eksen=", (q as Node3D).global_basis.y.snappedf(0.001))
	var a := Node3D.new()
	add_child(a)
	load("res://scripts/level/avlu_esya.gd").kur(a)
	print("DNM avlu ", a.get_child_count())
	print("DNM bitti")
	get_tree().quit()
