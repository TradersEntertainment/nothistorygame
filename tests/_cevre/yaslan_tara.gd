extends "res://tests/_cevre/kiyi_tara.gd"
## YASLANMA TARAMASI (ekransız): oyuncunun yaslanabildiği duvarın GÖRÜNEN yüzü çarpışmasından dışarı taşıyor mu (göz ağın içine girer, duvar yok
## olur, ardı görünür). Oyuncunun başlangıç yerinin çevresinde her basılan yerden on iki yana göz hizasında ışın; çarpılan yüze gövde yarıçapı
## kadar yaklaşan gözün yolunda görünen üçgen var mı.
## UZUN=1 SURE=600 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yaslan_tara.tscn --sira=30o,18b --bekle=6
## Çıktı: YASLAN <bölüm> <ağın yolu> yer= tasma= (m) kac= · YASLANOZET <bölüm> basilan= bakilan= kusur= ag=

const R := 66.0
const ARA := 2.4
const GOZ_H := 1.6
const KURE := 0.3           # gövde yarıçapı
const NEAR := 0.07

var _hucre := {}
var _tm := {}


func _ready() -> void:
	if not surucu:
		var r: Node = (load("res://tests/_cevre/yaslan_tara.gd") as GDScript).new()
		r.surucu = true
		get_tree().root.add_child.call_deferred(r)
		return
	super()


func _aglar(kok: Node, o: Vector3) -> int:
	_hucre.clear()
	_tm.clear()
	var n := 0
	var yig: Array = [kok]
	while not yig.is_empty():
		var c: Node = yig.pop_back()
		if c is Person or c is Skeleton3D or c is CharacterBody3D or c is CanvasItem or (c is Node3D and not (c as Node3D).visible):
			continue
		for k in c.get_children():
			yig.append(k)
		if not (c is MeshInstance3D) or (c as MeshInstance3D).mesh == null or (c as MeshInstance3D).transparency > 0.5:
			continue
		var mi := c as MeshInstance3D
		var a := mi.global_transform * mi.get_aabb()
		if a.size.y < 0.5 or a.position.distance_to(o) > 4000.0:
			continue
		n += 1
		for i in range(maxi(-10, floori((a.position.x - o.x) / 8.0)), mini(10, floori((a.end.x - o.x) / 8.0)) + 1):
			for j in range(maxi(-10, floori((a.position.z - o.z) / 8.0)), mini(10, floori((a.end.z - o.z) / 8.0)) + 1):
				var h := Vector2i(i, j)
				if not _hucre.has(h):
					_hucre[h] = []
				_hucre[h].append([a, mi])
	return n


func _gorunen(p: Vector3, q: Vector3, o: Vector3) -> Array:
	var h := Vector2i(floori((p.x - o.x) / 8.0), floori((p.z - o.z) / 8.0))
	var en := []
	for e: Array in _hucre.get(h, []):
		if not (e[0] as AABB).intersects_segment(p, q):
			continue
		var mi: MeshInstance3D = e[1]
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		if not _tm.has(mi.mesh):
			_tm[mi.mesh] = mi.mesh.generate_triangle_mesh()
		var tm: TriangleMesh = _tm[mi.mesh]
		if tm == null:
			continue
		var t := mi.global_transform.affine_inverse()
		var r: Dictionary = tm.intersect_segment(t * p, t * q)
		if r.is_empty():
			continue
		var y: Vector3 = mi.global_transform * (r["position"] as Vector3)
		if en.is_empty() or y.distance_to(p) < float(en[0]):
			en = [y.distance_to(p), mi, y]
	return en


func _olc(b: String, ch: Node, _ww: Node) -> void:
	_pl = get_tree().get_first_node_in_group("player")
	if _pl == null:
		print("YASLANOZET %s | oyuncu yok" % b)
		return
	_uz = _pl.get_world_3d().direct_space_state
	var o := _pl.global_position
	var na := _aglar(get_tree().root, o)
	var haric: Array[RID] = [_pl.get_rid()]
	var kusur := {}
	var bas := 0
	var bak := 0
	var n := int(R / ARA)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			for ky: float in [18.0, 1.4]:
				var x := o.x + i * ARA
				var z := o.z + j * ARA
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, o.y + ky, z), Vector3(x, o.y - 9.0, z), 1, haric)
				var f := _uz.intersect_ray(q)
				if f.is_empty() or (f["normal"] as Vector3).y < 0.7:
					continue
				bas += 1
				var g := (f["position"] as Vector3) + Vector3(0, GOZ_H, 0)
				for k in 12:
					var y := Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0))
					var hq := PhysicsRayQueryParameters3D.create(g, g + y * 3.0, 1, haric)
					var h := _uz.intersect_ray(hq)
					if h.is_empty() or absf((h["normal"] as Vector3).y) > 0.35 or (h["normal"] as Vector3) == Vector3.ZERO:
						continue
					var nn := ((h["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
					var goz: Vector3 = (h["position"] as Vector3) + nn * KURE
					# gövde oraya sığıyor mu
					var s := PhysicsShapeQueryParameters3D.new()
					var kp := CapsuleShape3D.new()
					kp.radius = KURE - 0.03
					kp.height = 1.2
					s.shape = kp
					s.exclude = haric
					s.transform = Transform3D(Basis(), goz - Vector3(0, 0.6, 0))
					if not _uz.intersect_shape(s, 1).is_empty():
						continue
					bak += 1
					var r := _gorunen(goz + nn * 0.75, goz - nn * NEAR, o)
					if r.is_empty():
						continue
					var mi: MeshInstance3D = r[1]
					var ad := str(ch.get_path_to(mi)) if ch.is_ancestor_of(mi) else str(mi.get_path())
					var ta := (r[2] as Vector3).distance_to(h["position"])
					if not kusur.has(ad):
						kusur[ad] = [0, 0.0, Vector3.ZERO, {}]
					kusur[ad][0] += 1
					if ta > float(kusur[ad][1]):
						kusur[ad][1] = ta
						kusur[ad][2] = goz
					kusur[ad][3][Vector2i(roundi(goz.x / 4.0), roundi(goz.z / 4.0))] = true
				if ky == 1.4 and f["position"].y > o.y + 1.0:
					break
	var ad_l := kusur.keys()
	ad_l.sort_custom(func(a: String, c: String) -> bool: return kusur[a][0] > kusur[c][0])
	for a: String in ad_l.slice(0, 25):
		print("YASLAN %s %s yer=%s tasma=%.2f kac=%d" % [b, a.right(90), (kusur[a][2] as Vector3).snapped(Vector3.ONE * 0.1), kusur[a][1], kusur[a][0]])
	print("YASLANOZET %s | basilan=%d bakilan=%d kusur=%d ag=%d/%d" % [b, bas, bak, ad_l.size(), _tm.size(), na])
