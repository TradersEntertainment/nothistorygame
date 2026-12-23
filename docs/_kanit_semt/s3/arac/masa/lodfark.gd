extends Node
func _ready() -> void:
	var K: GDScript = load("res://scripts/world/ist/semt/ozel_koy.gd")
	var V: Dictionary = load("res://scripts/world/ist/semt/ozel_koy_veri.gd").KOY
	for ad: String in V:
		var c = K.Cerceve.new(V[ad])
		var al: Array = V[ad]["alan"]
		var l := []
		for h: float in [6.0, 12.0, 24.0, 48.0]:
			var en := 0.0; var top := 0.0; var n := 0; var bir := 0
			var u: float = al[0]
			while u <= al[1]:
				var v := 0.0
				while v <= al[2]:
					var p: Vector2 = c.yer(u, v)
					var f: float = c.ag_y(p.x, p.y, h) - IstGeo.h(p.x, p.y)
					en = maxf(en, f); top += maxf(f, 0.0); n += 1
					if f > 0.5: bir += 1
					v += 3.0
				u += 3.0
			l.append("%dm: en=%.1f ort=%.2f >0,5m=%%%d" % [h, en, top / n, 100 * bir / n])
		print("LODFARK %s %s" % [ad, " | ".join(l)])
	get_tree().quit()
