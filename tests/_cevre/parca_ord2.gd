extends Node3D
## Ortak parça denemesi (görüntüsüz): top doldururken yolda duran topçu çekiliyor mu; namluya yağ işi boş sahnede tek satırla bitiyor mu?
const TopIsi := preload("res://scripts/combat/top_isi.gd")
const KazikCak := preload("res://scripts/player/kazik_cak.gd")
const NamluYagi := preload("res://scripts/combat/namlu_yagi.gd")

func _uzak(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	return q.distance_to(Vector3(p.x, 0, p.z))


func _ready() -> void:
	GameState.autotest = false
	var hud := Hud.new()
	add_child(hud)
	var player := Player.new()
	add_child(player)
	hud.set_fade(0.0)
	Props.solid(self, Vector3(200, 0.4, 200), Vector3(0, -0.2, 0), Color.WHITE)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Engine.time_scale = 2.0
	# Topçu barutla namlunun, usta yardımcısı tapayla namlunun tam arasında
	var top := TopIsi.kur(self, Vector3.ZERO, {"hedef": Vector3(0, 1, -40), "topcu": [
		{"yer": Vector3(-1.4, 0, 0.5), "bak": Vector3.ZERO, "renk": Color("6a4a3a"), "alet": "powder_ladle"},
		{"yer": Vector3(-3.4, 0, 3.4), "bak": Vector3.ZERO, "renk": Color("7a5232"), "alet": ""}]})
	player.global_position = Vector3(-4.6, 0.1, 5.0)
	player.frozen = true
	top.atis()
	await get_tree().process_frame
	var a: Vector3 = player.global_position
	var b: Vector3 = top.crew._spot()
	var k: Person = top.topcular[1]
	print("ORD YOL once kutu=%s hedef=%s uzak=%.2f" % [top._kutu, b.snapped(Vector3.ONE * 0.1), _uzak(k.global_position, a, b)])
	for i in 200:
		await get_tree().process_frame
	print("ORD YOL sonra uzak=%.2f cekiliyor=%s bakis=%.2f" % [_uzak(k.global_position, a, b), k.has_meta("cekiliyor"), k.global_basis.z.dot((-k.global_position).normalized())])
	top.queue_free()
	await get_tree().process_frame
	# Yağ işi
	var g := TopIsi.kucuk_top(self, Vector3(10, 0, 0))
	var y := NamluYagi.kur(self, g, {"kup": Vector3(-1.6, 0, 0.4), "kup_kur": true, "noktalar": [-0.6, 0.6], "sirt": Vector2(0.1, 0.9)})
	player.global_position = Vector3(8.8, 0.1, 0.4)
	player.frozen = false
	await get_tree().process_frame
	player.interacted.emit("nyagi_kup" + y._no)
	print("ORD YAG testi=%s hal=%s" % [is_instance_valid(y._testi), y._hal])
	var t := 0.0
	while y.suruyor() and t < 20.0:
		if y._hal == "dok":
			player.interacted.emit("nyagi_yer" + y._no)
		await get_tree().process_frame
		t += get_process_delta_time()
	print("ORD YAG bitti=%s dokulen=%d sn=%.1f donuk=%s el=%s" % [not y.suruyor(), y.dokulen, t, player.frozen, player.free_hold])
	# Kazık çakma: iyi vuruşlar (tokmak tepedeyken E)
	var kz := Node3D.new()
	add_child(kz)
	Props.cyl(kz, 0.06, 1.8, Vector3.ZERO, Color("6a4a2c"))
	kz.global_position = Vector3(20, 1.0, 0)
	player.global_position = Vector3(21.5, 0.1, 1.0)
	var bas := [false]
	var basan := func() -> void:
		while not bas[0]:
			await get_tree().create_timer(0.9, false).timeout
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
	basan.call()
	await KazikCak.cak(player, kz, 0.6)
	bas[0] = true
	print("ORD KAZIK y=%.2f egik=%.1f uzak=%.2f donuk=%s" % [kz.global_position.y, kz.rotation_degrees.z, Vector2(player.global_position.x - 20.0, player.global_position.z).length(), player.frozen])
	print("ORD BITTI")
	get_tree().quit()
