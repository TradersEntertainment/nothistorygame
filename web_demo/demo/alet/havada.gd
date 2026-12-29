extends SceneTree
## HAVADA DURAN VAR MI: bir .scn'deki ağları köşe komşuluğuna göre parçalara ayırır; tabanı zeminden (yükselti.bin + zemin ağı) pay kadar yukarıda olan ve altında
## başka parça bulunmayanları yazar. Ekran dışı pencereyle: godot --path <demo> --rendering-driver opengl3 --position -6000,-1430 -s res://alet/havada.gd -- res://pismis/batarya.scn 9,-3.545,128.6 20
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var orta := Vector3(a[1].split_floats(",")[0], a[1].split_floats(",")[1], a[1].split_floats(",")[2])
	var r := float(a[2])
	var kok: Node = (load(a[0]) as PackedScene).instantiate()
	var par: Array = []
	var zem := PackedVector3Array()
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if mi.name.ends_with("_golge") or not mi.get_parent() == kok:
			continue
		for i in mi.mesh.get_surface_count():
			var d: Array = mi.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
			if mi.name.contains("zemin"):
				for j in ix:
					zem.append(v[j])
				continue
			var ust := {}      # aynı yerdeki köşeler tek sayılır
			var ata := PackedInt32Array()
			ata.resize(v.size())
			for j in v.size():
				var k := Vector3i((v[j] * 500.0).round())
				if not ust.has(k):
					ust[k] = j
				ata[j] = ust[k]
			var bul := func(x: int) -> int:
				while ata[x] != x:
					ata[x] = ata[ata[x]]
					x = ata[x]
				return x
			for j in range(0, ix.size(), 3):
				var p: int = bul.call(ix[j])
				for l in [1, 2]:
					var q: int = bul.call(ix[j + l])
					if p != q:
						ata[q] = p
			var kut := {}
			for j in v.size():
				var p: int = bul.call(j)
				kut[p] = (kut[p] as AABB).expand(v[j]) if kut.has(p) else AABB(v[j], Vector3.ZERO)
			for p in kut:
				var b: AABB = kut[p]
				if (b.get_center() - orta).length() < r:
					par.append([b, mi.name])
	for y in ["res://pismis/ova.scn", "res://pismis/ordugah.scn"]:      # zemin başka parçada da olabilir
		var n: Node = (load(y) as PackedScene).instantiate()
		for mi: MeshInstance3D in n.find_children("*zemin*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var d: Array = mi.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
				for j in range(0, ix.size(), 3):
					if (v[ix[j]] - orta).length() < r + 40.0:
						zem.append_array([v[ix[j]], v[ix[j + 1]], v[ix[j + 2]]])
		n.free()
	print("ZEMIN UCGEN ", zem.size() / 3)
	var yer := func(x: float, z: float) -> float:
		var en := -INF
		for j in range(0, zem.size(), 3):
			var p := zem[j]
			var q := zem[j + 1]
			var s := zem[j + 2]
			if x < minf(p.x, minf(q.x, s.x)) or x > maxf(p.x, maxf(q.x, s.x)) or z < minf(p.z, minf(q.z, s.z)) or z > maxf(p.z, maxf(q.z, s.z)):
				continue
			var u: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 50, z), Vector3.DOWN, p, q, s)
			if u != null:
				en = maxf(en, (u as Vector3).y)
		return en
	print("PARCA ", par.size())
	for q: Array in par:
		var b: AABB = q[0]
		if b.size.length() < 0.25:
			continue
		var m := b.get_center()
		var z: float = yer.call(m.x, m.z)
		var bos := b.position.y - z
		if a.size() > 3:      # 4. değer: yakındaki her parçayı yaz
			print("PAR %s yer=(%.2f, %.2f, %.2f) boy=%s alt=%.2f zemin=%.2f" % [q[1], m.x - orta.x, m.y - orta.y, m.z - orta.z, b.size.snapped(Vector3.ONE * 0.01), b.position.y - orta.y, z - orta.y])
		if bos < 0.04 or z == -INF:
			continue
		var alt := 9.0      # altındaki en yakın parça
		for w: Array in par:
			var c: AABB = w[0]
			if c != b and c.position.y < b.position.y - 0.01 and c.end.y > b.position.y - 0.6 and c.grow(0.02).intersects(AABB(Vector3(b.position.x, c.position.y, b.position.z), Vector3(b.size.x, 0.01, b.size.z))):
				alt = minf(alt, maxf(0.0, b.position.y - c.end.y))
		if alt > 0.03:
			print("HAVADA %s yer=(%.2f, %.2f, %.2f) boy=%s zeminden=%.2f altindaki=%.2f" % [q[1], m.x - orta.x, m.y - orta.y, m.z - orta.z, b.size.snapped(Vector3.ONE * 0.01), bos, alt])
	quit()
