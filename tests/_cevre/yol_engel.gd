extends RefCounted
## Bir izin gövde boyunda içinden geçen, ÇARPIŞMASI OLMASA DA görünen her şeyi sayar: çalı, ağaç tacı, duran kişi, eşya. (Yürüyen bot
## yalnız katı olanı fark eder; yol gösteren kişi çalının içinden geçiyordu.) Pencerede koşulur: görüntüsüz sunucu örnek yerlerini vermez.
##   var L: Array = load("res://tests/_cevre/yol_engel.gd").tara(sahne, iz)      iz: PackedVector3Array, dünya noktaları
##   her öğe: {"ne": "yol/ad", "yer": Vector3, "boy": Vector3, "m": izin kaçıncı metresi, "uzak": eksene uzaklık}

const YARI := 0.35           # yürüyenin yarı eni
const EN_AZ := 0.55          # bundan alçak (ot, taş) engel sayılmaz


static func tara(kok: Node, iz: PackedVector3Array) -> Array:
	var kutu := AABB(iz[0], Vector3.ZERO)
	for p in iz:
		kutu = kutu.expand(p)
	kutu = kutu.grow(4.0)
	kutu.position.y -= 40.0
	kutu.size.y += 80.0
	var son: Array = []
	for d: Node in kok.find_children("*", "GeometryInstance3D", true, false):
		var g := d as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			var a := mm.mesh.get_aabb()
			var n := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			for i in n:
				_bak(son, g, g.global_transform * mm.get_instance_transform(i) * a, iz, kutu)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			_bak(son, g, g.global_transform * (g as MeshInstance3D).mesh.get_aabb(), iz, kutu)
	son.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["m"] < y["m"])
	return son


static func _bak(son: Array, g: Node, a: AABB, iz: PackedVector3Array, kutu: AABB) -> void:
	# Büyük parça (zemin, birleşik öbek) kutusuyla sınanamaz
	if a.size.y < EN_AZ or maxf(a.size.x, a.size.z) > 9.0 or not kutu.has_point(a.get_center()):
		return
	var c := Vector2(a.get_center().x, a.get_center().z)
	var r := minf(a.size.x, a.size.z) * 0.4 + YARI
	var m := 0.0
	for i in range(1, iz.size()):
		var p := Vector2(iz[i - 1].x, iz[i - 1].z)
		var q := Vector2(iz[i].x, iz[i].z)
		var y := Geometry2D.get_closest_point_to_segment(c, p, q)
		if y.distance_to(c) < r:
			var t := p.distance_to(y) / maxf(p.distance_to(q), 0.01)
			var yy := lerpf(iz[i - 1].y, iz[i].y, t)
			if a.position.y < yy + 1.6 and a.end.y > yy + 0.4:      # başın üstünde kalan taç, gömülü parça engel değil
				son.append({"ne": "%s/%s" % [g.get_parent().name, g.name], "yer": a.get_center().snappedf(0.1), "boy": a.size.snappedf(0.1), "m": snappedf(m + p.distance_to(y), 0.1), "uzak": snappedf(y.distance_to(c), 0.1)})
				return
		m += p.distance_to(q)
