extends Node3D
## Yeni şehirde sokak örtüsünün (IstMahalleDoku._zy) yakın arazi ağının ne kadar üstünde kaldığı: örnekleme. bassiz.sh res://tests/_cevre/ed_ort.tscn

func _g(c: float, x: float, z: float, enb: bool) -> float:
	var i := floorf(x / c) * c
	var j := floorf(z / c) * c
	var tx := (x - i) / c
	var tz := (z - j) / c
	var h00 := IstGeo.h(i, j)
	var h10 := IstGeo.h(i + c, j)
	var h01 := IstGeo.h(i, j + c)
	var h11 := IstGeo.h(i + c, j + c)
	var a := h00 + (h10 - h00) * tx + (h11 - h10) * tz if tx >= tz else h00 + (h01 - h00) * tz + (h11 - h01) * tx
	var b := h00 + (h10 - h00) * tx + (h01 - h00) * tz if tx + tz <= 1.0 else h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)
	return maxf(a, b) if enb else minf(a, b)

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var f: Array = [[], [], []]
	for n in 6000:
		var x := r.randf_range(-600, 2200)
		var z := r.randf_range(200, 2400)
		var h := IstGeo.h(x, z)
		if h < 0.0:
			continue
		var y6 := _g(6.0, x, z, true)
		var yk := _g(6.0, x, z, false)
		f[0].append(maxf(h, y6) + 0.06 - yk)
		f[1].append(maxf(maxf(h, y6), _g(12.0, x, z, true)) + 0.06 - yk)
		f[2].append(maxf(maxf(maxf(h, y6), _g(12.0, x, z, true)), _g(24.0, x, z, true)) + 0.06 - yk)
	for k in 3:
		(f[k] as Array).sort()
		var m: int = f[k].size()
		print("ORT %s n=%d orta=%.2f p90=%.2f p95=%.2f p99=%.2f en=%.2f" % [["6", "6+12", "6+12+24"][k], m, f[k][m / 2], f[k][int(m * 0.9)], f[k][int(m * 0.95)], f[k][int(m * 0.99)], f[k][m - 1]])
	var x := 702.8
	for q: Vector2 in [Vector2(688, 1943), Vector2(692, 1941), Vector2(696, 1940), Vector2(700, 1938), Vector2(695, 1945), Vector2(700, 1946)]:
		print("ORT %s h=%.2f 6=%.2f 12=%.2f 24=%.2f" % [q, IstGeo.h(q.x, q.y), _g(6.0, q.x, q.y, true), _g(12.0, q.x, q.y, true), _g(24.0, q.x, q.y, true)])
	get_tree().quit()
