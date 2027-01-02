extends RefCounted
## TAŞ GÜLLE (1453): içi dolu taştır, patlamaz, alev çıkarmaz. Toprağa inince yarıp savurur, çukur açar, seker, yuvarlanıp
## durur; sura çarpınca taş kırığı ve kireç tozu saçar. (Film taraması 28o: her düşen gülle Vfx.explosion ile ateş topu oluyordu.)
##   const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
##   GulleIzi.toprak(self, yer)                                    # yalnız iniş
##   GulleIzi.yara(self, yer, 1.3) · GulleIzi.tozar(self, yer, 2.0, 30.0)   # duvardaki oyuk · önünde asılı kalan kireç tozu
##   GulleIzi.ucur(self, surdan, yer, 1.2, 0.16, _zemin, kacinilan)  # gelişi, inişi, sekişi

const DURAN := 6      # yerde kalan gülle sayısı (yenisi gelince en eskisi, uzakta kalmışsa, kalkar)


## Toprağa iniş: yukarı fışkıran koyu toprak, kesekler, toz; cukur: yerde krater kalır
static func toprak(parent: Node3D, at: Vector3, boy := 1.0, cukur := true) -> void:
	Vfx.dust(parent, at + Vector3(0, 0.3 * boy, 0), 1.7 * boy)
	Vfx._burst(parent, at + Vector3(0, 0.1, 0), 14, Vfx.puf(0.55 * boy, Color(1, 1, 1, 0.9)),
		Vfx._grad([Color("5a452e"), Color("7c6646"), Color(0.55, 0.47, 0.35, 0.0)]), 1.7, Vector2(3.2, 7.0) * boy, 24.0,
		Vector3(0, -3.4, 0), Vector2(0.8, 1.7))
	Vfx._burst(parent, at, 30, Vfx._kirik(3), Vfx._grad([Color("5a4028"), Color("7a5c3a"), Color("3a2a1e")]),
		2.0, Vector2(4.5, 10.0) * boy, 46.0, Vector3(0, -12.0, 0), Vector2(0.06, 0.2) * boy)
	if cukur:
		preload("res://scripts/level/karadan_kit.gd").krater(parent, at, 0.75 * boy, Color("5a4a34"), int(absf(at.x * 7.0 + at.z * 3.0)))


## Sura, taşa çarpma: kırık taş ve kireç tozu, dışarı doğru
static func tas(parent: Node3D, at: Vector3, boy := 1.0, disari := Vector3(0, 0.7, 1.0)) -> void:
	Vfx.masonry(parent, at, boy, disari)
	Vfx.dust(parent, at + Vector3(0, 0.4, 0), 1.4 * boy, disari)


## Taş yüzde kalan yara: kırık kenarlı koyu oyuk ve incelen çatlaklar (boy 1: ağzı ~2,3 m). yon: yüzün dışa bakan yönü
static func yara(parent: Node3D, p: Vector3, boy := 1.0, yon := Vector3.BACK) -> MeshInstance3D:
	# Tek ağ: kenarı kırık, içi koyu huni (normaller içe eğik: oyuk gibi gölgelenir), dışına incelen çatlaklar (iki düz kareydi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 26
	var hal: Array = [[1.0, Color("9a9282"), 0.35], [0.78, Color("b4ab98"), 0.9], [0.5, Color("5c554a"), 1.1], [0.24, Color("2c2823"), 0.5], [0.0, Color("1e1b18"), 0.0]]
	var rr: Array = []
	for i in N:
		rr.append(1.15 + 0.32 * sin(i * 2.7 + p.x) + randf_range(-0.24, 0.24))
	var kose := func(h: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		var r: float = rr[i % N] * float(hal[h][0]) * (1.0 + (0.0 if h == 0 else 0.12 * sin(i * 3.1 + h * 2.0)))
		return Vector3(cos(a) * r, sin(a) * r * 0.86, 0.03 if h > 0 else 0.0)
	for h in hal.size() - 1:
		for i in N:
			for q: Array in [[h, i], [h + 1, i], [h, i + 1], [h, i + 1], [h + 1, i], [h + 1, i + 1]]:
				var a := TAU * (int(q[1]) % N) / N
				var eg: float = hal[q[0]][2]
				st.set_normal(Vector3(-cos(a) * eg, -sin(a) * eg, 1.0).normalized())
				st.set_color((hal[q[0]][1] as Color).darkened(0.12 * float((int(q[1]) * 7) % 3)))
				st.add_vertex(kose.call(q[0], q[1]))
	for k in 7:
		var a := TAU * k / 7.0 + randf_range(-0.3, 0.3)
		var u := Vector3(cos(a), sin(a), 0)
		var c := u * 0.8
		var w := randf_range(0.05, 0.09)
		for j in 4:
			var d := (u + Vector3(-u.y, u.x, 0) * randf_range(-0.7, 0.7)).normalized()
			var c2 := c + d * randf_range(0.3, 0.6)
			var w2 := w * 0.62 if j < 3 else 0.0
			var yn := Vector3(-d.y, d.x, 0)
			for v: Vector3 in [c - yn * w, c + yn * w, c2 + yn * w2, c - yn * w, c2 + yn * w2, c2 - yn * w2]:
				st.set_normal(Vector3.BACK)
				st.set_color(Color("2e2a25"))
				st.add_vertex(v + Vector3(0, 0, 0.022))
			c = c2
			w = w2
	var mi := MeshInstance3D.new()
	mi.name = "GulleYarasi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(boy, boy, 1.0)
	parent.add_child(mi)
	mi.global_position = p
	if yon != Vector3.BACK:
		mi.look_at(p - yon, Vector3.UP)
	return mi


## İsabetin kireç tozu: açık renkli bulut yaranın önünde sn saniye asılı kalır, rüzgârla ağır ağır sürüklenir (uzaktan seçilir)
static func tozar(parent: Node3D, at: Vector3, boy := 1.0, sn := 12.0, renk := Color(0.95, 0.92, 0.85),
		ruzgar := Vector3(0.35, 0.12, 0.1)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "KirecTozu"
	p.amount = 34
	p.lifetime = 5.5
	p.explosiveness = 0.0
	p.mesh = Vfx.duman(1.1 * boy, Color(1, 1, 1, 0.85))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7 * boy
	p.direction = Vector3(0, 0.5, 1.0)
	p.spread = 60.0
	p.initial_velocity_min = 0.25 * boy
	p.initial_velocity_max = 0.7 * boy
	p.gravity = ruzgar
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -8.0
	p.angular_velocity_max = 8.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.7
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.5))
	sc.add_point(Vector2(1.0, 1.7))
	p.scale_amount_curve = sc
	p.color_ramp = Vfx._grad([Color(renk, 0.0), Color(renk, 0.75), Color(renk.darkened(0.06), 0.4), Color(renk.darkened(0.1), 0.0)])
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	var agac := parent.get_tree()
	agac.create_timer(sn, false).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false
			agac.create_timer(p.lifetime + 0.3, false).timeout.connect(func():
				if is_instance_valid(p):
					p.queue_free()))
	return p


## Gülle `kaynak`tan `yer`e sn saniyede gelir (görünür, ardında ince iz), iner, sekip yuvarlanır ve orada kalır.
## zemin: Callable(x, z) -> y. kac: sekişin üstüne gitmeyeceği nokta (oyuncu). inince: iniş anında çağrılır.
static func ucur(parent: Node3D, kaynak: Vector3, yer: Vector3, sn: float, r: float, zemin: Callable, kac := Vector3.INF,
		inince := Callable()) -> void:
	var n := Node3D.new()
	n.name = "GelenGulle"
	parent.add_child(n)
	n.global_position = kaynak
	EsyaModel.gulle(Props.ball(n, r, Vector3.ZERO, Color("6e6a62"), Vector3.ONE, 10))
	Vfx.iz(n)
	var tepe := kaynak.distance_to(yer) * 0.05
	var yon := yer - kaynak
	yon.y = 0.0
	yon = yon.normalized()
	if kac != Vector3.INF:      # oyuncunun üstüne sekmez: ondan yana sapar
		var ko := kac - yer
		var yan := Vector3(-yon.z, 0, yon.x)
		yon = (yon + yan * (-1.2 if ko.dot(yan) > 0.0 else 1.2)).normalized()
	var tw := n.create_tween()
	tw.tween_method(func(u: float): n.global_position = kaynak.lerp(yer, u) + Vector3(0, 4.0 * tepe * u * (1.0 - u), 0), 0.0, 1.0, sn)
	tw.tween_callback(func():
		toprak(parent, yer)
		Audio.sfx_at("gulle_yer", yer, 2.0, 0.90)
		if inince.is_valid():
			inince.call())
	var p := yer
	for h: Array in [[4.2, 1.0, 0.55], [2.0, 0.32, 0.38], [1.1, 0.0, 0.7]]:      # iki sekiş, sonra yuvarlanış
		var a := p
		var b := a + yon * float(h[0])
		b.y = float(zemin.call(b.x, b.z)) + r * 0.7
		tw.tween_method(func(u: float):
			n.global_position = a.lerp(b, u) + Vector3(0, 4.0 * float(h[1]) * u * (1.0 - u), 0)
			n.rotation.x = u * float(h[0]) / r * 0.4, 0.0, 1.0, float(h[2]))
		if float(h[1]) > 0.0:
			tw.tween_callback(func():
				Vfx.dust(parent, b, 0.7 * float(h[1]) + 0.3)
				Audio.sfx_at("dus_govde", n, -13.5, 0.96))
		p = b
	tw.tween_callback(func():      # yuvarlanış bitti: artık yerde yatan gülle (havadaki gruba girmez)
		n.add_to_group("yatan_gulle")
		var hepsi := parent.get_tree().get_nodes_in_group("yatan_gulle")
		if hepsi.size() > DURAN:
			(hepsi[0] as Node).queue_free())
