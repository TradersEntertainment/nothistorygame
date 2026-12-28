extends Node
## Ordugâhın (camp, eski dünya) kendi arazisi ile dünyanın görünen ovası kenarda buluşuyor mu, içeride dünya ordugâhın
## toprağını deliyor mu: yalnız hesap, sahne kurulmaz. bassiz.sh res://tests/_cevre/kenar_hesap.tscn
func _ready() -> void:
	var xf := World1453.region("camp")
	var g := Rect2(CampDay.GRID_X0, CampDay.GRID_Z0, CampDay.GRID_N * CampDay.GRID_STEP, CampDay.GRID_N * CampDay.GRID_STEP)
	SiegeField.world_on = true
	SiegeField.flat_rects = [World1453.world_rect(xf, g)]
	SiegeField.flat_y = xf.origin.y - 0.05
	SiegeField.flat_blend = World1453.BLEND["camp"]
	SiegeField.blend_rects = [World1453.world_rect(xf, Rect2(-38.0, -86.0, 76.0, 120.0))]
	CampDay.world_mode = true
	var dunya := func(x: float, z: float) -> float:
		var w := World1453.to_world("camp", Vector3(x, 0.0, z))
		return SiegeField.surf(w.x, w.z) - xf.origin.y
	var enb := [0.0, Vector2.ZERO]
	var t := 0.0
	while t <= 180.0:
		for p: Vector2 in [Vector2(g.position.x + t, g.end.y), Vector2(g.position.x + t, g.position.y), Vector2(g.position.x, g.position.y + t), Vector2(g.end.x, g.position.y + t)]:
			var f: float = CampDay.height(clampf(p.x, g.position.x, g.end.x - 0.001), clampf(p.y, g.position.y, g.end.y - 0.001)) - float(dunya.call(p.x, p.y))
			if absf(f) > absf(enb[0]):
				enb = [f, p]
		t += 0.5
	print("KENAR en buyuk basamak %.2f m yer %s" % [enb[0], enb[1]])
	var delen := 0
	var say := 0
	var en := [0.0, Vector2.ZERO]
	var x := g.position.x + 0.25
	while x < g.end.x:
		var z := g.position.y + 0.25
		while z < g.end.y:
			var f: float = CampDay.height(x, z) - float(dunya.call(x, z))
			say += 1
			if f < 0.0:
				delen += 1
				if f < en[0]:
					en = [f, Vector2(x, z)]
			z += 0.5
		x += 0.5
	print("KENAR delen %d / %d en cok %.2f m yer %s" % [delen, say, en[0], en[1]])
	for z in range(44, 100, 4):
		print("KENAR z %d ordugah/dunya %.2f %.2f" % [z, CampDay.height(-10.0, z), float(dunya.call(-10.0, z))])
	get_tree().quit()
