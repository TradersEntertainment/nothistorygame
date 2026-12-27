extends Node
## Eski dünyada (World1453) dünya koordinatıyla kare: kapak_aday'ın --kod'u ile başlar.
##   --kod='load("res://tests/_cevre/ed_gez2.gd").kos(ch, "horn_bridge", "ad,cx,cz,bx,bz,h,hb,fov;…")' --kodbekle=690
## h ve hb zeminden yükseklik; "=" ile başlarsa mutlak dünya yüksekliği. "KAZAN": surdaki yağ kazanları.
var ch: Node
var bolge := ""
var liste: PackedStringArray


static func kos(b: Node, reg: String, l: String) -> void:
	var n = load("res://tests/_cevre/ed_gez2.gd").new()
	n.ch = b
	n.bolge = reg
	n.liste = l.split(";")
	b.get_tree().root.add_child(n)


func _y(x: float, z: float) -> float:
	if (x > -765.0 and x < -690.0) or HornWorld._yamac_y(x, z) > -3.0:
		return HornWorld.kiyi_surf(x, z)
	return World1453.surface_h(x, z)


func _nok(x: float, z: float, h: String) -> Vector3:
	return Vector3(x, float(h.substr(1)) if h.begins_with("=") else _y(x, z) + float(h), z)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var kp := get_tree().current_scene
	var pl: Node3D = ch.get("player")
	var cam := Camera3D.new()
	cam.far = 3000.0
	if pl and pl.camera:
		cam.cull_mask = pl.camera.cull_mask
		cam.attributes = pl.camera.attributes
	get_tree().root.add_child(cam)
	kp._c = cam
	var x := World1453.region(bolge).affine_inverse()
	if bolge == "slipway":          # Bölüm 2 akmasın: oyuncu pistten uzaklaşınca suya dalış sahnesi başlıyor, her yer sualtı rengi oluyordu
		get_tree().paused = true
		ch.level.set_underwater(false)
		ch.hud.set_underwater(false)
	for s: String in liste:
		var p := s.split(",")
		if p[0] == "KAL":
			continue
		if p[0] == "TARA":                        # zemin boşluğu taraması (ed_zemin.gd)
			var ds: Array = get_tree().root.find_children("*", "SiegeField", true, false)
			for i in 9000:
				var ww: WorldWalk = (ds[0] as Node).get_node_or_null("WorldWalk")
				if ww == null or ww.done:
					break
				await get_tree().process_frame
			load("res://tests/_cevre/ed_zemin.gd").tara(ds[0], bolge)
			continue
		if p[0] == "KAZAN":
			var l := get_tree().root.find_children("OilCauldron*", "Node3D", true, false)
			var ys: Array = []
			for q: Node3D in l:
				ys.append([x.affine_inverse() * q.global_position])
			ys.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[0].x - 10.0) < absf(b[0].x - 10.0))
			print("GEZ kazan=%d %s" % [ys.size(), str(ys.slice(0, 4))])
			for i in mini(2, ys.size()):
				var k: Vector3 = ys[i][0]
				await _cek(kp, pl, cam, "kazan%d_yol" % i, x * (k + Vector3(7.0, 1.7, -0.2)), x * (k + Vector3(-6.0, 0.8, 0.0)), 75.0)
				await _cek(kp, pl, cam, "kazan%d_ic" % i, x * (k + Vector3(3.0, 0.5, -13.0)), x * (k + Vector3(2.0, -2.0, 0.0)), 80.0)
			continue
		if p[0].begins_with("@"):                 # "@Yikinti[=etiket],uzaklık,hb,fov": SurArkasiBahce'nin o adlı ilk ağı
			var bh: Node = get_tree().root.find_child("SurArkasiBahce", true, false)
			var bn: Node3D = bh.find_child(p[0].substr(1).get_slice("=", 0), false, false) if bh else null
			if bn == null:
				print("GEZ yok ", p[0])
				continue
			var bc := bn.global_position if not (bn is MeshInstance3D) else bn.global_transform * (bn as MeshInstance3D).get_aabb().get_center()
			bc = x.affine_inverse() * bc
			p = PackedStringArray(["?" + p[0].substr(1).get_slice("=", p[0].count("=")), str(bc.x), str(bc.z), p[1], p[2], p[3]])
		if p[0].begins_with("%"):                 # "%ad,t,w,t2,w2,h,hb,fov": Marmara surunun çizgisinde (HornWorld._my_nok)
			var m0 := HornWorld._my_nok(float(p[1]), float(p[2]))
			var m1 := HornWorld._my_nok(float(p[3]), float(p[4]))
			await _cek(kp, pl, cam, p[0].substr(1), x * _nok(m0.x, m0.y, p[5]), x * _nok(m1.x, m1.y, p[6]), float(p[7]))
			continue
		if p[0].begins_with("?"):                 # "?ad,x,z,uzaklık,hb,fov": hedefin çevresinde önü açık nokta
			var he := _nok(float(p[1]), float(p[2]), p[4])
			var en := -1.0
			var se := he
			var sp := cam.get_world_3d().direct_space_state
			for i in 24:
				var q := Vector3(he.x + sin(i * TAU / 24.0) * float(p[3]), 0.0, he.z + cos(i * TAU / 24.0) * float(p[3]))
				q.y = _y(q.x, q.z) + 1.7
				if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(x * q, x * (q + Vector3(0, 12, 0)))).is_empty():
					continue
				var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(x * q, x * he))
				var u := float(p[3]) if hit.is_empty() else (x * q).distance_to(hit["position"])
				if u > en:
					en = u
					se = q
			await _cek(kp, pl, cam, p[0].substr(1), x * se, x * he, float(p[5]))
			continue
		await _cek(kp, pl, cam, p[0], x * _nok(float(p[1]), float(p[2]), p[5]), x * _nok(float(p[3]), float(p[4]), p[6]), float(p[7]))
	print("GEZ bitti")
	if "KAL" in liste:                      # kapak_aday --tur: sıradaki bölüme geçilecek, oyun kapanmasın
		get_tree().paused = false
		cam.queue_free()
		queue_free()
		return
	get_tree().quit()


func _cek(kp: Node, pl: Node3D, cam: Camera3D, ad: String, a: Vector3, b: Vector3, fov: float) -> void:
	cam.global_position = a
	cam.look_at(b)
	cam.current = true
	if pl:
		pl.frozen = true
		pl.global_position = a - Vector3(0, 1.6, 0)
	await get_tree().create_timer(1.6).timeout
	await kp._cek(ad, a, b, fov, ch)
