extends Node
## Kapı eşiğinde oyalanma: sıradaki bölüm daha bellekte değilse (ya da çağıran isterse) örtü kapanmadan önce olan küçük iş.
## Oyuncu yürümez ama etrafa bakar; sahne canlı kalır. Yeni ses ve söz yok: kumaş ve terlik sesi oyunun kendi sesleri.
##   "nobetci": kapıdaki nöbetçi (Person ya da Soldier) yaklaşır, omuzdan bele iki yanı yoklar, başını sallar, yerine döner.
##   "silkele": Tolga ayağına bakar, terliğinin tozunu silker.
## Arayüz: basla(oyuncu, kip, nobetci) · dur() eldeki hareket biter ve toplanır · bitti (değişken) · tur_n (yapılan tur)

var bitti := true
var tur_n := 0
var _dur := false


func basla(pl: Player, kip: String, nobetci: Node3D = null) -> void:
	if pl == null or not pl.is_inside_tree():
		return
	bitti = false
	_dur = false
	tur_n = 0
	pl.frozen = true
	pl.free_look = true
	if kip == "nobetci" and is_instance_valid(nobetci) and nobetci.is_inside_tree():
		await _ara(pl, nobetci)
	else:
		await _silk(pl)
	if is_instance_valid(pl):
		pl.free_look = false
	bitti = true


func dur() -> void:
	_dur = true


## Göze göre yoklanan yerler: iki omuz, iki bel (üst üste aynı yere dokunmaz). Gövdenin önünde: el görüşe girsin
const YOKLA := [[Vector3(0.22, -0.25, -0.32), false], [Vector3(-0.22, -0.25, -0.32), true],
	[Vector3(0.19, -0.58, -0.34), false], [Vector3(-0.19, -0.58, -0.34), true]]
const BAK := -0.36               # rad: üstü aranan önüne bakar (yalnız başta; sonra bakış oyuncunun)

func _ara(pl: Player, g: Node3D) -> void:
	var ev := g.global_transform
	await Stage.approach(g, pl.global_position, 0.78, 1.5)
	if is_instance_valid(pl) and pl.camera.rotation.x > BAK:
		pl.create_tween().tween_property(pl.camera, "rotation:x", BAK, 0.05 if Stage.fast() else 0.6).set_trans(Tween.TRANS_SINE)
	while is_instance_valid(g) and is_instance_valid(pl):
		for y: Array in YOKLA:
			if not is_instance_valid(g) or not is_instance_valid(pl):
				return
			# Bakışa değil gövdeye göre: oyuncu başını çevirse de el gövdeyi yoklar
			var h := pl.global_transform * (Vector3(0, pl.eye_height, 0) + (y[0] as Vector3))
			_dokun(pl)
			await Stage.reach(g, h, 0.28, y[1])
			if _dur and tur_n > 0:
				break
		tur_n += 1
		if _dur or tur_n >= 4:
			break
	if not is_instance_valid(g):
		return
	var rg := Handover.rig_of(g)
	if rg:
		rg.emote("nod")
	# Yolu açar: geldiği yere döner (beklenmez, oyuncu bu sırada geçer)
	var tw := g.create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(Stage.face.bind(g, ev.origin))
	tw.tween_property(g, "global_position", ev.origin, clampf(g.global_position.distance_to(ev.origin) / 1.4, 0.2, 3.0))
	tw.tween_callback(func() -> void: g.global_rotation = ev.basis.get_euler())
	await get_tree().create_timer(0.0 if Stage.fast() else 0.6, false).timeout


func _dokun(pl: Player) -> void:
	await get_tree().create_timer(0.0 if Stage.fast() else 0.35, false).timeout
	if is_instance_valid(pl) and pl.is_inside_tree():
		pl.shake(0.05)
		Audio.sfx("cloth", -19.0, randf_range(0.9, 1.15))


func _silk(pl: Player) -> void:
	var h := 0.1 if Stage.fast() else 1.0
	var bas := pl.camera.rotation.x
	var tw := pl.create_tween()
	tw.tween_property(pl.camera, "rotation:x", deg_to_rad(-52.0), 0.55 * h).set_trans(Tween.TRANS_SINE)
	await tw.finished
	while is_instance_valid(pl) and pl.leg != null:
		var b := pl.leg
		b.visible = true
		# Aşağı bakan gözün önüne kalkar (tekmedeki bacak): başta kadrajın altında, kalkınca ayak bakışın 18° altında
		b.position = Vector3(0.13, -0.66, -0.06)
		b.rotation_degrees = Vector3(62.0, 0.0, 0.0)
		var t2 := pl.create_tween()
		t2.tween_property(b, "rotation_degrees:x", 88.0, 0.42 * h).set_trans(Tween.TRANS_SINE)
		t2.parallel().tween_property(b, "position", Vector3(0.13, -0.36, -0.24), 0.42 * h).set_trans(Tween.TRANS_SINE)
		for k in 4:
			t2.tween_property(b, "rotation_degrees:z", 6.0 if k % 2 == 0 else -5.0, 0.09 * h).set_trans(Tween.TRANS_SINE)
			if k % 2 == 0:
				t2.tween_callback(Audio.sfx.bind("footstep_slipper", -24.0, 1.25))
		t2.tween_property(b, "rotation_degrees:z", 0.0, 0.10 * h)
		t2.tween_property(b, "rotation_degrees:x", 62.0, 0.36 * h).set_trans(Tween.TRANS_SINE)
		t2.parallel().tween_property(b, "position", Vector3(0.13, -0.66, -0.06), 0.36 * h).set_trans(Tween.TRANS_SINE)
		await t2.finished
		if not is_instance_valid(pl):
			return
		b.visible = false
		Audio.step("tolga")
		tur_n += 1
		if _dur or tur_n >= 3:
			break
		await get_tree().create_timer(0.7 * h, false).timeout
	if is_instance_valid(pl):
		var t3 := pl.create_tween()
		t3.tween_property(pl.camera, "rotation:x", bas, 0.45 * h).set_trans(Tween.TRANS_SINE)
		await t3.finished
