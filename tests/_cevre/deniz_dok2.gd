extends "res://tests/_cevre/deniz_dok.gd"

func _ready() -> void:
	for ad: String in ["fisher_w", "row_w", "galley_ott_w", "carrack_genoa"]:
		var a := _yeni(ad)
		var mi := MeshInstance3D.new()
		mi.mesh = Landmarks1453.ship_mesh(ad)
		a.add_child(mi)
		_dok(a, ad)
	var b := _yeni("iz")
	var ks := [
		{"z": -4.4, "w": 0.06, "top": 1.3, "bottom": 0.6}, {"z": -2.0, "w": 1.0, "top": 1.0, "bottom": -0.2},
		{"z": 1.0, "w": 1.1, "top": 0.95, "bottom": -0.25}, {"z": 3.8, "w": 0.7, "top": 1.3, "bottom": 0.3}]
	b.add_child(LowPoly.hull(ks, Color("3a2a1c"), Color("7e2420"), 0.9))
	load("res://scripts/level/donanma.gd").su_izi(b)
	print("DOK iz var=", b.has_node("SuIzi"))
	_dok(b, "iz")
	var s := SeaBattle.war_galley(self, Vector3.ZERO, 0.0, false, false)
	print("DOK kadirga iz=", s.has_node("SuIzi"))
	var c := SeaBattle.carrack(self, Vector3.ZERO, 0.0, 0, 5)
	print("DOK carrack iz=", c.has_node("SuIzi"))
	if c.has_node("SuIzi"):
		var g := _yeni("iz2")
		var m2 := MeshInstance3D.new()
		m2.mesh = (c.get_node("SuIzi") as MeshInstance3D).mesh
		g.add_child(m2)
		_dok(g, "iz2")
	get_tree().quit()
