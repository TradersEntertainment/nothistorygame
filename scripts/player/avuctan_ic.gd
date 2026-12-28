extends RefCounted
## AVUÇTAN İÇ: kâse durduğu yerden (sandık, birinin eli) oyuncunun iki avucuna gelir, yudumlanır, iner; oyuncu donmaz, yürüyerek içer.
##   await AvuctanIc.ic(player, kase)      # kase: dünyadaki kap, içilirken gizlenir; sonra ne olacağına çağıran karar verir
## Ayar: ad (el eşyası modelinin adı) · yudum (kaç yudum)


## Kâsenin üstündeki ince buhar (Vfx.steam'in bulutu tutanın yüzünü kapatıyordu)
static func buhar(kap: Node3D, at := Vector3(0, 0.08, 0)) -> CPUParticles3D:
	var b := Vfx.steam(kap, at)
	b.amount = 7
	b.lifetime = 1.1
	b.initial_velocity_min = 0.12
	b.initial_velocity_max = 0.25
	b.gravity = Vector3(0, 0.08, 0)
	b.scale_amount_min = 0.16
	b.scale_amount_max = 0.42
	return b


## İki el: tek elle tutulunca başparmak çorbanın içinden çıkıyor, boşta kalan sağ el havada pençe gibi duruyordu
static func ic(pl: Player, kap: Node3D, ad := "corba_kasesi", yudum := 2) -> void:
	var k := Node3D.new()
	EsyaModel.k38_el(k, ad)
	Props.strip_outlines(k)
	var bas: Vector3 = pl.camera.global_transform.affine_inverse() * kap.global_position
	kap.visible = false
	# Avuçlar taşıyıcıyı izler, kâse onun içinde eğilir: eller kâseyle birlikte dönünce çorbanın üstüne çıkıyordu
	var t := Node3D.new()
	t.set_meta("transient", true)
	pl.camera.add_child(t)
	t.add_child(k)
	t.position = Vector3(clampf(bas.x, -0.3, 0.1), -0.4, -0.55)
	var kb: AABB = pl._yerel_kutu(k)
	var o := kb.get_center()
	var kol := Vector3(kb.size.x * 0.34, 0, 0)
	var alt := Vector3(o.x, kb.position.y - 0.03, o.z + 0.075)
	pl.avuclarla(alt - kol, alt + kol, t)
	var gogus := Vector3(0.0, -0.24, -0.5)
	var tw := t.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "position", gogus, 0.45)
	for i in yudum:
		tw.tween_property(t, "position", Vector3(0.0, -0.15, -0.37), 0.5)
		tw.parallel().tween_property(k, "rotation:x", 0.4 + 0.15 * i, 0.5)
		tw.tween_callback(Audio.sfx.bind("tea_sip", -9.0, 0.9 + 0.08 * i))
		tw.tween_interval(0.55)
		tw.tween_property(t, "position", gogus, 0.45)
		tw.parallel().tween_property(k, "rotation:x", 0.0, 0.45)
		tw.tween_interval(0.35)
	tw.tween_property(t, "position", Vector3(0.0, -0.62, -0.5), 0.35)
	await tw.finished
	if is_instance_valid(t):
		t.queue_free()
	if is_instance_valid(pl) and pl.is_inside_tree():
		pl.release_both()
