extends Node
## sg_v2: yeni İstanbul'da (Bölüm 7 gündüz, 11 gece) verilen noktalardan kare çeker, ev katmanlarının örtüşmesini sayar.
## kapak.sh 7 --kod='var n = load("res://tests/_cevre/sg_v2.gd").new()|n.liste = "…"|ch.get_tree().root.add_child(n)' --kodbekle=600
## liste: "ad@tür:kimlik@cx,cy,cz@bx,by,bz@fov;…"  tür: s (şehir ögesi, yerel) · o (ordugâh, yerel) · d (düğüm adı, yerel; önce s/o ile yaklaşılır)
##   · e (ev sırası: kapının önü) · y (v2 yeri; y zeminden) · g (sokak ögesi türü#sıra)
var ch: Node
var liste := ""
var on := "sg7"
var sahneler := false
var _c: Camera3D
var _s: IstSehir
var _o: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(760.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(3.0).timeout
	_s = IstSehir.active
	for n in get_tree().get_nodes_in_group("kurulum_akisi"):
		if n.get("hucreler") != null:
			_o = n
	print("SGV2 sehir=", _s, " ordu=", _o, " gece=", _s.gece)
	var pl = ch.get("player")
	_c = Camera3D.new()
	_c.far = 3000.0
	_c.cull_mask = pl.camera.cull_mask
	_c.attributes = pl.camera.attributes
	get_tree().root.add_child(_c)
	pl.visible = false
	pl.frozen = true
	for s: String in liste.split(";", false):
		var p := s.split("@")
		var tk := p[1].split(":")
		var a := _v(p[2])
		var b := _v(p[3])
		var xf := Transform3D()
		var id := tk[1]
		match tk[0]:
			"s", "o":
				var it := {}
				for q: Dictionary in ((_s.items + _s.hat_items) if tk[0] == "s" else _o.items):
					if String(q["id"]).begins_with(id):
						it = q
						break
				if it.is_empty():
					print("SGV2 yok ", id)
					continue
				var ps := it["pos"] as Vector3 if it["pos"] is Vector3 else Vector3(it["pos"].x, IstGeo.h(it["pos"].x, it["pos"].y), it["pos"].y)
				xf = _s.global_transform * Transform3D(Basis(Vector3.UP, float(it["yaw"])), ps)
			"d":
				var n: Node3D = _s.get_parent().find_child(id, true, false)
				if n == null:
					n = get_tree().root.find_child(id, true, false)
				if n == null:
					print("SGV2 dugum yok ", id)
					continue
				xf = n.global_transform
			"e":
				var h: Dictionary = _s.sokak.houses[int(id)] if _s.get("sokak") != null else IstSehir.sokak.houses[int(id)]
				var o2: Vector2 = h["on"]
				xf = _s.global_transform * Transform3D(Basis(Vector3.UP, float(h["yaw"])), Vector3(o2.x, IstGeo.h(o2.x, o2.y), o2.y))
			"g":
				var kk := id.split("#")
				var say := int(kk[1])
				for g: Dictionary in IstSehir.sokak.oge:
					if String(g["tur"]).begins_with(kk[0]):
						if say == 0:
							var c2: Vector2 = g["c"]
							xf = _s.global_transform * Transform3D(Basis(Vector3.UP, float(g["yaw"])), Vector3(c2.x, IstGeo.h(c2.x, c2.y), c2.y))
							break
						say -= 1
			"y":
				a.y += IstGeo.h(a.x, a.z)
				b.y += IstGeo.h(b.x, b.z)
				xf = _s.global_transform
		if tk[0] in ["e", "g"]:          # göz zeminden ölçülür
			var w := _s.global_transform.affine_inverse() * (xf * a)
			a.y += IstGeo.h(w.x, w.z) - (_s.global_transform.affine_inverse() * xf.origin).y
		await _cek(p[0], xf * a, xf * b, float(p[4]) if p.size() > 4 else 62.0)
	load("res://tests/_cevre/sg_ters.gd").tara(get_tree().root)
	_hava()
	print("SGV2 bitti")
	get_tree().quit()


static func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _cek(ad: String, c: Vector3, b: Vector3, fov: float) -> void:
	var pl = ch.get("player")
	pl.velocity = Vector3.ZERO
	pl.collision_layer = 0
	pl.collision_mask = 0
	pl.global_position = c - Vector3(0, 1.6, 0)
	_c.global_position = c
	_c.look_at(b)
	_c.fov = fov
	_c.current = true
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	var t0 := Time.get_ticks_msec()
	await get_tree().create_timer(1.5).timeout
	while Time.get_ticks_msec() - t0 < 30000 and not (_s._queue as Array).is_empty():
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(1.0).timeout
	_c.current = true
	pl.global_position = c - Vector3(0, 1.6, 0)
	var k0 := Engine.get_frames_drawn()
	var t1 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t1 < 700000:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t1) / 1000.0 / maxf(1.0, Engine.get_frames_drawn() - k0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/%s_%s.jpg" % [on, ad], 0.92)
	print("SGV2 %s bekle=%.1f sn kare=%.1f ms cizim=%d ucgen=%d | %s" % [ad, (t1 / 1000.0 - t0) / 1000.0, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), _ortu(c)])


func _uz(g: GeometryInstance3D, c: Vector3) -> float:
	return (g.global_transform * g.get_aabb().get_center()).distance_to(c)


func _yakin_gizli(g: GeometryInstance3D, c: Vector3) -> bool:
	if _uz(g, c) >= g.visibility_range_begin:
		return false
	var u := g.get_node_or_null(g.visibility_parent) as GeometryInstance3D if not g.visibility_parent.is_empty() else null
	return u == null or _yakin_gizli(u, c)


func _cizilir(g: GeometryInstance3D, c: Vector3) -> bool:
	if not g.is_visible_in_tree():
		return false
	var d := _uz(g, c)
	if d < g.visibility_range_begin or (g.visibility_range_end > 0.0 and d > g.visibility_range_end):
		return false
	var u := g.get_node_or_null(g.visibility_parent) as GeometryInstance3D if not g.visibility_parent.is_empty() else null
	return u == null or _yakin_gizli(u, c)


## Her 48 m hücresi kaç katmanda çiziliyor (1 olmalı): ev ağı olan hücreler
func _ortu(c: Vector3) -> String:
	var yok := 0
	var cift := 0
	var tek := 0
	var ora := [0, 0, 0, 0]
	var ornek := ""
	var ciftler := {}
	for h: Dictionary in _s._cells0:
		var ev := false
		for key: String in h["groups"]:
			ev = ev or key.begins_with("ev|")
		if not ev or not h.has("orta"):
			continue
		var o: Dictionary = _s._orta[h["orta"]]
		var n := 0
		var ks := ""
		if not (h["mm"] as Array).is_empty() and _cizilir(h["mm"][0], c):
			n += 1
			ks += "y%.0f " % _uz(h["mm"][0], c)
			ora[0] += 1
		if h.has("ara") and not (h["ara"] as Array).is_empty() and _cizilir(h["ara"][0], c):
			n += 1
			ks += "a%.0f " % _uz(h["ara"][0], c)
			ora[1] += 1
		var om: GeometryInstance3D = (o["mi"] as Array)[-1] if not (o["mi"] as Array).is_empty() else null
		if om != null and _cizilir(om, c):
			n += 1
			ks += "o%.0f(%d) " % [_uz(om, c), (o["mi"] as Array).size()]
			ora[2] += 1
		if om != null and not om.visibility_parent.is_empty() and _cizilir(om.get_node(om.visibility_parent), c):
			n += 1
			ks += "u%.0f " % _uz(om.get_node(om.visibility_parent), c)
			ora[3] += 1
		if n == 0:
			yok += 1
			if ornek == "":
				ornek = " ilk bos: %.0f m up=%s ara=%s" % [(_s.global_transform * (h["c"] as Vector3)).distance_to(c), h["up"], h.has("ara")]
		elif n == 1:
			tek += 1
		else:
			cift += 1
			ciftler[ks] = int(ciftler.get(ks, 0)) + 1
	if not ciftler.is_empty():
		print("SGV2 cift ", str(ciftler).left(300))
	return "ortu bos=%d tek=%d cift=%d [yakin ara orta uzak]=%s%s" % [yok, tek, cift, str(ora), ornek]


## Gökte, kameranın önünde ne var (parçacıklar ve çoklu ağ örnekleri): ad → sayı
func _hava() -> void:
	var say := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		if g is CPUParticles3D or g is GPUParticles3D:
			if g.global_position.distance_to(_c.global_position) < 120.0:
				print("SGHAVA parcacik ", g.get_path(), " ", snappedf(g.global_position.distance_to(_c.global_position), 0.1))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				var q := g.global_transform * mm.get_instance_transform(i).origin
				if q.y > _c.global_position.y + 3.0 and q.distance_to(_c.global_position) < 90.0 and _c.is_position_in_frustum(q):
					say[str(g.name)] = int(say.get(str(g.name), 0)) + 1
	print("SGHAVA cok ", str(say).left(1500))
