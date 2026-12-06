extends Node3D
## G30 geçici yoklama: okuz_arabasi modelinin tekerlek (|x| büyük köşeler) merkezi/yarıçapı, kasa üstü, ok ucu
func _ready() -> void:
	var m := (load("res://assets/models/g/mekan2/kagni2.glb") as PackedScene).instantiate() as Node3D
	var pts := PackedVector3Array()
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := HayvanModel.zincir_xf(mi, m)
		for p in mi.mesh.get_faces():
			pts.append(xf * p)
	var ab := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		ab = ab.expand(p)
	print("ARABA kutu=", ab)
	for esik in [0.17, 0.2, 0.23]:
		var c := Vector3.ZERO
		var n := 0
		var zlo := INF
		var zhi := -INF
		var ylo := INF
		var yhi := -INF
		for p in pts:
			if p.x > esik:
				c += p
				n += 1
				zlo = minf(zlo, p.z)
				zhi = maxf(zhi, p.z)
				ylo = minf(ylo, p.y)
				yhi = maxf(yhi, p.y)
		print("ARABA teker esik=%.2f n=%d orta=%s z=%.2f..%.2f y=%.2f..%.2f" % [esik, n, c / maxf(n, 1), zlo, zhi, ylo, yhi])
	# kasa üstü (|x| < 0.2, z −0.3..0.3) ve ok ucu (en uç z)
	var kasa := -INF
	var ok := Vector3(0, 0, -INF)
	var ok2 := Vector3(0, 0, INF)
	for p in pts:
		if absf(p.x) < 0.2 and absf(p.z) < 0.3:
			kasa = maxf(kasa, p.y)
		if p.z > ok.z:
			ok = p
		if p.z < ok2.z:
			ok2 = p
	print("ARABA kasa_ust=%.3f ok+z=%s ok-z=%s" % [kasa, ok, ok2])
	m.free()
	get_tree().quit()
