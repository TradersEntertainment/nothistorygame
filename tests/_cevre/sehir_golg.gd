extends Node
func _ready() -> void:
	var I: GDScript = load("res://scripts/level/isik.gd")
	var K: GDScript = load("res://scripts/level/kaldirim.gd")
	for ad: String in ["cobble", "plaster"]:
		var m := Props.mat(Color.WHITE, 0.0, false, ad, false) as StandardMaterial3D
		m = m.duplicate()
		if ad == "plaster":
			m = K.sivali(m)
		var kod: String = I.kod(m)
		_dene(ad, kod)
	var g: GDScript = load("res://scripts/level/gok.gd")
	_dene("gok", g.KOD)
	for y: String in ["res://assets/shaders/zemin.gdshader", "res://scripts/world/ist/zemin_v2.gdshader", "res://assets/models/g/halic/gok/ist_gok.gdshader"]:
		_dene(y.get_file(), (load(y) as Shader).code)
	get_tree().quit()
func _dene(ad: String, kod: String) -> void:
	var s := Shader.new()
	s.code = kod
	print("GOLG ", ad, " uniform=", s.get_shader_uniform_list().size(), " boy=", kod.length())
