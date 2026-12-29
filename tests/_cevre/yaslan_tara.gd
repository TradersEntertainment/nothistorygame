extends "res://tests/_cevre/kiyi_tara.gd"
## YASLANMA TARAMASI (ekransız): oyuncunun yaslanabildiği duvarın GÖRÜNEN yüzü çarpışmasından dışarı taşıyor mu (göz ağın içine girer, duvar yok
## olur, ardı görünür). Oyuncunun başlangıç yerinin çevresinde her basılan yerden on iki yana göz hizasında ışın; çarpılan yüze gövde yarıçapı
## kadar yaklaşan gözün yolunda görünen üçgen var mı.
## N=200000 UZUN=1 SURE=600 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yaslan_tara.tscn --sira=30o,18b --bekle=6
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


## Aday çizgilerin geçtiği ağlar, görünen üçgenleriyle ayrı bir katmanda (31) geçici katı olur: ışın görüneni ölçer
func _agla(cizgi: Array, o: Vector3) -> Node3D:
	var kok := Node3D.new()
	get_tree().root.add_child(kok)
	for c: Array in cizgi:
		var p: Vector3 = c[0]
		for e: Array in _hucre.get(Vector2i(floori((p.x - o.x) / 8.0), floori((p.z - o.z) / 8.0)), []):
			var mi: MeshInstance3D = e[1]
			if _tm.has(mi) or not (e[0] as AABB).intersects_segment(p, c[1]):
				continue
			_tm[mi] = true
			if not mi.is_visible_in_tree():
				continue
			var f := mi.mesh.get_faces()
			if f.is_empty():
				continue
			var t := mi.global_transform
			for i in f.size():
				f[i] = t * f[i]
			var sh := ConcavePolygonShape3D.new()
			sh.backface_collision = true
			sh.set_faces(f)
			var cs := CollisionShape3D.new()
			cs.shape = sh
			var b := StaticBody3D.new()
			b.collision_layer = 1 << 30
			b.collision_mask = 0
			b.set_meta("ag", mi)
			b.add_child(cs)
			kok.add_child(b)
	return kok


func _olc(b: String, ch: Node, _ww: Node) -> void:
	# Dünya karelere yayılarak katılaşır (WorldWalk): bitmeden ölçülürse katılaşmamış set "içine giriliyor" diye çıkar
	# Beklerken bölüm durur (hikâye ilerleyip sahne değişmesin), yalnız katılaştırıcı işler
	var tw := Time.get_ticks_msec()
	if is_instance_valid(_ww) and not _ww.get("done"):
		_ww.process_mode = Node.PROCESS_MODE_ALWAYS
		_ww.set("butce", 60)
		get_tree().paused = true
		var son := 0
		while is_instance_valid(_ww) and not _ww.get("done") and Time.get_ticks_msec() - tw < 400000:
			await get_tree().process_frame
			if (Time.get_ticks_msec() - tw) / 30000 > son:
				son += 1
				print("YASLANBEKLE %s %d sn" % [b, son * 30])
		get_tree().paused = false
		await get_tree().physics_frame
	print("YASLANBASLA %s katilasti=%s %d sn" % [b, _ww.get("done") if is_instance_valid(_ww) else "yok", (Time.get_ticks_msec() - tw) / 1000])
	_pl = get_tree().get_first_node_in_group("player")
	if _pl == null:
		print("YASLANOZET %s | oyuncu yok" % b)
		return
	_uz = _pl.get_world_3d().direct_space_state
	var o := _pl.global_position
	var na := _aglar(get_tree().root, o)
	var haric: Array[RID] = [_pl.get_rid()]
	var kusur := {}
	var cizgi: Array = []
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
					cizgi.append([goz + nn * 0.75, goz - nn * NEAR, h["position"], goz, h["collider"]])
				if ky == 1.4 and f["position"].y > o.y + 1.0:
					break
	var kok := _agla(cizgi, o)
	for i in 3:
		await get_tree().physics_frame
	for c: Array in cizgi:
		var r := _uz.intersect_ray(PhysicsRayQueryParameters3D.create(c[0], c[1], 1 << 30))
		if r.is_empty():
			continue
		var mi: MeshInstance3D = (r["collider"] as Node).get_meta("ag")
		var ad := str(ch.get_path_to(mi)) if ch.is_ancestor_of(mi) else str(mi.get_path())
		var ta := (r["position"] as Vector3).distance_to(c[2])
		if not kusur.has(ad):
			kusur[ad] = [0, 0.0, Vector3.ZERO, "", {}, mi]
		kusur[ad][0] += 1
		if ta > float(kusur[ad][1]):
			kusur[ad][1] = ta
			kusur[ad][2] = c[3]
			var kt := c[4] as Node3D
			kusur[ad][3] = "gorunen=%s kati=%s %s@%s" % [(r["position"] as Vector3).snapped(Vector3.ONE * 0.01), (c[2] as Vector3).snapped(Vector3.ONE * 0.01), str(kt.name), kt.global_position.snapped(Vector3.ONE * 0.1)]
		kusur[ad][4][Vector3i((c[3] as Vector3) / 3.0)] = (c[3] as Vector3).snapped(Vector3.ONE * 0.1)
	kok.queue_free()
	var ad_l := kusur.keys()
	ad_l.sort_custom(func(a: String, c: String) -> bool: return kusur[a][0] > kusur[c][0])
	for a: String in ad_l.slice(0, 25):
		print("YASLAN %s %s yer=%s tasma=%.2f kac=%d %s kutu=%s yerler=%s" % [b, a.right(90), (kusur[a][2] as Vector3).snapped(Vector3.ONE * 0.1), kusur[a][1], kusur[a][0], kusur[a][3],
			(kusur[a][5] as MeshInstance3D).global_transform * (kusur[a][5] as MeshInstance3D).get_aabb() if is_instance_valid(kusur[a][5]) else "", (kusur[a][4] as Dictionary).values().slice(0, 9)])
	print("YASLANOZET %s | basilan=%d bakilan=%d kusur=%d ag=%d/%d katilasti=%s" % [b, bas, bak, ad_l.size(), _tm.size(), na, _ww.get("done") if is_instance_valid(_ww) else "yok"])
