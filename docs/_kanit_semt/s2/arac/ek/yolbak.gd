extends Node
func _ready() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var d := IstDunya.build(kok)
	for i in 5:
		await get_tree().process_frame
	var md := IstMahalleDoku.aktif
	var y = md._semt_yol
	print("YOL ", y)
	var n := 0
	var a4 := 0
	var en := 0.0
	var say := {}
	var kotu := []
	for q: Vector2i in y._alt[0]:
		for l: Array in y._alt[0][q]:
			var x: Transform3D = l[1]
			var p := x.origin - Vector3(IstGeo.OX, 0, IstGeo.OZ)
			var fk := x.origin.y - IstGeo.h(x.origin.x, x.origin.z)
			n += 1
			if fk > 0.4:
				a4 += 1
				var gg := IstGeo.real(x.origin.x, x.origin.z)
				var ad := String(IstGeo.mahalle(gg.x, gg.y).get("ad", "?"))
				kotu.append([snappedf(fk, 0.01), snappedf(x.origin.x, 0.1), snappedf(x.origin.z, 0.1), snappedf(x.origin.y, 0.01), l[0]])
				say[ad] = int(say.get(ad, 0)) + 1
				en = maxf(en, fk)
			if false:
				print("M %s o=%s bx=%s by=%s bz=%s h=%.2f" % [l[0], p.snapped(Vector3.ONE * 0.01), x.basis.x.snapped(Vector3.ONE * 0.01), x.basis.y.snapped(Vector3.ONE * 0.01), x.basis.z.snapped(Vector3.ONE * 0.01), IstGeo.h(x.origin.x, x.origin.z)])
	print("YOL n=%d havada(>0,4 m)=%d en=%.2f %s" % [n, a4, en, say])
	kotu.sort()
	kotu.reverse()
	print("YOL kotu ", kotu.slice(0, 60))
	get_tree().quit(0)
