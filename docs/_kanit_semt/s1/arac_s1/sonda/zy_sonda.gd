extends Node3D
func _ready() -> void:
	_kos.call_deferred()
func _kos() -> void:
	var c := IstGeo.w2(-760, 0)
	IstDunya.build(self, false, Vector3(c.x, 40, c.y))
	var m = IstMahalleDoku.aktif
	var sk = m.sk
	var h := [0, 0, 0, 0, 0, 0]
	var h6 := [0, 0, 0, 0, 0, 0]
	var top := 0
	var enb: Array = []
	for j in range(0, sk.nz, 3):
		for i in range(0, sk.nx, 3):
			var k: int = j * sk.nx + i
			if not sk.occ[k] in [1, 2, 6]:
				continue
			var p: Vector2 = sk.cell_c(i, j)
			var y0 := IstGeo.h(p.x, p.y)
			var a: float = m._zy(p.x, p.y) - 0.06 - y0
			var b: float = maxf(0.0, m._bol_h(m._yh6, 6.0, m._gn.x, p.x, p.y) - y0)
			for e in 6:
				var s: float = [0.05, 0.15, 0.3, 0.6, 1.0, 2.0][e]
				if a > s: h[e] += 1
				if b > s: h6[e] += 1
			if a > 1.5: enb.append([snappedf(a, 0.01), snappedf(b, 0.01), snappedf(p.x, 1), snappedf(p.y, 1)])
			top += 1
	print("ZYSONDA hucre=%d esik=0.05,0.15,0.3,0.6,1,2 bugun=%s yalniz6=%s" % [top, h, h6])
	enb.sort_custom(func(x, y): return x[0] > y[0])
	print("ZYSONDA en=", enb.slice(0, 12))
	get_tree().quit()
