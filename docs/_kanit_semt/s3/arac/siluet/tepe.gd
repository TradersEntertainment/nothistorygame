extends Node
## Yedi tepe sınaması (başsız): ufuk_tepe.gd her tepeyi yazar, üstü anıt kaldırmasına yetişir mi
func _ready() -> void:
	var T = load("res://scripts/world/ist/semt/ufuk_tepe.gd")
	var top := 0
	for i in 7:
		var hl: Array = Landmarks1453.SK_HILLS[i]
		var k := MeshKit.new()
		var by := World1453.surface_h(hl[0], hl[1]) - 3.0
		var t0 := Time.get_ticks_usec()
		T.tepe(k, i, Vector3(hl[0], by, hl[1]), hl[2], hl[3], func(_x, _z, _p): return true)
		var eg := -1e9
		for q in range(0, k.v.size(), 3):       # tepe noktasının altındaki yüzey
			var p := Vector2(hl[0], hl[1])
			if Geometry2D.point_is_inside_triangle(p, Vector2(k.v[q].x, k.v[q].z), Vector2(k.v[q+1].x, k.v[q+1].z), Vector2(k.v[q+2].x, k.v[q+2].z)):
				eg = maxf(eg, k.v[q].y)
		top += k.v.size() / 3
		print("TEPE ", i, " ucgen=", k.v.size() / 3, " ms=", (Time.get_ticks_usec() - t0) / 1000.0, " dip=", by, " tepe_ustu=", (eg - by) * 1.3, " kaldirma=", hl[3] * 1.3)
	print("TEPE toplam ", top)
	get_tree().quit(0)
