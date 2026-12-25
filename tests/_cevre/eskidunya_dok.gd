extends Node
## Eski dünyanın (World1453) zemini, sokak planı ve anıt tabanları dosyaya (bassiz.sh): çizim ve ölçü için.
## bassiz.sh res://tests/_cevre/eskidunya_dok.tscn [çıktı.json]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var yol: String = a[0] if a.size() > 0 else "D:/oyun_gecici/eskidunya/dok.json"
	var o := {}
	var x0 := -800.0
	var z0 := -1780.0
	var nx := 156
	var nz := 179
	var g: Array = []
	var s: Array = []
	for j in nz:
		for i in nx:
			var x := x0 + i * 10.0
			var z := z0 + j * 10.0
			g.append(snappedf(World1453.city_ground(x, z), 0.01))
			s.append(snappedf(HornWorld.east_surf(x, z) if z < -700.0 else SiegeField.city_surf(x, z), 0.01))
	o["grid"] = {"x0": x0, "z0": z0, "d": 10.0, "nx": nx, "nz": nz, "g": g, "s": s}
	var gr := CityPlan.graph()
	o["graph"] = {}
	for k: Variant in gr:
		o["graph"][str(k)] = _j(gr[k])
	var pz: Array = []
	for p: Dictionary in CityPlan.plazas():
		pz.append({"ad": p["name"], "x": p["pos"].x, "y": p["pos"].y, "z": p["pos"].z, "r": p["r"], "tur": p["kind"]})
	o["plazas"] = pz
	var hs: Array = []
	for h: Dictionary in CityPlan.houses_in(-1800.0, 100.0):
		hs.append([h["c"].x, h["c"].y, h["yaw"], h["s"].x, h["s"].z, h.get("v", 0)])
	o["houses"] = hs
	var ft: Array = []
	for f: Dictionary in Landmarks1453.footprints():
		var q := {"key": f["key"], "x": f["c"].x, "z": f["c"].y, "r": f["r"]}
		if f.has("box"):
			q["box"] = [f["box"][0].x, f["box"][0].y, f["box"][1].x, f["box"][1].y, f["box"][2], f["box"][3]]
		ft.append(q)
	o["foot"] = ft
	var lm := {}
	for k: String in World1453.LANDMARKS:
		var v: Variant = World1453.LANDMARKS[k]
		if v is Vector3:
			lm[k] = [v.x, v.y, v.z]
	o["lm"] = lm
	var h := FileAccess.open(yol, FileAccess.WRITE)
	h.store_string(JSON.stringify(o))
	h.close()
	print("DOK evler=%d meydan=%d" % [hs.size(), pz.size()])
	get_tree().quit()


func _j(v: Variant) -> Variant:
	if v is PackedVector3Array or v is PackedVector2Array:
		var r: Array = []
		for p: Variant in v:
			r.append([p.x, p.z] if p is Vector3 else [p.x, p.y])
		return r
	if v is Array:
		var r2: Array = []
		for p: Variant in v:
			r2.append(_j(p))
		return r2
	if v is Vector2i or v is Vector2:
		return [v.x, v.y]
	if v is PackedFloat32Array or v is PackedInt32Array:
		return Array(v)
	return v
