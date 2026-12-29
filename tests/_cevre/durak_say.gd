extends Node
## SUR İÇİ KOŞU AĞI (level/siege_chaos.gd): durakların ve yolların kuşak boyunca dağılımını ve kareleri (neden girilmez) yazar.
##   SURE=230 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/durak_say.tscn 26
## Harita: . boş · o durak · # girilmez (gövde) · a kaçınılan çember · k duran insan · s yerinde kalan küme · y zemin yok ya da yüksek · l kapalı çizgi
func _ready() -> void:
	var b := "26"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			b = a
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	add_child(ch)
	var t0 := Time.get_ticks_msec()
	var c: Node3D = null
	while Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
		var l := ch.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is SiegeChaos)
		if not l.is_empty() and l[0].built:
			c = l[0]
			break
	if c == null:
		print("DURAK bulunamadi")
		get_tree().quit()
		return
	_yaz(b, c)
	get_tree().quit()


func _yaz(b: String, c: Node3D) -> void:
	var ar: Rect2 = c.area
	print("DURAK bolum=%s kusak x %.1f..%.1f z %.1f..%.1f durak=%d yol=%d kosan=%d duran=%d" % [b, ar.position.x, ar.end.x, ar.position.y, ar.end.y,
		c._durak.size(), c._segs.size(), c._run.size(), c._static_n])
	var kv := {}
	var kb := {}
	for i in c._durak.size():
		var k := floori(c._durak[i].x / 8.0) * 8
		kv[k] = int(kv.get(k, 0)) + 1
		if not (c._komsu[i] as Array).is_empty():
			kb[k] = int(kb.get(k, 0)) + 1
	var s := ""
	var x := floori(ar.position.x / 8.0) * 8
	while x < ar.end.x:
		s += " %d:%d/%d" % [x, int(kb.get(x, 0)), int(kv.get(x, 0))]
		x += 8
	print("DURAK dagilim (x: yolu olan / hepsi)", s)
	var kume := {}      # birbirine bağlı duraklar
	for i in c._durak.size():
		if (c._komsu[i] as Array).is_empty() or kume.has(i):
			continue
		var sira := [i]
		kume[i] = i
		while not sira.is_empty():
			for k: Array in c._komsu[sira.pop_back()]:
				if not kume.has(k[2]):
					kume[k[2]] = i
					sira.append(k[2])
	var boy := {}
	for i: int in kume:
		if not boy.has(kume[i]):
			boy[kume[i]] = [0, INF, -INF]
		boy[kume[i]][0] += 1
		boy[kume[i]][1] = minf(boy[kume[i]][1], c._durak[i].x)
		boy[kume[i]][2] = maxf(boy[kume[i]][2], c._durak[i].x)
	print("DURAK kumeler [durak, x alt, x ust] ", boy.values())
	var boyu := 0.0
	var gen := {}
	for g: Array in c._segs:
		if int(g[4]) >= 0 and not (c._komsu[g[4]] as Array).is_empty():
			boyu += float(g[3])
			for q in (g[2] as PackedFloat32Array).size():
				var p: Vector3 = (g[0] as Vector3).lerp(g[1], float(q) / (g[2].size() - 1))
				gen[Vector2i(floori(p.x / 1.5), floori(p.z / 1.5))] = true
	print("DURAK acik yollarin boyu %.0f m, gectigi yer %.0f m2, n_run %d" % [boyu, gen.size() * 2.25, c.n_run])
	if c._run.size() > 0:
		var say := {}
		for r in c._run:
			var m := int(roundf(((c._segs[r.seg][0] as Vector3).x + (c._segs[r.seg][1] as Vector3).x) / 16.0)) * 8
			say[m] = int(say.get(m, 0)) + 1
		print("DURAK kosanlar (yolun ortasi x) ", say)
	var z := ar.position.y + 0.25
	while z < ar.end.y:
		var st := ""
		var hx := ar.position.x + 0.25
		while hx < ar.end.x:
			st += _harf(c, hx, z)
			hx += 0.5
		print("H%5.1f %s" % [z, st])
		z += 0.5


func _harf(c: Node3D, x: float, z: float) -> String:
	for d: Vector3 in c._durak:
		if absf(d.x - x) <= 0.25 and absf(d.z - z) <= 0.25:
			return "o"
	if not is_nan(c._kare(x, z)):
		var q := Vector2(x, z)
		for ln: Array in c._lanes:
			if Geometry2D.get_closest_point_to_segment(q, Vector2(ln[0].x, ln[0].z), Vector2(ln[1].x, ln[1].z)).distance_to(q) < float(ln[2]) + 0.3:
				return "l"
		return "."
	for av: Array in c.avoid:
		if Vector2(x - av[0].x, z - av[0].z).length() < float(av[1]) + 0.2:
			return "a"
	for ob: Array in c._obst:
		if Vector2(x - ob[0].x, z - ob[0].z).length() < float(ob[1]) + 0.5:
			return "s"
	for pp: Vector3 in c._people:
		if Vector2(x - pp.x, z - pp.z).length() < 0.8:
			return "k"
	var hit := c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 4.0, z), Vector3(x, -3.0, z)))
	return "y" if hit.is_empty() or hit["position"].y > 1.2 else "#"
