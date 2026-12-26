extends RefCounted
## TAŞ GÜLLE (1453): içi dolu taştır, patlamaz, alev çıkarmaz. Toprağa inince yarıp savurur, çukur açar, seker, yuvarlanıp
## durur; sura çarpınca taş kırığı ve kireç tozu saçar. (Film taraması 28o: her düşen gülle Vfx.explosion ile ateş topu oluyordu.)
##   const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
##   GulleIzi.toprak(self, yer)                                    # yalnız iniş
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
	Vfx.dust(parent, at + Vector3(0, 0.4, 0), 1.4 * boy)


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
		Audio.sfx("land_thud", -1.0, 0.6)
		Audio.sfx("explosion_small", -12.0, 0.6)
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
				Audio.sfx_at("land_thud", n, -8.0, 0.9))
		p = b
	n.add_to_group("yatan_gulle")
	var hepsi := parent.get_tree().get_nodes_in_group("yatan_gulle")
	if hepsi.size() > DURAN:
		(hepsi[0] as Node).queue_free()
